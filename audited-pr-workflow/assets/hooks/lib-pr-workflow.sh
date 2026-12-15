# Sourced (not executed) by every hook in this convention, and by
# ../scripts/restart-branch.sh. Two jobs:
#
# 1. Config. Reads .claude/pr-workflow.json, found relative to THIS file
#    (hooks live in .claude/hooks/), not via the shell's current directory:
#    in a multi-repo session the cwd can be another repo or a parent folder.
#      PRW_OWNER, PRW_REPO   from "owner" / "repo" (required)
#      PRW_BASE              from "base" (default "main")
#      PRW_ROOT              the repo root (the folder holding .claude/)
#      PRW_STATE             prefix for per-clone state files under .git/
#    prw_load_config returns 1 when the config is missing or incomplete;
#    callers then exit 0 (fail open: a convention, not a lock).
#
# 2. Recognising `gh api` PR calls in a Bash command. Ported from
#    hzellers/neocompanion (2026-12-06): cloud sessions stopped reliably
#    having the GitHub MCP tools, the REST API through `gh api` is what works,
#    and every hook keyed only on the MCP tool names silently stopped firing.
#    The MCP matchers stay supported as a fallback.
#      GH_MERGE   1 if the command merges  (gh api -X PUT repos/O/R/pulls/N/merge)
#      GH_CREATE  1 if it creates          (gh api repos/O/R/pulls -f head=... [no -X GET])
#      GH_READ    1 if it reads            (gh api repos/O/R/pulls/N [no write method])
#      GH_PR      the merge's PR number when written literally, else ""
#    A recogniser, not a parser: it reads command text, so a path built from a
#    shell variable can't be numbered, and a `gh api` line inside a heredoc can
#    match. Both errors are tolerable (see each hook).

prw_load_config() {
  local here cfg
  here=$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd) || return 1
  cfg="$here/../pr-workflow.json"
  [ -f "$cfg" ] || return 1
  PRW_OWNER=$(jq -r '.owner // ""' "$cfg" 2>/dev/null)
  PRW_REPO=$(jq -r '.repo // ""' "$cfg" 2>/dev/null)
  PRW_BASE=$(jq -r '.base // "main"' "$cfg" 2>/dev/null)
  [ -n "$PRW_OWNER" ] && [ -n "$PRW_REPO" ] || return 1
  PRW_ROOT=$(cd "$here/../.." && pwd) || return 1
  PRW_STATE="$PRW_ROOT/.git/pr-workflow-"
  return 0
}

GH_MERGE=0; GH_CREATE=0; GH_READ=0; GH_PR=""

gh_pr_classify() {
  GH_MERGE=0; GH_CREATE=0; GH_READ=0; GH_PR=""
  local cmd="$1"
  local base="repos/$PRW_OWNER/$PRW_REPO/pulls"
  local re
  re=$(printf '%s' "$base" | sed 's/[.]/\\./g')
  # `gh` must start a command (line start, or after ; & | ( or $( ), so
  # `echo gh api ...` and prose in quoted strings don't count.
  printf '%s' "$cmd" | grep -Eq '(^|[;&|(]|\$\()[[:space:]]*gh[[:space:]]+api[[:space:]]' || return 0
  printf '%s' "$cmd" | grep -qF "$base" || return 0

  if printf '%s' "$cmd" | grep -Eq "${re}/[^[:space:]\"'/]+/merge" \
     && printf '%s' "$cmd" | grep -Eq '(-X|--method)[[:space:]=]+PUT'; then
    GH_MERGE=1
    GH_PR=$(printf '%s' "$cmd" | grep -oE "${re}/[0-9]+/merge" | head -1 | grep -oE '[0-9]+/merge' | grep -oE '^[0-9]+')
  fi
  if printf '%s' "$cmd" | grep -Eq "${re}([?\"'[:space:]]|\$)" \
     && printf '%s' "$cmd" | grep -Eq '(^|[[:space:]])(-f|-F|--field|--raw-field|--input)([[:space:]=]|$)' \
     && ! printf '%s' "$cmd" | grep -Eq '(-X|--method)[[:space:]=]+GET'; then
    GH_CREATE=1
  fi
  if printf '%s' "$cmd" | grep -Eq "${re}/[^[:space:]\"'/]+([?\"'[:space:]]|\$)" \
     && ! printf '%s' "$cmd" | grep -Eq '(-X|--method)[[:space:]=]+(PUT|PATCH|POST|DELETE)'; then
    GH_READ=1
  fi
  return 0
}

# What a Bash tool call printed, from a PostToolUse payload ($1 = the JSON).
gh_pr_stdout() {
  printf '%s' "$1" | jq -r '
    (.tool_response // "") as $r
    | if ($r|type) == "object" then ($r.stdout // $r.output // "")
      elif ($r|type) == "array" then ([$r[]? | select(.type=="text") | .text] | join(""))
      else ($r|tostring) end
  ' 2>/dev/null
}

# True when a gh merge's output says it merged: "merged": true, a bare `true`
# (--jq .merged), or the API's "successfully merged" message. A gh merge is
# refused routinely (405 while mergeability is computed, checks pending), and
# treating a refusal as a merge would block the next commit on an unmerged branch.
gh_pr_output_merged() {
  printf '%s' "$1" | grep -Eq '"merged"[[:space:]]*:[[:space:]]*true|^[[:space:]]*true[[:space:]]*$|successfully merged'
}
