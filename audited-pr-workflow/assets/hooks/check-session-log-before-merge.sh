#!/usr/bin/env bash
# PreToolUse hook on a PR merge — `gh api -X PUT repos/O/R/pulls/N/merge`
# through Bash, or the GitHub MCP tool mcp__github__merge_pull_request — that
# blocks the merge when the branch never added a session log, or when its log
# still carries the PR-PENDING placeholder (docs/session-logs/README.md ->
# "Getting the PR field right") instead of this PR's real URL.
#
# Ported from hzellers/neocompanion (2026-08-26), where a prose-only "every
# task gets a log file" rule had been skipped on 4 merged PRs, spanning
# trivial and substantial work. A hard gate is earned by evidence an advisory
# gets reasoned past; that was the evidence. Gates at merge, not push: a push
# hook can't tell a first push from a final one, and merge is already the
# point of no return. No override: the fix is always to add the log.
#
# Register it twice in .claude/settings.json: PreToolUse matcher "Bash", and
# PreToolUse matcher "mcp__github__merge_pull_request".
set -u

# shellcheck source=lib-pr-workflow.sh
. "$(dirname "$0")/lib-pr-workflow.sh"
prw_load_config || exit 0

INPUT=$(cat)
TOOL=$(printf '%s' "$INPUT" | jq -r '.tool_name // ""')

case "$TOOL" in
  mcp__github__merge_pull_request)
    OWNER=$(printf '%s' "$INPUT" | jq -r '.tool_input.owner // ""')
    REPO=$(printf '%s' "$INPUT" | jq -r '.tool_input.repo // ""')
    [ "$OWNER" = "$PRW_OWNER" ] && [ "$REPO" = "$PRW_REPO" ] || exit 0
    PR_NUMBER=$(printf '%s' "$INPUT" | jq -r '.tool_input.pullNumber // ""')
    ;;
  Bash)
    gh_pr_classify "$(printf '%s' "$INPUT" | jq -r '.tool_input.command // ""')"
    [ "$GH_MERGE" = "1" ] || exit 0
    PR_NUMBER="${GH_PR:-?}"
    MERGE_CMD=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // ""')
    ;;
  *) exit 0 ;;
esac

# A gh merge must name the commit it expects to merge: `-f sha=$(git rev-parse HEAD)`.
# GitHub refuses the merge (409) when the PR's head is not that commit, so a
# push that failed, or never ran, fails the merge too instead of merging the
# older head. (From NeoCompanion, 2026-12-16: a `git push ...; gh api ... merge`
# line merged a PR without the commit whose push had just been refused.)
# Bash only: the MCP merge tool is not checked for an equivalent field.
if [ "$TOOL" = "Bash" ]; then
  SHA_ARG=$(printf '%s' "$MERGE_CMD" | grep -oE '(-f|-F|--field|--raw-field)[[:space:]=]+["'"'"']?sha=[^[:space:]"'"'"']*' | head -1 | sed -E 's/.*sha=//')
  WHY=""
  if ! printf '%s' "$MERGE_CMD" | grep -Eq '(-f|-F|--field|--raw-field)[[:space:]=]+["'"'"']?sha='; then
    WHY="it does not pin the commit to merge"
  elif printf '%s' "$SHA_ARG" | grep -Eq '^[0-9a-fA-F]{7,40}$'; then
    HEAD_SHA=$(git -C "$PRW_ROOT" rev-parse HEAD 2>/dev/null)
    case "$HEAD_SHA" in
      "$SHA_ARG"*) ;;
      *) WHY="its pinned sha ($SHA_ARG) is not this branch's HEAD (${HEAD_SHA:0:12})" ;;
    esac
  fi
  if [ -n "$WHY" ]; then
    jq -n --arg pr "$PR_NUMBER" --arg why "$WHY" '{
      hookSpecificOutput: {
        hookEventName: "PreToolUse",
        permissionDecision: "deny",
        permissionDecisionReason: ("Blocked: merging PR #" + $pr + ", but " + $why + ". Add -f sha=$(git rev-parse HEAD) to the merge call, so GitHub refuses the merge if that commit is not the PR'\''s head (a push that failed or never ran).")
      }
    }'
    exit 0
  fi
fi

# Fail open on network trouble: a convention, not a lock.
git -C "$PRW_ROOT" fetch origin "$PRW_BASE" --quiet 2>/dev/null || exit 0

CHANGED=$(git -C "$PRW_ROOT" diff --name-only "origin/$PRW_BASE...HEAD" -- 'docs/session-logs/*.md' 2>/dev/null)

if [ -z "$CHANGED" ]; then
  jq -n --arg pr "$PR_NUMBER" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: ("Blocked: merging PR #" + $pr + " but this branch has no changes under docs/session-logs/. Every task gets a log file, committed on the same branch as the work it describes. Write the log (with this PR'\''s real URL, per docs/session-logs/README.md \"Getting the PR field right\"), commit and push it to this same branch, then merge.")
    }
  }'
  exit 0
fi

PLACEHOLDER_FILES=""
while IFS= read -r rel; do
  [ -z "$rel" ] && continue
  # Only dated task logs carry a **PR:** field; the README mentions the token in prose.
  case "$rel" in
    docs/session-logs/[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]-*.md) ;;
    *) continue ;;
  esac
  # Anchored to the header line, so a Deviations row narrating the incident doesn't match.
  if git -C "$PRW_ROOT" show "HEAD:$rel" 2>/dev/null | grep -qE '^\*\*PR:\*\* *PR-PENDING *$'; then
    PLACEHOLDER_FILES="${PLACEHOLDER_FILES}${rel}\n"
  fi
done <<< "$CHANGED"

if [ -n "$PLACEHOLDER_FILES" ]; then
  jq -n --arg pr "$PR_NUMBER" --arg files "$(printf '%b' "$PLACEHOLDER_FILES")" --arg owner "$PRW_OWNER" --arg repo "$PRW_REPO" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: ("Blocked: merging PR #" + $pr + " but this session log still has the PR-PENDING placeholder instead of the real URL:\n" + $files + "\nReplace it with https://github.com/" + $owner + "/" + $repo + "/pull/" + $pr + ", commit, push, then merge.")
    }
  }'
  exit 0
fi

exit 0
