---
name: name-and-keep
description: Use when the user says "name it and keep it" (or asks "worth naming and keeping?") — it signals that an insight from the current conversation should be captured into a persistent project doc before it evaporates. Also trigger proactively, and err on the liberal side, whenever you notice a decision, rule, correction, or hard-won piece of reasoning that isn't written down anywhere and will matter again later — a proactive trigger always discloses the concept and what prompted it before asking the user to accept, reject, or discuss, so raising it often costs little.
---

# Name it and keep it

A verbal shorthand for: *this is worth more than this conversation — write it down before it's gone.*

## What it means

Over a working session, decisions get made and reasoning gets worked out that would be expensive to re-derive later. Most of it is specific to the task at hand and doesn't need to be saved. But some of it is a durable rule or convention that should govern future work — and if it only lives in this conversation's history, it's effectively lost the moment the session ends or context rolls off.

"Name it and keep it" is the trigger for that second category, and it works in both directions:

- **User → assistant**: "name that and keep it" means stop and go capture what was just decided.
- **Assistant → user**: "worth naming and keeping?" is how the assistant flags a moment that looks worth persisting, without unilaterally deciding to write it down on its own authority.

## Protocol when triggered

The flow differs depending on who raised it, because a user-initiated trigger already carries consent to capture something — a proactive one doesn't yet.

### When the user says it

"Name that and keep it" (or equivalent) means they've already decided this is worth persisting. Go straight to work:

1. **Pause.** Don't fold the capture step into whatever edit you're already making — it's a distinct action, not a side effect of one.
2. **Identify what to capture.** State the rule or insight in a sentence or two, separated out from the surrounding conversation.
3. **Propose phrasing and location.** Where should this live? A project instructions file, a skill file, a decisions log, a README section — whatever this project's existing persistent-doc structure already is. If it's unclear which doc owns this kind of rule, ask rather than guessing.
4. **Confirm** with the user before writing, unless they've already given you the exact phrasing to use.
5. **Update the doc** — the rule itself, plus a brief rationale. A rule without its rationale tends to get silently violated later by someone (including a future instance of the assistant) who doesn't understand what it's protecting against.

### When the assistant raises it proactively

Here, nothing has been agreed to yet — the trigger is the assistant's judgment call that something looks worth keeping, and it needs sign-off before writing anything. Bias toward raising this often; the cost of a false positive is just one extra prompt the user can wave off, and the cost of staying silent is the insight quietly disappearing. When it fires, lay out three things as plain text, in this order:

1. **What the term means.** A sentence or two on the "name it and keep it" concept itself — this can't assume the reader already has it loaded.
2. **What triggered it.** Name the specific thing in the conversation (a decision, a correction, a piece of reasoning) that prompted the suggestion — not the skill firing, the actual content that looked worth keeping.
3. **A plain-text choice**, not a tool-driven question: accept, reject, or discuss (e.g. accept with feedback). Something like: *"Accept, reject, or want to discuss it first?"*

Only proceed to the identify/propose/confirm/update steps above once the user has explicitly accepted. A discuss response can turn into an accept after some back-and-forth — treat that the same as a direct accept once it lands there.

## Format for a captured entry

What gets captured isn't always a rule in the "must follow this" sense — it's just as often a decision, a convention, or a piece of reasoning worth having on hand later. The format below works the same regardless of which it is; "rule" below is shorthand for whatever this entry turns out to be.

State it plainly, then the rationale, then a dated note anchoring it to whatever prompted it:

> **One-line name or statement of what's being captured.** What it means or requires.
>
> (Named and kept YYYY-MM-DD: what actually happened that made this worth writing down — the specific incident, not a generic justification.)

The dated, incident-anchored rationale matters more than it looks. An entry justified only in the abstract invites a future reader to reason their way around it ("this doesn't really apply to my case"). One anchored to a real incident is harder to talk yourself past.

## What not to do

- Don't silently decide something isn't worth keeping and drop it. If unsure, raise it — the disclosure step is what makes over-flagging cheap, so lean toward surfacing rather than filtering on the assistant's own judgment.
- Don't skip straight to the identify/propose/confirm/update steps on a proactive trigger. Disclosure (concept + what prompted it) and an explicit accept always come first — an accept is a one-time yes for this instance, not standing permission to skip disclosure next time.
- Don't use a tool-driven question (e.g. a multiple-choice prompt) for the accept/reject/discuss choice. Ask it in plain text.
- Don't write the entry without its rationale.

## Most entries are topical, not additions to a glossary

It's easy to assume this protocol is always adding a row to some running list of named things — it usually isn't. Most captured entries are a specific rule, decision, or convention, and they belong wherever they're topically relevant in the doc: a rule about editing a particular kind of file belongs in the section about editing that kind of file, not in a central index.

A small glossary of *process vocabulary* — short phrases reused as shorthand across many unrelated future conversations, like "name it and keep it" itself — is a different, narrower thing. Some projects keep one (this skill's own source project keeps a "Collaboration idioms" table for exactly this). That table isn't where a regular captured entry goes just because it went through this protocol; it's reserved for the rare case where what's being captured *is itself* a new piece of shorthand vocabulary, not a topical rule. When in doubt: if the thing being named will get referenced by that name across many different topics later, it's glossary material; if it only matters in the one place it applies, it's topical.

## Adapting to a new project

The mechanics above are project-agnostic; only the *location* — the question raised in "Propose phrasing and location," under "When the user says it" — needs to be filled in for wherever this is deployed:

- If the project has a root instructions file (CLAUDE.md, AGENTS.md, a README "conventions" section), that's usually the default home for a captured entry, placed topically per the section above.
- If what's being captured is specific to one skill's domain rather than the whole project, it can live in that skill's own file instead.
- If neither exists yet, ask the user where they'd like a persistent-conventions doc to live before writing anything — don't invent the structure unprompted.
- If what's being captured is process vocabulary rather than a topical rule (see above), check whether the project already keeps a glossary/idioms table for that purpose before creating one unprompted.
