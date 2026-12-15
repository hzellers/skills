#!/usr/bin/env bash
# PreToolUse hook for Bash — surfaces open tickets for files in a push.
#
# Advisory, not blocking, and deliberately so: "deferred" and "dropped" tickets
# legitimately stay open, so "zero open tickets against changed files" is not a
# valid gate condition. Promote to a hard gate only once this advisory is
# demonstrably reasoned past in practice — a hard gate earned by evidence,
# not assumed up front.
#
# Reads .claude/backlog-index.md rather than querying the issue tracker: hooks
# are shell scripts and typically can't reach an API-backed MCP server, and
# a local lookup also keeps working when that server is unreachable.
set -u

INPUT=$(cat)
TOOL=$(printf '%s' "$INPUT" | jq -r '.tool_name // ""')
[ "$TOOL" = "Bash" ] || exit 0

CMD=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // ""')

# "Is this actually `git push`" — tolerant of `-C`/`-c` global flags before
# the subcommand, same detection shape used across this convention's sibling
# hooks in the project this was ported from.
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

REPO_ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
LOG="$REPO_ROOT/.claude/backlog-index.md"
[ -f "$LOG" ] || exit 0

# Base branch: prefer the locally-known remote default (set at clone time,
# or via `git remote set-head origin -a`); fall back to `main`. Deliberately
# not hardcoded, unlike the project this hook was ported from.
BASE_BRANCH=$(git -C "$REPO_ROOT" symbolic-ref refs/remotes/origin/HEAD 2>/dev/null | sed 's@^refs/remotes/origin/@@')
[ -z "$BASE_BRANCH" ] && BASE_BRANCH="main"

# Fail open on network trouble — this surfaces a convention, it should not
# turn a flaky fetch into a stuck session.
git -C "$REPO_ROOT" fetch origin "$BASE_BRANCH" --quiet 2>/dev/null || exit 0

CHANGED=$(git -C "$REPO_ROOT" diff --name-only "origin/$BASE_BRANCH...HEAD" 2>/dev/null)
[ -z "$CHANGED" ] && exit 0

HITS=""
while IFS= read -r rel; do
  [ -z "$rel" ] && continue
  line=$(grep -v '^[[:space:]]*#' "$LOG" 2>/dev/null | grep -F "$rel" | head -1)
  [ -z "$line" ] && continue
  # Drop the one category with no disposition-on-write obligation: [watch]
  # tickets, whose trigger is unmet. Listing a ticket an agent may not act on,
  # inside a message about staying in scope, is noise that gets the
  # actionable ones tuned out too.
  tickets=$(printf '%s' "$line" | tr ' ' '\n' | grep '^#[0-9]' | grep -v '\[watch\]' | tr '\n' ' ')
  tickets=$(printf '%s' "$tickets" | sed 's/[[:space:]]*$//')
  [ -z "$tickets" ] && continue
  HITS="${HITS}  ${rel} -> ${tickets}\n"
done <<< "$CHANGED"

[ -z "$HITS" ] && exit 0

jq -n --arg hits "$(printf '%b' "$HITS")" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    additionalContext: ("BACKLOG: files in this push have open tickets.\n\n" + $hits + "\nEvery open ticket against a file you are changing needs a disposition before this branch ships: fixed or flagged duplicate (yours to propose; duplicate still needs the user to confirm), or deferred/dropped (the user'\''s call, not yours). If already dispositioned, confirm the backlog index was updated in this branch. If not, batch what needs the user'\''s attention into one message rather than one prompt per ticket.")
  }
}'
exit 0
