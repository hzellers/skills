#!/usr/bin/env bash
# PostToolUse hook: records every PR number an actual GitHub response
# confirmed this session, so check-pr-url-not-guessed.sh can tell a real PR
# reference from a guessed one. Two routes:
#   - Bash running `gh api` against repos/O/R/pulls (create, read, merge).
#     Numbers come from what the command PRINTED, never from its text: a
#     guessed number in a command looks identical to a real one. So print the
#     result (--jq .html_url or --jq .number).
#   - The GitHub MCP tools mcp__github__create_pull_request /
#     pull_request_read / merge_pull_request, whose tool_response is the MCP
#     content-block envelope [{"type":"text","text":"<JSON as a string>"}],
#     not the bare object. (In the origin repo, querying the envelope directly
#     made this hook a silent no-op for weeks, 2026-09-06.)
#
# Register as PostToolUse on "Bash" and on the three MCP tool names.
set -u

# shellcheck source=lib-pr-workflow.sh
. "$(dirname "$0")/lib-pr-workflow.sh"
prw_load_config || exit 0
MARKER="${PRW_STATE}confirmed-pr-numbers"

INPUT=$(cat)
TOOL=$(printf '%s' "$INPUT" | jq -r '.tool_name // ""')

case "$TOOL" in
  Bash)
    gh_pr_classify "$(printf '%s' "$INPUT" | jq -r '.tool_input.command // ""')"
    if [ "$GH_MERGE" != "1" ] && [ "$GH_CREATE" != "1" ] && [ "$GH_READ" != "1" ]; then exit 0; fi
    OUT=$(gh_pr_stdout "$INPUT")
    SLUG="$PRW_OWNER/$PRW_REPO"
    SLUG_RE=$(printf '%s' "$SLUG" | sed 's/[.]/\\./g')
    NUMS=$(printf '%s' "$OUT" | grep -oE "github\.com/${SLUG_RE}/pull/[0-9]+" | grep -oE '[0-9]+$')
    JN=$(printf '%s' "$OUT" | jq -r --arg s "$SLUG" 'if type=="object" and ((.html_url // .url // "") | contains($s + "/pull")) then (.number // empty) else empty end' 2>/dev/null)
    [ -n "$JN" ] && NUMS="$NUMS
$JN"
    if [ "$GH_CREATE" = "1" ]; then
      BARE=$(printf '%s\n' "$OUT" | grep -E '^[[:space:]]*[0-9]+[[:space:]]*$' | tr -d '[:space:]' | head -1)
      [ -n "$BARE" ] && NUMS="$NUMS
$BARE"
    fi
    if [ "$GH_MERGE" = "1" ] && [ -n "$GH_PR" ] && gh_pr_output_merged "$OUT"; then
      NUMS="$NUMS
$GH_PR"
    fi
    printf '%s\n' "$NUMS" | sort -u | while IFS= read -r n; do
      printf '%s' "$n" | grep -qE '^[0-9]+$' && printf '%s\n' "$n" >> "$MARKER"
    done
    exit 0
    ;;
  mcp__github__create_pull_request|mcp__github__pull_request_read|mcp__github__merge_pull_request)
    OWNER=$(printf '%s' "$INPUT" | jq -r '.tool_input.owner // ""')
    REPO=$(printf '%s' "$INPUT" | jq -r '.tool_input.repo // ""')
    [ "$OWNER" = "$PRW_OWNER" ] && [ "$REPO" = "$PRW_REPO" ] || exit 0
    ;;
  *) exit 0 ;;
esac

RESPONSE_RAW=$(printf '%s' "$INPUT" | jq -r '
  if (.tool_response | type) == "array" then
    ([.tool_response[]? | select(.type == "text") | .text] | join(""))
  elif (.tool_response | type) == "string" then .tool_response
  else (.tool_response | tostring) end
' 2>/dev/null)
RESPONSE=$(printf '%s' "$RESPONSE_RAW" | jq -c '.' 2>/dev/null)

NUMBER=""
case "$TOOL" in
  mcp__github__merge_pull_request)
    [ "$(printf '%s' "$RESPONSE" | jq -r '.merged // false' 2>/dev/null)" = "true" ] || exit 0
    NUMBER=$(printf '%s' "$INPUT" | jq -r '.tool_input.pullNumber // ""')
    ;;
  *)
    NUMBER=$(printf '%s' "$RESPONSE" | jq -r '.number // empty' 2>/dev/null)
    if [ -z "$NUMBER" ]; then
      URL=$(printf '%s' "$RESPONSE" | jq -r '.url // .html_url // ""' 2>/dev/null)
      NUMBER=$(printf '%s' "$URL" | grep -oE 'pull/[0-9]+' | grep -oE '[0-9]+')
    fi
    ;;
esac

printf '%s' "$NUMBER" | grep -qE '^[0-9]+$' || exit 0
printf '%s\n' "$NUMBER" >> "$MARKER"
exit 0
