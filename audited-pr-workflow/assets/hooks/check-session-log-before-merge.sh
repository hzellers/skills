#!/usr/bin/env bash
# PreToolUse hook for the repo's merge-PR tool — blocks merging a PR whose
# branch never added a session log, or whose session log still carries the
# mandatory PR-PENDING placeholder (docs/session-logs/README.md -> "Getting
# the PR field right") instead of this PR's real URL.
#
# Ported from hzellers/neocompanion (2026-08-26), where a prose-only "every
# task gets a log file" rule was found to have been skipped on 4 merged PRs
# since it took effect, spanning both trivial and substantial work. A hard
# gate is earned by evidence an advisory gets reasoned past, not assumed up
# front — that was the evidence.
#
# Gates at merge, not push: a push-time hook can't verify a PR exists yet or
# read anything back from one (no GitHub API access at that point). Merge is
# already the point of no return for everything else about a PR, so it's the
# natural place to check this too.
#
# No override: the fix is always to add the log, not to reason about whether
# this task needed one.
#
# Reads owner/repo from .claude/pr-workflow.json (see this skill's SKILL.md
# "Installing" step 2) rather than a hardcoded identity, so the same script
# works unmodified across repos. The merge tool call carries owner/repo
# directly — check that against the config before doing anything else,
# since git rev-parse --show-toplevel resolves against the shell's current
# directory, which has nothing to do with which repo the call actually
# targets in a multi-repo session.
#
# TOOL_NAME below must be set to match the adopting repo's actual merge-PR
# tool name (e.g. mcp__github__merge_pull_request) at install time.
set -u

TOOL_NAME="${PR_WORKFLOW_MERGE_TOOL:-mcp__github__merge_pull_request}"
PR_NUMBER_FIELD="${PR_WORKFLOW_PR_NUMBER_FIELD:-pullNumber}"

INPUT=$(cat)
TOOL=$(printf '%s' "$INPUT" | jq -r '.tool_name // ""')
[ "$TOOL" = "$TOOL_NAME" ] || exit 0

REPO_ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
CONFIG="$REPO_ROOT/.claude/pr-workflow.json"
[ -f "$CONFIG" ] || exit 0
CFG_OWNER=$(jq -r '.owner // ""' "$CONFIG")
CFG_REPO=$(jq -r '.repo // ""' "$CONFIG")

OWNER=$(printf '%s' "$INPUT" | jq -r '.tool_input.owner // ""')
REPO=$(printf '%s' "$INPUT" | jq -r '.tool_input.repo // ""')
[ "$OWNER" = "$CFG_OWNER" ] && [ "$REPO" = "$CFG_REPO" ] || exit 0

PR_NUMBER=$(printf '%s' "$INPUT" | jq -r --arg f "$PR_NUMBER_FIELD" '.tool_input[$f] // ""')

# Fail open on network/infra trouble — this hook enforces a convention, it
# shouldn't turn a flaky fetch into a stuck session.
DEFAULT_BRANCH=$(git -C "$REPO_ROOT" symbolic-ref refs/remotes/origin/HEAD 2>/dev/null | sed 's@^refs/remotes/origin/@@')
DEFAULT_BRANCH="${DEFAULT_BRANCH:-main}"
if ! git -C "$REPO_ROOT" fetch origin "$DEFAULT_BRANCH" --quiet 2>/dev/null; then
  exit 0
fi

CHANGED=$(git -C "$REPO_ROOT" diff --name-only "origin/$DEFAULT_BRANCH...HEAD" -- 'docs/session-logs/*.md' 2>/dev/null)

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
  case "$rel" in
    docs/session-logs/[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]-*.md) ;;
    *) continue ;;
  esac
  if git -C "$REPO_ROOT" show "HEAD:$rel" 2>/dev/null | grep -qE '^\*\*PR:\*\* *PR-PENDING *$'; then
    PLACEHOLDER_FILES="${PLACEHOLDER_FILES}${rel}\n"
  fi
done <<< "$CHANGED"

if [ -n "$PLACEHOLDER_FILES" ]; then
  jq -n --arg pr "$PR_NUMBER" --arg files "$(printf '%b' "$PLACEHOLDER_FILES")" --arg owner "$CFG_OWNER" --arg repo "$CFG_REPO" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: ("Blocked: merging PR #" + $pr + " but this session log still has the PR-PENDING placeholder instead of the real URL:\n" + $files + "\nReplace it with https://github.com/" + $owner + "/" + $repo + "/pull/" + $pr + ", commit, push, then merge.")
    }
  }'
  exit 0
fi

exit 0
