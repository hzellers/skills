---
name: triangulation-check
description: Use when the user says "triangulation check" — an external audit across separate artifacts (e.g. a persistent instructions file, a skill or policy file, and the actual code) that are each supposed to describe the same behavior, run after one of them changes. Trigger proactively right after editing any one artifact that has known siblings describing the same convention, to summarize how the others now read in light of that change — the user judges whether the drift is real and what to do about it, not the assistant.
---

# Triangulation check

An external audit: after changing one artifact, how do the artifacts that are supposed to agree with it read now?

## What it means

Some projects keep the same convention described in more than one place on purpose — a persistent instructions file states the rule, a skill file gives the detailed procedure, and the code is supposed to implement both. That's different from [drift check](../drift-check/SKILL.md), which audits redundancy *inside* one document. Triangulation check is for redundancy *across* documents: editing one of the set doesn't automatically update the others, and nobody may notice they've fallen out of agreement until someone hits the contradiction directly.

## Protocol

1. **Note the change.** What artifact was just edited, and what changed in it.
2. **Read each sibling artifact** — the other members of the set that are supposed to describe the same thing — and summarize how each one now reads in light of that change: still matches, contradicts, or is silent on the new behavior.
3. **Present the summary**, don't resolve it silently. The point of this check is surfacing the comparison so the person who owns intent for the project can judge whether the drift is acceptable, needs a fix, or actually reveals that the edit you just made was the wrong one.
4. **Don't force agreement unilaterally.** Editing the sibling artifacts to match without that judgment call risks propagating a mistake instead of catching one.

## When to run this

Any time you change one artifact in a set that's meant to stay synchronized — a rules file, a skill/policy file, and the code, or whatever the equivalent triad is for a given project.

**Root-level files are in the set.** A repository's root files (`README.md`, the root instructions file, any summary or memory file kept at the root) describe the project as a whole, so they go stale whenever something is added, removed or moved, or a project-level rule changes. After such a change, compare each against what's actually on disk and against each other, and drift-check each one's own wording. (In the project this came from, the first such pass found a README describing a retired track as active three months on, a structure tree missing two folders, and a memory file claiming something was absent that another doc stated.)

## Relationship to the other audits

[Drift check](../drift-check/SKILL.md) is the internal version of this same idea, scoped to one document. [Conformance check](../conformance-check/SKILL.md) goes one step further and checks actual behavior against whatever the documents (post-triangulation) say should have happened.
