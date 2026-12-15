---
name: conformance-check
description: Use when the user says "conformance check" or asks whether the rules were actually followed on a piece of work — an audit of the assistant's actual behavior against the project's documented working model (its written conventions, rules, protocols), read from a record of what happened (a session log, saved transcript, or PR/commit history), not from the code itself. Trigger when reviewing a past task for process adherence, or when a session log convention exists and a task just finished.
---

# Conformance check

Audits the assistant, not a document: given the rules that were supposed to apply, did the actual work follow them?

## What it means

[Drift check](../drift-check/SKILL.md) and [triangulation check](../triangulation-check/SKILL.md) both audit documents against each other. This one is different in kind — it audits *behavior* against documents. Given a working model (rules and conventions written down somewhere) and a record of a specific task, check whether what actually happened during that task matches what the rules said should happen.

This requires an actual record of the task. The code or file diff alone isn't enough: it shows *what* changed, not whether the *process* that produced it followed the rules (did it ask before a risky edit, did it check the right file first, did it skip a step it was supposed to take). A record's whole job is to preserve the *why* and *how* that the end state doesn't carry on its own.

## Protocol

1. **Identify the working model** — the specific rules that were supposed to govern the task being checked.
2. **Locate and grade the record** — the artifact that shows what actually happened (see "What counts as an adequate record" below). Existence isn't enough; it has to actually be usable for this purpose.
3. **Go rule by rule** (or spot-check the salient ones on a long record) and note matches and divergences.
4. **Report deviations as incidents** (see below) — plainly, without softening, and without omitting ones that turned out fine in the end. A conformance check that reports only compliance isn't doing its job.

## What counts as an adequate record

Don't equate "a record exists" with "a record is usable here." Judge each one by whether it captures *decisions*, not just *outcomes*:

- **Usually adequate**: a session log or saved transcript that narrates what was decided and why; a PR or commit message that explains the reasoning, not just the change; a changelog entry written the same way.
- **Usually not adequate on its own**: commit messages like "fix bug" or "update config" — they confirm something changed and roughly what, but say nothing about whether the process behind it followed any rule. Git history without narrative messages is a *change log*, not a *process log*, and a conformance check needs the latter.
- **Often nonexistent**: local working files, scratch folders, anything not pushed or written down anywhere — there may be no record of what happened, only the current state of the files.

Expect a mix of all three across one person's or one team's actual work — a repo with narrative PR descriptions here, one with terse commits there, plenty of untracked local work with nothing at all. So don't ask "does this project have a record?" as a single yes/no; ask it **per artifact**, for the specific task under review.

## Read the record, even if you did the work

When the auditing agent is the one that did the task, in the same session, it's tempting to answer from memory of the conversation instead of reading the saved record. The two usually agree, so the shortcut is invisible. It isn't equivalent: the saved record is the artifact of record, and re-reading it is what catches where memory and the record have quietly diverged (a detail summarized differently than logged, a deviation that never made it into the file). Read the file before writing the check, every time. Memory is no more a substitute for the record than the code is.

## When there's no adequate record for this task

Don't fall back to reading the code and treating it as a substitute — that quietly changes the question being answered, from "did the process follow the rules" to "does the result look fine," which is a different and weaker check. Say plainly that no adequate record exists for this task, and stop the check there.

But treat the gap itself as a finding, not just a dead end: the absence of a usable record is exactly the kind of working-model decision [capture-and-keep](../capture-and-keep/SKILL.md) exists to surface. If this looks like a one-off (this particular task just wasn't logged), note it and move on. If it looks like a pattern — this keeps being the reason conformance checks can't run — that's worth a "worth capturing and keeping?" of its own: not inventing a record-keeping system unprompted, but naming the gap and asking whether it's worth deciding on one now.

## Incidents

A deviation from the working model, surfaced by a conformance check or self-reported at the time it happened. Treat the term as neutral — an incident gets reviewed, it isn't something to apologize for. A review can conclude any of three things, and all three are useful outcomes: the rule was wrong, the rule was unclear, or the assistant made a mistake. The point of running the check is finding out which, not assigning blame.

## Relationship to the other audits

The third member of the family: drift check audits one document internally, triangulation check audits documents against each other, conformance check audits behavior against the documents.
