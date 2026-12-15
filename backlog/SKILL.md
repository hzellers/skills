---
name: backlog
description: A file-scoped ticketing convention — a finding gets recorded as a ticket against the specific file(s) it concerns, surfaces again whenever that file is touched, and must be dispositioned (fixed or flagged duplicate, or deferred or dropped by the user) before a change to that file ships. Use this skill when discussing or building a backlog/ticketing convention, tech-debt tracking, or a "record it instead of fixing it now" mechanism; when opening, dispositioning, or auditing a ticket; and especially when asked to install, update, or uninstall this convention in a project's `.claude/` directory and instructions file.
---

# Backlog

A file-scoped ticketing convention: a ticket attaches to a specific *file*, and a change to that file can't ship until every open ticket on it is dispositioned. (Published as `red-tag` until 2026-12-15, after manufacturing's 5S red-tag practice; renamed to match the name used in the project it came from.)

## Why this exists

Scoping a task to what was actually asked only holds up if findings outside that scope have somewhere to go. Without a place to put them, an agent facing "fix this now or lose it" will fix it now — which is exactly the scope-creep this convention exists to prevent. A ticket is that place: the finding gets recorded against the specific file(s) it concerns, resurfaces whenever that file is next touched, and must reach a real resolution before a change to that file ships — never silently lost, and never silently expanded into unrelated work either.

## Vocabulary

**Core nouns**

| Term | Meaning |
|---|---|
| **Issue** | The underlying finding — can span multiple files, multiple tickets. Lives wherever this project already tracks issues (GitHub Issues, by default). |
| **Ticket** | An issue attached to one specific file. |
| **Backlog index** | The local index of open tickets, keyed by file path — see "Installing" below. |

**Actions**

| Term | Meaning |
|---|---|
| **Apply** | Attach a ticket to a file (open an issue, or add a file to an existing one, and add the entry to the index). |
| **Remove** | Take a ticket off the index, once dispositioned. |
| **Disposition** | Resolve a ticket — reach one of the four outcomes below. |

**Dispositions, by authority**

| Disposition | Who decides | What happens |
|---|---|---|
| **Fixed** | Agent, no confirmation needed | The issue is addressed in code; ticket removed. Once every ticket on an issue is removed, the issue itself can close. |
| **Duplicate** | Agent proposes, the user confirms | Already tracked under a different issue — a factual claim, but one that gets confirmed before it's final, not decided unilaterally (see "Dispositioning a ticket" below). |
| **Deferred** | The user only | A justification gets added to the existing ticket; the issue stays open, paused. |
| **Dropped** | The user only | Closed without fixing — decided no longer relevant. |

**Outside the disposition set**

| Term | Meaning |
|---|---|
| **Watch** | Exempt while an objectively checkable trigger is unmet. Not a decision — any agent can verify the condition itself, so it isn't graded on the authority scale above at all. |

## Protocol

### Opening a ticket

Not every observation clears the bar. Log it only when it trips a real question (a breaking bug, a style-guide divergence, a silent-failure risk) *and* a cold agent — one with no memory of this conversation — could act on it from the ticket text alone. If you can't write it so the second is true, it isn't a ticket yet.

Ticket shape: a first line naming the file(s) it concerns, then what's wrong, why it matters, and how to verify a fix. Search existing issues before opening a new one — the same finding noticed twice is one ticket, not two.

### Encountering a ticket

Reading a file with an open ticket is informational — note it and carry on. *Changing* that file is different: every open ticket against it must reach a disposition before the branch ships. This asymmetry is deliberate: if reading were expensive, agents would read less, which is worse than the problem this prevents.

### Dispositioning a ticket

- **Fixed**: made the fix, remove the ticket, move on. No need to ask.
- **Duplicate**: name the issue you believe this duplicates and say so plainly — "this looks like a duplicate of #N, confirm?" — then wait. Don't close it yourself on the strength of your own read; a claim of duplication is a factual assertion, but factual assertions can still be wrong, and closing on a wrong one silently orphans a distinct finding.
- **Deferred** / **Dropped**: not yours to decide. Raise it to the user with the specifics; don't guess which one they'd pick.

Batch what needs the user's attention into one message at the end of a task — never one prompt per ticket.

### Watch tickets

A watch ticket records a decision *not* to act yet, plus the objective condition that would change that. It's exempt from the disposition requirement while that condition holds — confirm the trigger is unmet, note it, and leave it open. The trigger has to be answerable by looking (*"does a third instance of this exist yet?"*), not by judgment (*"is this worth it yet?"*) — a judgment-shaped trigger is a deferral, and deferrals belong to the user, not to an agent's discretion.

### A met trigger ends the watch

When you check a watch ticket's trigger and it is met, the exemption ends in the change you are already making: remove `[watch]` from its index rows and comment on the ticket naming what met the trigger. From then on it is an ordinary open ticket. A `[watch]` suffix left on a met trigger is silent, because the push reminder skips it, so nothing brings it back. (In the origin repo, a met trigger was noted in a session log, left suffixed "pending the user's call", then restored again by a revert; a review two weeks later found it.)

