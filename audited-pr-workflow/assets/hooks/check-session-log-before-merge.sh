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
    ;;
  *) exit 0 ;;
esac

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
