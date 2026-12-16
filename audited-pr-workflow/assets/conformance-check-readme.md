# Conformance checks

A saved audit of *how much of a task's decision-making came from written rules vs. the model's own judgment*. Where a session log records what happened during a task, a conformance check records an assessment made about a task — usually after the fact, sometimes by a different agent than the one that did the work.

**Path:** `docs/conformance-checks/YYYY-MM-DD-<task-slug>.md`
**Slug:** the same date+slug as the session log being audited, so the pair is findable from either direction.
**Committed:** via the normal branch → PR → merge flow, same as any other repo change. Not mechanically gated the way session logs are — this obligation is written as part of the term's glossary entry in the repo's instructions file instead, since a conformance check can be requested standalone with no branch or PR in play yet, so there's no single tool call to hook it to.
**Audience:** {ARCHITECT_OF_RECORD}, specifically for calibrating how much to trust a given class of the agent's decisions without re-deriving the breakdown each time.

---

## Why this exists

A session log's `Rules in play` table already lists which rules applied to a task, but it doesn't answer a sharper question: *of everything decided in this turn, how much was the project's rules talking, and how much was the model?* That's a different cut through the same material — not "was a rule followed," but "was there a rule to follow at all, and if so how much room did it leave."

Conformance checks make that cut explicit and durable, using a fixed rubric so the cut is repeatable instead of re-invented per check:

| Tier | Meaning |
|---|---|
| **Hard-gated** | A hook enforces it mechanically. Zero discretion — the action is blocked or allowed, nothing in between. |
| **Rule-directed** | Explicit written prose mandates it. Discretion only in *how* to satisfy the rule, never in *whether* to. |
| **Pattern-matched** | A rule directs following existing precedent (e.g. "look at neighboring code for current conventions") but doesn't specify which precedent or how closely to hew to it. |
| **Model-judgment** | No rule at all. A design, naming, or editorial call made from first principles — reuse taste, risk assessment, information architecture, anything not written down anywhere. |

A task is rarely one tier straight through. The useful output of a conformance check is the *mix* — which decisions were load-bearing on written rules and which weren't, so {ARCHITECT_OF_RECORD} can tell where their own review attention is actually needed versus where a hook or explicit rule already had it covered.

**Grade the record before trusting it.** A session log's existence isn't the same as it being usable here — judge whether it actually narrates *decisions*, not just *outcomes*. A log that explains reasoning is usable; one that only confirms something changed isn't, and untracked work often has no record at all. If nothing adequate exists for the task under review, say so and stop rather than substituting the code (or, when the auditing agent did the work itself, conversational memory) for the missing record — that swaps "did the process follow the rules" for the weaker "does the result look fine."

**Treat early findings from this rubric as provisional**, not settled, until several real checks have used it. A pattern in where discretion concentrates (e.g. process mechanics landing hard-gated/rule-directed, while what actually gets built landing model-judgment) is worth noting the first time it appears and worth re-checking, not assuming, thereafter.

---

## Template

```markdown
# Conformance check: <task name>

**Date:** YYYY-MM-DD
**Session log audited:** `docs/session-logs/YYYY-MM-DD-<task-slug>.md`
**Requested by:** <{ARCHITECT_OF_RECORD}, in their own words if it was a specific question — or "self-initiated" / "another agent" if not>

## Question asked
What was actually asked, verbatim or close to it, and how it was read.

## Discretion breakdown
| Decision | Source | Tier | Notes |
|---|---|---|---|

## Findings
Anything that stood out while doing this audit: a rule silently applied that wasn't obvious from the diff, a decision that had no rule behind it at all and maybe should, a gap in the rules themselves. Distinct from the session log's own `Deviations` table — cross-reference it rather than duplicating it; this section is about what the *mix* of tiers reveals, not about re-litigating whether a rule was broken.

## Follow-ups
Anything worth capturing/naming as a result of running this check (new glossary term, new rule, a backlog ticket) — or "None."
```

---

## See also

- The repo's instructions file (CLAUDE.md or equivalent) → the rule that makes these saved, and why it's rule-directed rather than hard-gated
- `docs/session-logs/README.md` — the paired artifact this reads
