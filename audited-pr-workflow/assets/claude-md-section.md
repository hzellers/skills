## Pull requests

**Open the PR right after the first push of a new branch** — before the task is finished, not after. Keep pushing further commits to that same open PR as the work continues; merge it via the git host's tool once the task is actually done. Don't wait to be asked to merge, and don't ask for permission. The PR is the audit trail; the merge is the delivery. If {ARCHITECT_OF_RECORD} disagrees with the work, they revert — that's the explicit rejection signal.

Opening early rather than at the end isn't just habit: it gives the task a real PR URL to work with from early on, which the session log's `PR:` field needs (see `docs/session-logs/README.md` → *Getting the PR field right*) — there's no editing a branch after it merges, so that field has to be right before then, not fixed up after.

**Always output GitHub URLs as bare URLs, never as markdown link syntax.** A bare URL (`https://github.com/...`) is tappable on mobile clients that don't render markdown links usefully; a markdown link (`[text](url)`) hides the URL behind rendered text and can't be tapped reliably there. This applies to PR links, issue links, and any other git-host resource.

**Start a new branch for each new change.** Once a branch's PR is merged that branch is dead, so the next task branches fresh off the default branch rather than pushing to it again. This is about starting a *new* task — it is not a per-push rule: while a task is still in progress its PR stays open and further commits go to that same branch.

When a git push is about to run, the pre-push hook injects a reminder to check PR status — read it and act:

| PR status | Action |
|---|---|
| Open | Push to the existing branch; the PR updates automatically |
| Merged | The branch's work is already merged. Push to a new branch and open a new PR. |
| Closed (not merged) | Assess whether to reopen (if the work is still relevant) or create a new branch/PR |

## Session logs

**Every task gets a log file** at `docs/session-logs/YYYY-MM-DD-<task-slug>.md`, committed on the same branch as the work it describes. Format, template, and rationale live in `docs/session-logs/README.md` — read it before writing your first one.

**This is mechanically enforced, not just written down.** `.claude/hooks/check-session-log-before-merge.sh` blocks the merge tool call when the branch being merged has no changes under `docs/session-logs/`. No override — the fix is always to add the log.

**The `PR:` field's own anti-guessing rule is separately hard-gated too.** `.claude/hooks/check-pr-url-not-guessed.sh` blocks writing an unconfirmed PR URL into a session log or conformance check, and the merge-time gate above also blocks a lingering `PR-PENDING` placeholder. Full mechanism in `docs/session-logs/README.md` → *Getting the PR field right*.

The log records *how the work got done*: the steps, the rules consulted, the options weighed and dropped, and every place you departed from the working model. The diff shows what changed; the log shows the reasoning that produced it, which is where drift actually happens and which neither the diff nor the chat summary reveals.

**Write it as part of the task, not after.** Reconstructing reasoning later loses exactly the detail that makes the log worth having.

**Self-report deviations, especially the justified-feeling ones.** Name the rule, the reasoning that got past it, and the outcome — plainly, without softening, and without omitting it because the result turned out fine. {ARCHITECT_OF_RECORD} decides what a deviation means; your job is to make it visible.

**Don't recite the log back in chat.** It's an audit artifact, not a status report. Chat gets the substance; the log gets the process.

## Conformance checks

**Every conformance check gets a saved file** at `docs/conformance-checks/YYYY-MM-DD-<task-slug>.md` — same date+slug as the session log it audits. Format and template live in `docs/conformance-checks/README.md`.

**Saving is not a follow-up step you do after answering in chat — it's part of what running the check *is*.** A conformance check that only exists as chat scrollback isn't finished, the same way a task isn't done until its PR is merged.

**This is rule-directed, not hard-gated** — a conformance check has no single tool call to anchor a hook to (it can be requested standalone, with no branch or PR open yet), so the obligation lives here in prose instead.
