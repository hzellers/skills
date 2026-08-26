---
name: conformance-check
description: Use when the user says "conformance check" or asks whether the rules were actually followed on a piece of work — an audit of the assistant's actual behavior against the project's documented working model (its written conventions, rules, protocols), read from a record of what happened (a session log, saved transcript, or PR/commit history), not from the code itself. Trigger when reviewing a past task for process adherence, or when a session log convention exists and a task just finished.
---

# Conformance check

Audits the assistant, not a document: given the rules that were supposed to apply, did the actual work follow them?

## What it means

[Drift check](../drift-check/SKILL.md) and [triangulation check](../triangulation-check/SKILL.md) both audit documents against each other. This one is different in kind — it audits *behavior* against documents. Given a working model (rules and conventions written down somewhere) and a record of a specific task, check whether what actually happened during that task matches what the rules said should happen.

This requires an actual record of the task — a session log, a saved transcript, detailed commit messages, a PR description that narrates what was done and why. The code diff alone isn't enough: it shows *what* changed, not whether the *process* that produced it followed the rules (did it ask before a risky edit, did it check the right file first, did it skip a step it was supposed to take).

## Protocol

1. **Identify the working model** — the specific rules that were supposed to govern the task being checked.
2. **Locate the record** — the artifact that shows what actually happened. If none exists, say so plainly; don't substitute the code diff and call it equivalent, and don't reconstruct the record from memory if it wasn't written down at the time.
3. **Go rule by rule** (or spot-check the salient ones on a long record) and note matches and divergences.
4. **Report deviations as incidents** (see below) — plainly, without softening, and without omitting ones that turned out fine in the end. A conformance check that reports only compliance isn't doing its job.

## Incidents

A deviation from the working model, surfaced by a conformance check or self-reported at the time it happened. Treat the term as neutral — an incident gets reviewed, it isn't something to apologize for. A review can conclude any of three things, and all three are useful outcomes: the rule was wrong, the rule was unclear, or the assistant made a mistake. The point of running the check is finding out which, not assigning blame.

## Adapting to a new project

This check has a hard dependency the other two don't: a standing record of past work. If the project doesn't already keep one — no session-log convention, no saved transcripts, PR descriptions that are just titles — a conformance check can't run yet. That's worth surfacing as a gap in its own right (the project may want to adopt a record-keeping habit, akin to [name-and-keep](../name-and-keep/SKILL.md)'s session-log convention) rather than quietly working around the absence.

## Relationship to the other audits

The third member of the family: drift check audits one document internally, triangulation check audits documents against each other, conformance check audits behavior against the documents.