### Moving a file updates its tickets

A ticket's first line (the files it concerns) is what the index is rebuilt from and how agents find it. A change that moves, renames or deletes a file also updates every open ticket that lists the old path, and the matching index rows. (The origin repo hard-gates this with a commit hook after two tickets kept stale paths through moves.)

### A revert stamps its tickets

A change that reverts work updates every ticket that work closed or changed: a comment headed `↩️ Reverted by #<this change>` saying what holds now, and a reopen if the reverted work had closed it. A ticket's last word must not stay "Done" when it isn't. A revert also rewinds the index, so re-check every line it restores (a restored `[watch]` whose trigger is met comes off).

### Every observation ends in a ticket or a reason

If the project keeps session logs with an Observations section, that section is not a place for findings to wait; nothing reads it back. Before the log's last commit, end every bullet with one of: `→ #N` (a ticket, new or existing; "worth watching" means a watch ticket), `→ info` (a fact with nothing to act on or watch), `→ asked` (needs the user's judgment and was asked in this task's batched message). The test for `info` is the ticket bar run in reverse. (In the origin repo, about 420 observation bullets had produced about 12 tickets; a sample of 30 held 4–5 that cleared the bar. It is hard-gated there at merge.)

### Don't let a change auto-close a ticket it only partly fixes

GitHub closes any issue referenced as `fixes #N` / `closes #N` / `resolves #N` when the PR merges, whatever the rest of the sentence says. For partial progress write "progress on #N". (In the origin repo, "fixes #460 for these two files… 14 remain" closed #460 on merge and orphaned the rest.)

### In chat, reference tickets by link and title

A bare `#450` means opening the tracker to learn what is being discussed. In chat, give the full URL and its title or a one-line description. Inside issue bodies, PR descriptions and commit messages, bare `#450` is fine; the tracker renders it.

## Installing the backlog in a new project

1. **Confirm the prerequisite**: the project needs an issue tracker (GitHub Issues, enabled and reachable). Without one, there's nowhere for a ticket's issue to live.
2. **Copy `assets/check-backlog-on-push.sh`** into the target project's `.claude/hooks/` directory, keeping the filename. It auto-detects the repo's default branch (falls back to `main` if detection fails) — no per-project edits needed for that. Make it executable.
3. **Wire it into `.claude/settings.json`** as a `PreToolUse` hook matching `Bash`, alongside any existing push-time hooks. It's advisory (`additionalContext`, never `permissionDecision: deny`) — matching the reasoning in its own header comment: deferred and dropped tickets legitimately stay open, so a hard gate would be wrong here.
4. **Copy `assets/backlog-index-template.md`** to `.claude/backlog-index.md` in the target project. It's the local index, keyed by file path, with its own format-spec header already written in.
5. **Add `assets/claude-md-section.md`'s content** into the project's instructions file (CLAUDE.md or equivalent) — adapt "the user" to however that project refers to whoever holds final authority, and link to this skill instead of repeating the vocabulary table if the skill itself is checked into that project's `.claude/skills/`.
6. **Verify**: feed the hook synthetic `PreToolUse` JSON for a `git push` on a branch with no matching log entries (should stay silent), then one with a log entry for a changed file (should surface the reminder). Confirm `.claude/settings.json` is still valid JSON after the edit.

## Updating an installed copy

If this skill's own `assets/` change after a project already has this backlog installed, diff the installed hook and index-template header against the current versions here and offer to sync — same as updating any other installed convention. Don't silently overwrite a project's actual index *contents*, only the mechanism (hook script, template header, CLAUDE.md prose).

## Uninstalling

1. **Check `.claude/backlog-index.md` for open tickets first.** Don't remove the mechanism while tickets are still open — either disposition them, or explicitly tell the user they'll be orphaned and get their confirmation before proceeding.
2. Remove the hook's entry from `.claude/settings.json` and delete `.claude/hooks/check-backlog-on-push.sh`.
3. Delete `.claude/backlog-index.md` (after step 1 confirms it's empty or the user accepted the orphaning).
4. Remove the inserted section from the project's instructions file.

## Adapting to a new project

- **GitHub Issues must be enabled** on the target repo — check before installing, not after the first ticket needs somewhere to live.
- **The base branch is auto-detected** by the bundled hook (via the local `origin/HEAD` symbolic ref, falling back to `main`) — don't hardcode a branch name when adapting the script further.
- **"The user" is a stand-in.** Replace it with however the target project already names whoever holds final say (an "architect of record," a maintainer, a team lead) — the authority split itself (agent-decidable vs. user-only) is the load-bearing part, not the label.
- **Don't invent a taxonomy of ticket types beyond the four dispositions plus watch** unless the project's actual usage demonstrates a real gap — this set was arrived at by testing it against real cases, not designed in the abstract, and it's easy to over-elaborate a system like this past the point it's still helping.
