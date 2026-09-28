#!/usr/bin/env bash
# PreToolUse hook for Bash — reminds about PR status before a `git push`.
#
# Three states:
#  - No PR yet for this branch: open one right after this push, per the
#    audited-pr-workflow convention — don't wait until the task is finished.
#  - PR open: nothing to do, just keep pushing to it.
#  - PR merged: the branch is dead. Push to a new branch and open a new PR.
#
# Advisory only — this hook cannot itself call the git host's API, so it
# reminds rather than deciding the state itself.
set -u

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

jq -n '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    additionalContext: "REMINDER: This is a git push. Check this branch'\''s PR status (via the repo'\''s read-PR tool, or your knowledge from earlier this task) and act on it: no PR yet -> open one right after this push, per the audited-pr-workflow convention (do not wait until the task is finished); PR open -> nothing to do, keep pushing to it; PR merged -> this branch is dead, push to a new branch and open a new PR instead."
  }
}'
exit 0
