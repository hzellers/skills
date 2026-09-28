#!/usr/bin/env bash
# PreToolUse hook for Edit/Write — hard-blocks writing an unconfirmed GitHub
# PR URL into a session log or conformance check.
#
# Ported from hzellers/neocompanion (promoted to hard-gated 2026-09-05, after
# a second same-shape incident repeated a PR number GUESSED by incrementing
# the last known merged PR, written into a log before the real PR existed).
# An advisory reminder only guarantees the question gets asked, not that the
# guess never lands on disk.
#
# Mechanism: record-confirmed-pr.sh (PostToolUse on the repo's create-PR /
# read-PR / merge-PR tools) appends every PR number this session has
# actually confirmed via a real GitHub response to
# .git/pr-workflow-confirmed-pr-numbers. This hook extracts every pull/N
# reference in the new content and blocks unless every one of them is in
# that file.
#
# No override. The fix is always one of:
#   - the PR doesn't exist yet: write the literal placeholder `PR-PENDING`
#     instead of a real-looking URL
#   - the PR exists but wasn't confirmed this session (e.g. citing an old,
#     already-merged PR in a conformance check): read it via the repo's
#     read-PR tool first, then write the URL
#
# Scoped to docs/session-logs/*.md and docs/conformance-checks/*.md only.
set -u

INPUT=$(cat)
TOOL=$(printf '%s' "$INPUT" | jq -r '.tool_name // ""')
[ "$TOOL" = "Edit" ] || [ "$TOOL" = "Write" ] || exit 0

FILE=$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // ""')
case "$FILE" in
  */docs/session-logs/*.md|*/docs/conformance-checks/*.md) ;;
  *) exit 0 ;;
esac

# Write carries the new file in .content; Edit carries the new text in
# .new_string. Concatenating both covers either tool without branching.
CONTENT=$(printf '%s' "$INPUT" | jq -r '(.tool_input.content // "") + "\n" + (.tool_input.new_string // "")')

NUMBERS=$(printf '%s' "$CONTENT" | grep -oE 'github\.com/[^/[:space:]]+/[^/[:space:]]+/pull/[0-9]+' | grep -oE '[0-9]+$' | sort -u)
[ -n "$NUMBERS" ] || exit 0

REPO_ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
MARKER="$REPO_ROOT/.git/pr-workflow-confirmed-pr-numbers"

UNCONFIRMED=""
while IFS= read -r n; do
  [ -z "$n" ] && continue
  if [ ! -f "$MARKER" ] || ! grep -qxF "$n" "$MARKER"; then
    UNCONFIRMED="${UNCONFIRMED}${n},"
  fi
done <<< "$NUMBERS"

if [ -n "$UNCONFIRMED" ]; then
  UNCONFIRMED="${UNCONFIRMED%,}"
  jq -n --arg nums "$UNCONFIRMED" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: ("Blocked: this file references PR #(s) " + $nums + " not confirmed by an actual create-PR/read-PR/merge-PR result this session. Never guess or predict a PR number. If it does not exist yet, write the literal placeholder PR-PENDING instead. If it already exists (e.g. an old PR you are citing), read it via the repo'\''s read-PR tool first to confirm the number, then write the URL. See docs/session-logs/README.md -> \"Getting the PR field right\".")
    }
  }'
  exit 0
fi

exit 0
