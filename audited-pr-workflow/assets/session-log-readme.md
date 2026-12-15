# Session logs

One file per task, written by the agent, recording **how the work actually got done** — not what changed (the diff says that) but which rules were consulted, which decisions were judgment calls, and where the agent departed from the working model.

**Path:** `docs/session-logs/YYYY-MM-DD-<task-slug>.md`
**Committed:** on the same branch as the work it describes, so log and change land together. The `PR:` field is real from the start — see **Getting the PR field right** below.
**Audience:** {ARCHITECT_OF_RECORD}, and any agent asked to run a conformance check later.

---

## Why this exists

{ARCHITECT_OF_RECORD} does not read the repo's code directly. That leaves two windows onto a task: the chat summary and the merged diff. Neither shows the reasoning — which rule the agent applied, which it weighed and set aside, which it never noticed. Those are exactly the places where an agent drifts from the working model, and they are invisible in both windows.

Two failure modes this is built to catch:

1. **Rule present, rule broken.** The convention was in context and got violated anyway. This is common and almost never deliberate — it needs a record, not a reminder.
2. **Assumption shipped as fact.** Something was reported as done when it was really done-and-unverified. The log forces the assumption to be written down, where it can be noticed.

Both are **incidents** — things to review, not things to apologize for. A review can conclude the rule was wrong, the rule was unclear, or the agent erred. All three are useful; all three are likelier if the deviation was written down while it was fresh.

---

## The split: log vs. chat

Process narration doesn't need to live in chat — it's **relocated here**, where it stays auditable without costing {ARCHITECT_OF_RECORD}'s attention.

| Goes in the log | Goes in chat |
|---|---|
| Step-by-step of what was done | What changed, and why that shape |
| Which rules applied and how they were read | Observations about the architecture |
| Routine protocol (branch state, push, PR, merge) | Risks, and anything unverified |
| Dead ends and rejected approaches | Genuine forks needing a decision |
| **Self-reported deviations** | The bare PR URL |

---

## Self-reporting is the whole point

The log must name **every** place the agent departed from the working model — including, especially, departures that felt justified at the time. Those are the ones a judgment-based gate lets through, so they are the ones worth capturing.

- Write the deviation plainly: the rule, the reasoning that got past it, the outcome.
- Do not soften it. Do not omit it because the result was fine.
- A log that records only compliance is worthless as an audit artifact.

{ARCHITECT_OF_RECORD} decides what a deviation means. The agent's job is to make it visible.

---

## Getting the PR field right

The `PR:` field must be either a real PR URL or the literal placeholder `PR-PENDING` — never a guessed or predicted number.

**If the PR doesn't exist yet when this file gets drafted, write `PR-PENDING`.** That's the one acceptable placeholder: a fixed, mechanically-recognizable token, not prose describing an intention to fix it later. Replace it with the real URL the moment the create call returns one — before merging, which is enforced (see below), not just expected.

This isn't usually needed: the PR is open from right after the branch's first push, for every task, so by the time this file gets written the real URL is normally already available — just copy it in. `PR-PENDING` exists for the gap case, not as the default path.

**Never compute, increment, or predict a PR number.** Copy the URL verbatim from an actual GitHub response this session (a `gh api` call that created, read or merged the PR and printed its URL, or the GitHub MCP PR tools) — never "the last one merged was #N, so this is probably #N+1." A guess that happens to be right is still a fabricated fact reported as verified; it just didn't get caught this time.

**This is mechanically enforced end to end, not just written down:**
- `check-pr-url-not-guessed.sh` (`PreToolUse` on `Edit`/`Write`) hard-blocks writing any `pull/N` URL into a session log or conformance check unless PR #N has actually been confirmed this session. Confirmation comes from `record-confirmed-pr.sh` (`PostToolUse` on `gh api` PR calls through Bash and on the GitHub MCP PR tools), which records every PR number a real response has verified. For `gh api` it reads the command's output, so print the URL (`--jq .html_url`). Citing an older, already-merged PR that this session hasn't otherwise touched requires reading it first — that's the confirmation, not extra ceremony.
- `check-session-log-before-merge.sh` additionally blocks the merge itself if the branch's session log still contains the literal `PR-PENDING` placeholder, so a task can't reach merge with the field left unresolved.
- No override on either gate: the fix is always to get the real number, never to reason past the block.

## Template

Why the header has `Loaded at start` and Kickoff is required: in the repo this came from, logs thinned out over time. Kickoff went from present in 97% of logs in one month to 32% within three months, and with it any statement of what was read first. Sampling the transcripts behind those logs found tasks that never loaded their skill and said nothing, and a log that cited a skill the session had only searched, never loaded. One header line makes both visible.

```markdown
# <Task name>

**Date:** YYYY-MM-DD
**Branch:** <branch>
**Files touched:** <paths>
**PR:** <bare URL, or the literal placeholder `PR-PENDING` if none exists yet — resolved to a real URL before this file's final commit; see "Getting the PR field right" above>
**Loaded at start:** <every skill actually invoked and instruction file actually read before work began, or `none`>

## Task as received
What was asked, in {ARCHITECT_OF_RECORD}'s framing. Note anything ambiguous and how it was read.

## Kickoff
Required, two or three lines. Starting state (branch, anything already open or half-done), and what was read first and why that order.

## Steps
Numbered. What was done, and the reasoning at each decision point — including
options considered and dropped.

## Rules in play
Name the file or skill each rule comes from, and cover every source listed in
`Loaded at start`. A rule cited from a source that was never loaded is a finding.
| Rule | Source | How it was applied |
|---|---|---|

## Deviations
Every departure from the working model, or an explicit "none" — never silence.
Any source counts: the project's instructions file, a skill, a hook, a user instruction.
| # | Rule | What happened | Why it got past | Outcome |
|---|---|---|---|---|

If the rule did not fit the case, say so in Outcome and what it should say instead.
That line is how a rule's author finds out it needs changing.

## Unverified
What is being reported as done that was not actually confirmed, and what
confirming it would take. Specific to this change only: leave out caveats that
apply to every task in the project, and write `None` when that is true.

## Observations
Things noticed that weren't part of the ask — architectural drift, latent
risks, patterns worth naming. This is the section {ARCHITECT_OF_RECORD} reads to keep a
mental model of a codebase they never open directly.
```

---

## See also

- The repo's instructions file (CLAUDE.md or equivalent) → the rule that makes these mandatory
- `docs/conformance-checks/README.md` — the audit that reads these files
