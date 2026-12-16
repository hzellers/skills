---
name: add-to-glossary
description: Use when the user says "add it to the glossary" (or the older "name it and keep it"), or wants to coin or adopt a piece of reusable project vocabulary — a short term or phrase meant to be said in many future, unrelated conversations (like "drift check" or "architect of record" in a project that keeps such a glossary). Trigger when the user proposes a term explicitly ("let's call this X"), and proactively when the same concept keeps getting re-explained across conversations and would benefit from a fixed name — propose the term, don't just start using an invented one. Not for capturing an ordinary rule, decision, or insight into project docs — that broader, far more common case is the `capture-and-keep` skill; this one is specifically about establishing new vocabulary.
---

# Add it to the glossary

Coining or adopting a term: giving a recurring concept a fixed, reusable name, and adding it to the project's glossary.

(Published as `name-and-keep` until 2026-12-16. Renamed because the shared "…and keep it" phrasing made it read as an equal sibling of `capture-and-keep`, when it is a small special case of it.)

## What it means

Most captured insights are topical — a rule that lives wherever it applies, read once by whoever needs it there when they need it. Some things are different: a concept that gets talked about again and again, across many different contexts, where re-explaining it each time is real overhead. Giving that concept a short, fixed name — and writing that name down somewhere everyone (human and assistant) will see it — is what this skill is for.

This is narrower and rarer than plain capture. Coining a term is itself a kind of decision worth capturing (see `capture-and-keep`), but not every captured thing is a term. Most aren't.

## Recognizing when something is name-worthy

Ask: will this get *referenced by this name* across many different, unrelated future conversations — or does it only matter in the one place it applies?

- **Name-worthy**: a recurring audit pattern used across many kinds of tasks ("drift check"), a role label used constantly in conversation ("architect of record"), a recurring failure category worth flagging by name ("incident"). These earn their keep because saying the short name is faster than re-explaining the concept, over and over, forever.
- **Not name-worthy**: a specific rule about one file, a decision made for one feature, an insight that resolves one ambiguity. These are `capture-and-keep` material — write them down where they apply; no fixed vocabulary needed.

If in doubt, it's probably not name-worthy yet. A concept usually has to actually recur — get talked about more than once or twice — before the overhead of a fixed name pays for itself. Coining one too early just adds a word nobody uses.

## Protocol when triggered

1. **Don't just start using an invented term.** If the user hasn't proposed a specific word or phrase, propose one — a short, memorable, unambiguous label for the concept — and state what it means in one clear sentence. Vocabulary that appears in prose without ever being proposed and confirmed tends to drift in meaning between uses.
2. **Confirm the term and its definition** with the user before adding it anywhere. Both the word and its one-line meaning need sign-off — a coined term is much more expensive to fix later than a topical rule is to reword, since by the time a mismatch is noticed it may already be in use elsewhere.
3. **Find or create the project's vocabulary glossary.** Most projects that reach for this skill already have one (a glossary table in the root instructions file, a `TERMINOLOGY.md`). Use it if it exists. If it doesn't, ask the user where they'd like one before creating it unprompted — every future term will land there too, so it's worth a deliberate answer rather than an inline guess.
4. **Add the term as one entry**: the term itself, and a definition tight enough that a cold reader — someone who has never seen this conversation — could use it correctly on the strength of the entry alone. Don't rely on surrounding prose to carry meaning the entry itself should carry.
5. **Use the term consistently from then on.** The entire point of coining it was to stop re-explaining the concept — so once it's added, use it in place of the longer explanation, in this conversation and in later ones.

## What not to do

- Don't add an entry to the glossary for something that's really a topical rule — that's `capture-and-keep`'s job, and glossary entries that are really one-off rules make the glossary harder to scan for the terms that actually matter.
- Don't invent and start using a term without proposing it first — silent terminology invites the exact silent-reinterpretation problem a project's own working conventions may already warn against.
- Don't rename an existing term to fix an unrelated complaint. If a term already means something and the complaint is really about a *different* rule that happens to reference it, fix the rule, not the term — unless the term's own definition is what's actually wrong.

## Adapting to a new project

- If the project keeps a glossary already, add to it there, following its existing format.
- If it doesn't, and this is the project's first coined term, ask where one should live — a table in the root instructions file is a common default (see `capture-and-keep`'s own "Adapting to a new project" for the same reasoning), but don't assume without asking.
- A term coined for one skill's domain specifically, rather than the whole project, can live in that skill's own file instead of a project-wide glossary — the same domain-scoping logic `capture-and-keep` uses for topical entries.

## See also

`capture-and-keep` — the broader skill for capturing an ordinary rule, decision, or insight. Reach for that one first; most things worth writing down don't need to become a word people say.
