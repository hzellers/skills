---
name: audited-pr-workflow
description: A git PR workflow where the agent opens a PR right after a branch's first push, keeps pushing to it, and merges the moment the task is actually done — no asking permission to merge, a revert is the rejection signal. Paired with mandatory, hard-gated session logs (how the work got done, not just what changed) and rule-directed conformance checks (how much of a decision was a written rule vs. judgment). Use when setting up or adopting a repo's PR/merge convention, when the user references "the neocompanion PR workflow" or an equivalent audited-merge convention, or when installing/updating the hooks, templates, or CLAUDE.md section this skill provides.
---

# Audited PR workflow

A git workflow, not a project-specific convention: extracted from `hzellers/neocompanion` after it had been battle-tested there across many real incidents (see each hook's own header comment for the incident that produced it). Nothing in it depends on what the repo builds — it's about how a change gets merged and how the reasoning behind it stays auditable afterward.

## What it is, in one paragraph

The agent opens a PR immediately after a branch's first push (not at the end of the task), keeps pushing further commits to that same PR, and merges it itself the moment the task is genuinely done — never pausing to ask "should I merge?". The architect of record's way of overriding a merge they disagree with is to revert it; that revert is the explicit, self-evident rejection signal, so there's no need for the agent to seek approval before every merge. In exchange for that autonomy, every task leaves two kinds of durable record: a **session log** (mandatory, hard-gated at merge) documenting how the work actually happened, including self-reported deviations from the rules; and, on request, a **conformance check** (rule-directed, not hard-gated) auditing how much of a task's decisions were rule-driven versus the model's own judgment.

The trade this makes explicit: the architect of record gives up pre-merge approval in exchange for a legible, checkable trail they can audit after the fact instead of gatekeeping before it.

## The core PR rule

1. **Open the PR right after the first push of a new branch** — before the task is finished, not after. This gives the task a real PR URL immediately, which the session log's `PR:` field needs (see below).
2. **Keep pushing further commits to that same open PR** as the task continues.
3. **Merge it via the repo's GitHub tool the moment the task is actually done.** Don't wait to be asked; don't ask for permission.
4. **A revert is the rejection signal.** If the architect of record disagrees with a merged change, they revert it — the agent doesn't need to (and shouldn't) hold merges hostage to advance sign-off.
5. **Start a new branch for each new task.** Once a branch's PR merges, that branch is dead — the next task branches fresh off the default branch, it doesn't push to the dead one again.
6. **Always output GitHub URLs as bare URLs**, never markdown link syntax (`[text](url)`) — a bare URL is tappable on mobile clients that don't render markdown links usefully; a hidden-behind-text link isn't.
7. **Re-read a rule from the remote default branch before defending past behavior against it.** A rule that lives in this same convention's own instructions file can change mid-session if another PR merges it — don't defend an action using a stale in-context copy of a rule that may have already moved.

## Session logs

**Every task gets a log file** at `docs/session-logs/YYYY-MM-DD-<task-slug>.md`, committed on the same branch as the work it describes. Full rationale, the log/chat split, and the template live in `assets/session-log-readme.md` — install it as `docs/session-logs/README.md` and read it before writing the first log.

In short: the log records *how the work got done* — which rules applied, decisions made, dead ends, and (most importantly) **every self-reported deviation from the working rules**, described plainly and without softening, especially the ones that felt justified in the moment. It is an audit artifact, not a status report — don't recite it back in chat.

**This is mechanically enforced, not just written down.** `assets/hooks/check-session-log-before-merge.sh` blocks the merge tool call when the branch has no changes under `docs/session-logs/`, or when its log still carries the unresolved `PR-PENDING` placeholder (see next section). No override — the fix is always to add or finish the log.

## Getting the PR field right (a name for a specific failure mode)

A session log's `PR:` field must be a real PR URL, or the literal placeholder `PR-PENDING` if the PR genuinely doesn't exist yet — **never a guessed or predicted number**. A number that happens to be right by incrementing "the last one merged was #N, so this is probably #N+1" is still a fabricated fact reported as verified; it only avoids detection when the guess happens to land correctly.

