#!/usr/bin/env bash
# PreToolUse hook for Bash: blocks `git commit` while HEAD still contains the
# tip of a branch merged this session (recorded by record-merged-branch.sh).
# Stacking new commits on merged history puts already-merged work into the
# next PR. Checks history, not the branch name: a branch restarted from the
# base branch under the same name (../scripts/restart-branch.sh) passes,
# because the restart no longer contains the merged tip.
#
# Ported from hzellers/neocompanion (2026-08-31, rewritten 2026-11-11 after
# a name-based check blocked a legitimate same-name restart that the cloud
# session itself had asked for). Known limit, in the safe direction: assumes
# squash or rebase merges. After a merge-commit merge a restart still contains
# the old tip and is blocked; use a new branch name then.
set -u

# shellcheck source=lib-pr-workflow.sh
. "$(dirname "$0")/lib-pr-workflow.sh"
prw_load_config || exit 0

INPUT=$(cat)
TOOL=$(printf '%s' "$INPUT" | jq -r '.tool_name // ""')
[ "$TOOL" = "Bash" ] || exit 0

CMD=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // ""')

# Same "is this actually a `git commit`" detection shape as
# check-version-bump-on-push.sh uses for `git push`, so the two stay
# consistent.
IS_COMMIT=$(printf '%s' "$CMD" | awk '{
  n=split($0,t," ");
  for(i=1;i<=n;i++){
    if(t[i]=="git"){
      for(j=i+1;j<=n;j++){
        if(t[j]=="-C"||t[j]=="-c"){j++;continue}
        if(t[j]~/^-/){continue}
        if(t[j]=="commit"){print "yes";exit}
        else{break}
      }
    }
  }
}')
[ "$IS_COMMIT" = "yes" ] || exit 0

# Branch-creating/resetting command in the same line: judged against the
# branch it is about to be on, which this hook cannot see yet.
if printf '%s' "$CMD" | grep -Eq 'git[[:space:]].*(checkout[[:space:]]+-[bB]|switch[[:space:]]+-[cC])([[:space:]]|$)'; then
  exit 0
fi

REPO_ROOT="$PRW_ROOT"

MARKER="${PRW_STATE}last-merged-branch"
[ -f "$MARKER" ] || exit 0

MERGED_BRANCH=$(sed -n 1p "$MARKER" 2>/dev/null)
MERGED_TIP=$(sed -n 2p "$MARKER" 2>/dev/null)
[ -n "$MERGED_BRANCH" ] || exit 0

CURRENT_BRANCH=$(git -C "$REPO_ROOT" branch --show-current 2>/dev/null)
[ -n "$CURRENT_BRANCH" ] || exit 0

[ "$CURRENT_BRANCH" = "$MERGED_BRANCH" ] || exit 0

deny() {
  jq -n --arg branch "$CURRENT_BRANCH" --arg why "$1" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: ("Blocked: branch \"" + $branch + "\" was already merged this session" + $why + ". Start the next task from a fresh base branch: run .claude/scripts/restart-branch.sh (same name; it resets to the base branch and pushes safely) or git fetch origin <base> && git checkout -b <new-name> origin/<base>.")
    }
  }'
  exit 0
}

# Usable tip? If not, keep the original name-only behavior.
if [ -z "$MERGED_TIP" ] || ! git -C "$REPO_ROOT" cat-file -e "${MERGED_TIP}^{commit}" 2>/dev/null; then
  deny ""
fi

if git -C "$REPO_ROOT" merge-base --is-ancestor "$MERGED_TIP" HEAD 2>/dev/null; then
  deny " and HEAD still contains its merged tip ($(printf '%s' "$MERGED_TIP" | cut -c1-9))"
fi

exit 0
