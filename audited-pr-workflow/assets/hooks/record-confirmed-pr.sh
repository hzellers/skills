#!/usr/bin/env bash
# PostToolUse hook for the repo's create-PR, read-PR, and merge-PR tools —
# records every PR number this session has actually confirmed exists via a
# real GitHub response, so check-pr-url-not-guessed.sh can hard-block any
# session-log/conformance-check content that cites an unconfirmed one.
#
# Ported from hzellers/neocompanion, where two prior incidents both involved
# a PR number GUESSED by incrementing the last known merged PR.
#
# Extraction per tool, matching how each response is actually shaped:
#   - create-PR: no dedicated "number" field, only a `url` like
#     ".../pull/591" — parse the number out of that.
#   - read-PR: a real PR object; try `.number` first, fall back to parsing
#     `url`/`html_url` the same way.
#   - merge-PR: the response often has NEITHER a number NOR a url — only
#     something like {sha, merged, message}. The number has to come from
#     tool_input's PR-number field instead. That input is safe to trust
#     here specifically because a merge only succeeds against a real PR
#     number — but this hook DOES check `.merged == true` (or equivalent)
#     first: a failed merge call (e.g. a wrong/guessed number) must never
#     get recorded as confirmed.
#
# Marker lives under .git/ (never tracked, naturally scoped to this clone),
# one PR number per line, appended rather than overwritten since a session
# can legitimately confirm more than one PR.
#
# Reads owner/repo, tool names, and field names from .claude/pr-workflow.json
# and the PR_WORKFLOW_* env vars below, rather than hardcoding a repo
# identity or a specific MCP server's tool names.
#
# `tool_response` may be the MCP content-block envelope, NOT the bare
# object: `[{"type":"text","text":"<the actual JSON, as a STRING>"}]`.
# Unwrap it first — join the `text` fields of any `type:"text"` blocks into
# a string, then parse THAT as JSON — before querying `.number`/`.url`/
# `.merged`; querying an array directly fails silently and this hook
# becomes a permanent no-op (this exact bug shipped once in the original
# NeoCompanion copy — see this skill's SKILL.md history for the incident).
set -u

CREATE_TOOL="${PR_WORKFLOW_CREATE_TOOL:-mcp__github__create_pull_request}"
READ_TOOL="${PR_WORKFLOW_READ_TOOL:-mcp__github__pull_request_read}"
MERGE_TOOL="${PR_WORKFLOW_MERGE_TOOL:-mcp__github__merge_pull_request}"
PR_NUMBER_FIELD="${PR_WORKFLOW_PR_NUMBER_FIELD:-pullNumber}"

INPUT=$(cat)
TOOL=$(printf '%s' "$INPUT" | jq -r '.tool_name // ""')
case "$TOOL" in
  "$CREATE_TOOL"|"$READ_TOOL"|"$MERGE_TOOL") ;;
  *) exit 0 ;;
esac

REPO_ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
CONFIG="$REPO_ROOT/.claude/pr-workflow.json"
[ -f "$CONFIG" ] || exit 0
CFG_OWNER=$(jq -r '.owner // ""' "$CONFIG")
CFG_REPO=$(jq -r '.repo // ""' "$CONFIG")

OWNER=$(printf '%s' "$INPUT" | jq -r '.tool_input.owner // ""')
REPO=$(printf '%s' "$INPUT" | jq -r '.tool_input.repo // ""')
[ "$OWNER" = "$CFG_OWNER" ] && [ "$REPO" = "$CFG_REPO" ] || exit 0

RESPONSE_RAW=$(printf '%s' "$INPUT" | jq -r '
  if (.tool_response | type) == "array" then
    ([.tool_response[]? | select(.type == "text") | .text] | join(""))
  elif (.tool_response | type) == "string" then
    .tool_response
  else
    (.tool_response | tostring)
  end
' 2>/dev/null)
RESPONSE=$(printf '%s' "$RESPONSE_RAW" | jq -c '.' 2>/dev/null)

NUMBER=""
if [ "$TOOL" = "$MERGE_TOOL" ]; then
  MERGED=$(printf '%s' "$RESPONSE" | jq -r '.merged // false' 2>/dev/null)
  [ "$MERGED" = "true" ] || exit 0
  NUMBER=$(printf '%s' "$INPUT" | jq -r --arg f "$PR_NUMBER_FIELD" '.tool_input[$f] // ""')
else
  NUMBER=$(printf '%s' "$RESPONSE" | jq -r '.number // empty' 2>/dev/null)
  if [ -z "$NUMBER" ]; then
    URL=$(printf '%s' "$RESPONSE" | jq -r '.url // .html_url // ""' 2>/dev/null)
    NUMBER=$(printf '%s' "$URL" | grep -oE 'pull/[0-9]+' | grep -oE '[0-9]+')
  fi
fi

printf '%s' "$NUMBER" | grep -qE '^[0-9]+$' || exit 0

printf '%s\n' "$NUMBER" >> "$REPO_ROOT/.git/pr-workflow-confirmed-pr-numbers"

exit 0
