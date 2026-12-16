#!/usr/bin/env bash
# Restart a merged branch in place: point it at origin/<base> and push it, so
# the next task starts from fresh history under the same name (cloud sessions
# designate one branch name for the whole session). Usage:
#   .claude/scripts/restart-branch.sh [branch] [--dry-run]
# Requires a merge recorded this session by hooks/record-merged-branch.sh.
#
# After a squash merge the remote branch still holds the merged commits, so
# the push is forced. The lease is pinned to the recorded merged tip and the
# script refuses, changing nothing, if the remote branch holds anything else.
# A bare --force-with-lease is NOT safe here: the fetch the restart needs
# refreshes the very ref the lease compares against, so it silently erases a
# commit pushed after the merge (found by test in hzellers/neocompanion,
# 2026-11-11, where this script comes from).
set -u

# shellcheck source=../hooks/lib-pr-workflow.sh
. "$(dirname "$0")/../hooks/lib-pr-workflow.sh"

die() { echo "restart-branch: $*" >&2; exit 1; }

NAME=""
DRY=0
for a in "$@"; do
  case "$a" in
    -n|--dry-run) DRY=1 ;;
    -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) die "unknown option: $a" ;;
    *) [ -z "$NAME" ] && NAME="$a" || die "only one branch name allowed" ;;
  esac
done

prw_load_config || die "no usable .claude/pr-workflow.json next to this script"
REPO_ROOT="$PRW_ROOT"
B="$PRW_BASE"
cd "$REPO_ROOT" || die "cannot enter $REPO_ROOT"
git remote get-url origin >/dev/null 2>&1 || die "no 'origin' remote"

[ -n "$NAME" ] || NAME=$(git branch --show-current)
[ -n "$NAME" ] || die "detached HEAD: pass the branch name"
case "$NAME" in "$B"|main|master) die "refusing to restart '$NAME'" ;; esac

# Which commit was merged? First choice: the record record-merged-branch.sh
# wrote when this session merged the branch. Fallback: ask GitHub for the
# branch's most recently merged PR and take that PR's head commit, which is the
# tip GitHub merged. The record depends on the hooks running, and they don't
# always (a session started outside the repo may load none of them); without
# the fallback the restart gets done by hand, which is where it goes wrong.
MARKER="${PRW_STATE}last-merged-branch"
M_BRANCH=""; M_TIP=""; M_PR=""
if [ -f "$MARKER" ]; then
  M_BRANCH=$(sed -n 1p "$MARKER")
  M_TIP=$(sed -n 2p "$MARKER")
fi
if [ "$M_BRANCH" = "$NAME" ] && [ -n "$M_TIP" ]; then
  SOURCE="this session's merge record"
