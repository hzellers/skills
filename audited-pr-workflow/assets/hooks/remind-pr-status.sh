#!/usr/bin/env bash
# PreToolUse hook for Bash — reminds about PR status before a `git push`.
#
# Three states:
#  - No PR yet for this branch: open one right after this push, per the
#    audited-pr-workflow convention — don't wait until the task is finished.
#  - PR open: nothing to do, just keep pushing to it.
#  - PR merged: the merged history is spent. Restart the branch from the base
#    branch (same name with ../scripts/restart-branch.sh when the session
#    designates the branch, as cloud sessions do; otherwise a new name).
#
# Advisory only — this hook cannot itself call the git host's API, so it
# reminds rather than deciding the state itself.
set -u

# shellcheck source=lib-pr-workflow.sh
. "$(dirname "$0")/lib-pr-workflow.sh"
prw_load_config || exit 0

INPUT=$(cat)
TOOL=$(printf '%s' "$INPUT" | jq -r '.tool_name // ""')
[ "$TOOL" = "Bash" ] || exit 0

CMD=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // ""')

IS_PUSH=$(printf '%s' "$CMD" | awk '{
  n=split($0,t," ");
  for(i=1;i<=n;i++){
    if(t[i]=="git"){
      for(j=i+1;j<=n;j++){
        if(t[j]=="-C"||t[j]=="-c"){j++;continue}
        if(t[j]~/^-/){continue}
        if(t[j]=="push"){print "yes";exit}
        else{break}
      }
    }
  }
}')
[ "$IS_PUSH" = "yes" ] || exit 0

jq -n --arg o "$PRW_OWNER" --arg r "$PRW_REPO" --arg b "$PRW_BASE" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    additionalContext: ("REMINDER: This is a git push. Check this branch'\''s PR status with gh api \"repos/" + $o + "/" + $r + "/pulls?head=" + $o + ":<branch>&state=all\" (or the GitHub MCP read-PR tool if present; or your knowledge from earlier this task) and act on it: no PR yet -> open one right after this push (do not wait until the task is finished); PR open -> nothing to do, keep pushing to it; PR merged -> the merged history is spent: if this session designates the branch, restart it with .claude/scripts/restart-branch.sh (resets to origin/" + $b + " and pushes safely), otherwise cut a new name from origin/" + $b + "; either way open a new PR and never commit on top of the merged tip.")
  }
}'
exit 0
