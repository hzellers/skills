#!/usr/bin/env bash
# PostToolUse hook on a PR merge (`gh api -X PUT .../pulls/N/merge` through
# Bash, or mcp__github__merge_pull_request): records the merged branch and its
# tip commit, so check-merged-branch-commit.sh can block stacking new commits
# on merged history, and ../scripts/restart-branch.sh can restart the branch
# safely under the same name.
#
# Ported from hzellers/neocompanion (2026-08-31; tip recorded since
# 2026-11-11). Records only a merge the response confirms: a gh merge is
# refused routinely (405 while GitHub computes mergeability), and recording a
# refusal would block the next commit on a branch that is not merged.
#
# Register as PostToolUse on "Bash" and on "mcp__github__merge_pull_request".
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
    ;;
  Bash)
    gh_pr_classify "$(printf '%s' "$INPUT" | jq -r '.tool_input.command // ""')"
    [ "$GH_MERGE" = "1" ] || exit 0
    gh_pr_output_merged "$(gh_pr_stdout "$INPUT")" || exit 0
    ;;
  *) exit 0 ;;
esac

BRANCH=$(git -C "$PRW_ROOT" branch --show-current 2>/dev/null)
[ -n "$BRANCH" ] || exit 0
TIP=$(git -C "$PRW_ROOT" rev-parse HEAD 2>/dev/null)
printf '%s\n%s\n' "$BRANCH" "$TIP" > "${PRW_STATE}last-merged-branch"
exit 0