else
  GH_LINE=""
  if command -v gh >/dev/null 2>&1; then
    GH_LINE=$(gh api "repos/$PRW_OWNER/$PRW_REPO/pulls?head=$PRW_OWNER:$NAME&state=closed&per_page=100" \
      --jq '[.[] | select(.merged_at != null)] | sort_by(.merged_at) | last | select(. != null) | "\(.number) \(.head.sha)"' 2>/dev/null)
  fi
  [ -n "$GH_LINE" ] || die "no merge of '$NAME' recorded this session, and GitHub shows no merged PR from it (or could not be asked), so nothing to restart. For a brand-new branch: git fetch origin $B && git checkout -b <name> origin/$B"
  M_PR=${GH_LINE%% *}
  M_TIP=${GH_LINE#* }
  SOURCE="GitHub (PR #$M_PR, merged)"
  # The tip may not be in this clone (fresh container): fetch it from the PR ref.
  git cat-file -e "$M_TIP^{commit}" 2>/dev/null || git fetch -q origin "refs/pull/$M_PR/head" 2>/dev/null
fi
echo "restart-branch: merged tip ${M_TIP:0:9}, from $SOURCE"

git diff --quiet && git diff --cached --quiet || die "tracked files have uncommitted changes; commit or stash them first"

git fetch -q origin "$B" || die "could not fetch origin/$B"
MAIN_TIP=$(git rev-parse -q --verify origin/$B) || die "origin/$B not found after fetch"

# A merge-COMMIT merge keeps the branch's own commits in main's history, so a
# restart would still contain the merged tip and check-merged-branch-commit.sh
# would block every commit on it. Say so now instead of after a restart that
# looks successful.
if git merge-base --is-ancestor "$M_TIP" "$MAIN_TIP" 2>/dev/null; then
  die "the merged tip is already inside origin/$B (a merge-commit merge), so a same-name restart would be blocked by the commit gate. Use a new name: git checkout -b <name> origin/$B"
fi

REMOTE_TIP=$(git ls-remote --heads origin "refs/heads/$NAME" 2>/dev/null | cut -f1)
# Make the remote branch's commits local, so the ancestry test below can see them.
[ -n "$REMOTE_TIP" ] && git fetch -q origin "$NAME" 2>/dev/null

LOCAL_TIP=$(git rev-parse -q --verify "refs/heads/$NAME" 2>/dev/null)

# Where is the local branch?
#   RESET=1: still on the merged line, so it must be reset to origin/$B.
#   RESET=0: already restarted (or never held the merged work).
RESET=0
if [ -n "$LOCAL_TIP" ] && git merge-base --is-ancestor "$M_TIP" "$LOCAL_TIP" 2>/dev/null; then
  RESET=1
  EXTRA=$(git rev-list --count "$M_TIP..$LOCAL_TIP" 2>/dev/null || echo 0)
  if [ "$EXTRA" -gt 0 ]; then
    echo "restart-branch: local '$NAME' has $EXTRA commit(s) after the merged tip; they are not in the merged PR and a restart would orphan them:" >&2
    git log --oneline "$M_TIP..$LOCAL_TIP" >&2
    die "cherry-pick them onto a new branch first (git checkout -b <name> origin/$B && git cherry-pick ...), then restart"
  fi
else
  # Already restarted, or the branch does not exist locally. If it holds
  # commits origin/$B lacks, those are new work: leave the branch alone. If
  # everything on it is already in origin/$B (main has simply moved on),
  # nothing can be lost by moving it forward.
  if [ -n "$LOCAL_TIP" ] && [ "$LOCAL_TIP" != "$MAIN_TIP" ]; then
    if git merge-base --is-ancestor "$LOCAL_TIP" "$MAIN_TIP" 2>/dev/null; then
      RESET=1
    else
      echo "restart-branch: '$NAME' was already restarted and has its own commits; nothing to do."
      exit 0
    fi
  fi
fi

# How can the remote branch be brought level with origin/$B?
if [ -z "$REMOTE_TIP" ]; then
  MODE=plain; WHY="remote branch is gone (e.g. deleted when the PR merged); creating it"
elif [ "$REMOTE_TIP" = "$MAIN_TIP" ]; then
  MODE=plain; WHY="remote branch already equals origin/$B"
elif git merge-base --is-ancestor "$REMOTE_TIP" "$MAIN_TIP" 2>/dev/null; then
  MODE=plain; WHY="remote branch is contained in origin/$B (fast-forward)"
elif [ "$REMOTE_TIP" = "$M_TIP" ]; then
  MODE=lease; WHY="remote branch is exactly the merged tip; overwriting it with a lease pinned to that tip"
else
  echo "restart-branch: remote '$NAME' is at ${REMOTE_TIP:0:9}, which is neither the merged tip (${M_TIP:0:9}) nor part of origin/$B." >&2
  echo "It holds work that was never merged; not overwriting it. Commits on it that origin/$B lacks:" >&2
  git log --oneline -8 "$REMOTE_TIP" --not "$MAIN_TIP" "$M_TIP" >&2 2>/dev/null || echo "  (could not list them)" >&2
  die "decide what to do with that work first, or start a new branch name"
fi

if [ "$DRY" -eq 1 ]; then
  [ "$RESET" -eq 1 ] && echo "would reset '$NAME' to origin/$B (${MAIN_TIP:0:9})" || echo "'$NAME' needs no reset"
  echo "would push: $MODE ($WHY)"
  exit 0
fi

if [ "$RESET" -eq 1 ]; then
  git checkout -q -B "$NAME" origin/$B || die "checkout -B failed"
else
  git checkout -q "$NAME" 2>/dev/null || git checkout -q -B "$NAME" origin/$B || die "could not switch to '$NAME'"
fi

if [ "$MODE" = "lease" ]; then
  git push -q --force-with-lease="$NAME:$M_TIP" -u origin "$NAME" || die "push rejected (remote changed during the restart); local branch is already at origin/$B, re-run to retry"
else
  git push -q -u origin "$NAME" || die "push failed; local branch is already at origin/$B, re-run to retry"
fi

NOW=$(git ls-remote --heads origin "refs/heads/$NAME" | cut -f1)
[ "$NOW" = "$(git rev-parse HEAD)" ] || die "pushed, but the remote branch does not match HEAD (${NOW:0:9} vs $(git rev-parse --short HEAD))"

echo "restarted '$NAME' at $(git rev-parse --short HEAD) (origin/$B); remote branch matches. $WHY."
exit 0
