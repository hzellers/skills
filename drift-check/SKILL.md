---
name: drift-check
description: Use when the user says "drift check" or asks whether a document is still internally consistent — an audit of one document, checking that every representation of the same fact (a table row, a diagram label, prose, a code contract, an example) still agrees with the others after an edit. Trigger proactively right after editing any document that states the same information in more than one form, before moving on, since that's exactly when drift gets introduced.
---

# Drift check

An internal-consistency audit: does this one document still agree with itself after the edit that was just made to it?

## What it means

Some documents say the same thing more than once, in different forms — a table summarizing a rule that's also explained in prose, a diagram with labels that are also described in text, a function's comment restating its contract. That redundancy is often intentional (different readers use different forms), but it creates a failure mode: editing one form and forgetting the others leaves the document contradicting itself. Nobody notices until someone reads the stale form and acts on it.

A drift check is the deliberate pass that catches this before it ships.

## Protocol

1. **Read for intent first.** What does the document actually mean to require here — the rule's real trigger, scope, or claim? The letter gets audited against that, not against a fixed checklist.
2. **Identify the forms.** List every place in the document that states it, wherever the wording lives: table row, prose paragraph, diagram label, code signature, example, cross-reference, **and headings**. A heading is a statement too, and can contradict its own body. (In the project this came from, a section heading implied risk-based judgment that its own body text forbade; the check, then worded as a list of forms without headings, missed it through two edits.)
3. **Compare pairwise.** For each pair, check they say the same thing — not just that both exist, but that neither contradicts or is now missing the update.
4. **Report the outcome**, even if it's "no drift found." This is a check with a result, not a silent background pass — state what you looked at and what you found.
5. **Resolve.** Fix clear-cut contradictions directly. If it's ambiguous which representation is now correct (the edit might have been wrong, not the other forms), raise it rather than guessing.

## When to run this

Right after any edit to a document that has more than one representation of the same fact — don't wait to be asked. The whole reason drift checks exist is that the person making the edit is focused on the one form they're changing and won't reliably remember to check the others themselves.

## Relationship to the other audits

This is the innermost of a three-level family. Drift check looks *inside* one document. [Triangulation check](../triangulation-check/SKILL.md) looks *across* separate documents. [Conformance check](../conformance-check/SKILL.md) looks at *behavior* against the documents. Run the narrowest one that applies — most edits only need a drift check.