This is hard-gated by two paired hooks:
- `assets/hooks/record-confirmed-pr.sh` (`PostToolUse` on the repo's create-PR / read-PR / merge-PR tool calls) records every PR number an actual GitHub response has confirmed this session.
- `assets/hooks/check-pr-url-not-guessed.sh` (`PreToolUse` on `Edit`/`Write` to a session log or conformance check) blocks writing any `pull/N` reference that isn't in that confirmed set.
- `check-session-log-before-merge.sh` also blocks a merge if the log still has the placeholder in it.

No override on any of these three, matching the "no judgment call" pattern of the session-log gate itself.

## Conformance checks

A conformance check audits *how much of a task's decision-making came from written rules versus the model's own judgment* — a different cut through the same material a session log records. Full rationale, the discretion-tier rubric, and template live in `assets/conformance-check-readme.md` — install as `docs/conformance-checks/README.md`.

This is **rule-directed, not hard-gated**: it can be requested standalone, with no branch or PR in play yet, so there's no single tool call to hook it to. The obligation lives in prose (this skill's own install, folded into the adopting repo's instructions file) rather than a hook.

## Installing in a new repo

1. **Confirm prerequisites**: the repo needs an issue/PR flow on a git host with an MCP tool the agent can call for create/read/merge (this was built against the GitHub MCP tools).
2. **Create a small config file** at `.claude/pr-workflow.json` in the target repo: `{"owner": "<gh-owner>", "repo": "<gh-repo-name>"}`. Every hook below reads this instead of a hardcoded owner/repo, which is what makes them portable across repos and across a multi-repo session.
3. **Copy `assets/hooks/*.sh`** into the target repo's `.claude/hooks/`, keeping filenames. Make them executable.
4. **Wire them into `.claude/settings.json`**: `check-session-log-before-merge.sh` and `check-pr-url-not-guessed.sh` as `PreToolUse` hooks (the former matching the repo's merge-PR tool, the latter matching `Edit`/`Write`); `record-confirmed-pr.sh` as a `PostToolUse` hook matching the repo's create-PR/read-PR/merge-PR tools; `remind-pr-status.sh` as a `PreToolUse` hook matching `Bash`.
5. **Copy `assets/session-log-readme.md`** to `docs/session-logs/README.md`, and **`assets/conformance-check-readme.md`** to `docs/conformance-checks/README.md`, adapting the placeholder name for whoever holds final authority (see "Adapting to a new project" below).
6. **Add `assets/claude-md-section.md`'s content** into the repo's instructions file (CLAUDE.md or equivalent), adapting placeholders the same way.
7. **Verify**: feed `check-session-log-before-merge.sh` synthetic `PreToolUse` JSON for a merge call on a branch with no `docs/session-logs/` changes (should deny) and one with a proper log (should allow); feed `check-pr-url-not-guessed.sh` an `Edit` with an unconfirmed `pull/N` reference (should deny) and one after `record-confirmed-pr.sh` has recorded that number (should allow). Confirm `.claude/settings.json` is still valid JSON after editing.

## Updating an installed copy

If these `assets/` change after a repo already has this convention installed, diff the installed hooks and template headers against the current versions here and offer to sync — same pattern as any other installed convention. Never silently overwrite a repo's actual log or check *contents*, only the mechanism.

## Adapting to a new project

- **"The architect of record" is a stand-in.** Replace it with however the adopting project already names whoever holds final authority over merges — the important part is the authority split (agent decides *how*, that person decides *whether the outcome stands*, exercised via revert), not the label.
- **The owner/repo scoping lives in `.claude/pr-workflow.json`, not in the hooks themselves.** Never hardcode a repo identity into a hook script — that's what breaks portability and is the one thing that had to change when extracting this from its original repo.
- **Don't skip the config file even for a single-repo setup.** A session can still be multi-repo, and every hook needs a cheap, correct way to no-op on a tool call aimed at some other repo.
- **The discretion-tier rubric in `conformance-check-readme.md` is a starting point, not gospel** — treat early findings from it as provisional (see the file's own note) until a couple of real checks confirm it holds.
- **Don't add project-specific rules to these shared files.** A repo's own domain rules (what the code may or may not do, its architecture, naming) belong in that repo's own instructions file, referencing this convention rather than being folded into it.
