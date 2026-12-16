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
# Mechanism: record-confirmed-pr.sh (PostToolUse on `gh api` PR calls through
# Bash, and on the GitHub MCP PR tools) appends every PR number this session has
# actually confirmed via a real GitHub response to
# .git/pr-workflow-confirmed-pr-numbers. This hook extracts every pull/N
# reference in the new content and blocks unless every one of them is in
# that file.
#
# No override. The fix is always one of:
#   - the PR doesn't exist yet: write the literal placeholder `PR-PENDING`
#     instead of a real-looking URL
#   - the PR exists but wasn't confirmed this session (e.g. citing an old,
#     already-merged PR in a conformance check): read it first
#     (`gh api repos/O/R/pulls/N --jq .html_url`), then write the URL
#
# Scoped to docs/session-logs/*.md and docs/conformance-checks/*.md only.
set -u

# shellcheck source=lib-pr-workflow.sh
. "$(dirname "$0")/lib-pr-workflow.sh"
prw_load_config || exit 0

INPUT=$(cat)
TOOL=$(printf '%s' "$INPUT" | jq -r '.tool_name // ""')
[ "$TOOL" = "Edit" ] || [ "$TOOL" = "Write" ] || exit 0

FILE=$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // ""')
case "$FILE" in
  */docs/session-logs/*.md|*/docs/conformance-checks/*.md) ;;
  *) exit 0 ;;
esac
# Only files in this repo (a session can hold several repos).
case "$FILE" in "$PRW_ROOT"/*) ;; *) exit 0 ;; esac

# Write carries the new file in .content; Edit carries the new text in
# .new_string. Concatenating both covers either tool without branching.
CONTENT=$(printf '%s' "$INPUT" | jq -r '(.tool_input.content // "") + "\n" + (.tool_input.new_string // "")')

# Only this repo's PR links: the marker holds this repo's PR numbers, so another
# repo's pull/N could be wrongly blocked, or wrongly passed when the numbers
# collide. Links to other repos are not checked.
PRW_URL_RE="github\.com/$(printf '%s/%s' "$PRW_OWNER" "$PRW_REPO" | sed 's/[.]/\\./g')/pull/[0-9]+"
NUMBERS=$(printf '%s' "$CONTENT" | grep -oE "$PRW_URL_RE" | grep -oE '[0-9]+$' | sort -u)
[ -n "$NUMBERS" ] || exit 0

MARKER="${PRW_STATE}confirmed-pr-numbers"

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
      permissionDecisionReason: ("Blocked: this file references PR #(s) " + $nums + " not confirmed by an actual GitHub response (gh api or the GitHub MCP PR tools) this session. Never guess or predict a PR number. If it does not exist yet, write the literal placeholder PR-PENDING instead. If it already exists (e.g. an old PR you are citing), read it first to confirm the number (gh api repos/OWNER/REPO/pulls/N --jq .html_url), then write the URL. See docs/session-logs/README.md -> \"Getting the PR field right\".")
    }
  }'
  exit 0
fi

exit 0
