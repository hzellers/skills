## Red Tag

Observations that aren't this task's job go into a **red tag**, not into the work — a finding attached to the specific file(s) it concerns, surfaced again whenever that file is next touched, recorded instead of acted on out of scope. Full protocol and vocabulary: the `red-tag` skill.

**Source of truth is the issue tracker.** `.claude/red-tag-log.md` is a local path -> issue-number lookup only — it holds no tag content and is not a backup. Whichever agent applies or removes a tag updates this file in the same commit.

**The bar for opening one:** it trips a real question (a breaking bug, a style divergence, a silent-failure risk) *and* a cold agent could act on it from the ticket alone.

**Reading a tagged file is free; writing to it isn't.** Every open tag against a file you're changing needs a disposition before that branch ships.

**Four dispositions, two authority levels:**

| Disposition | Who decides |
|---|---|
| Fixed | Agent, no confirmation needed |
| Duplicate | Agent proposes, **[the user]** confirms |
| Deferred | **[the user]** only |
| Dropped | **[the user]** only |

A **watch** tag is not a disposition — it's exempt while an objectively checkable trigger is unmet, verifiable by any agent without judgment. If the trigger is a judgment call ("is this worth it yet?") rather than a fact ("does X exist yet?"), it's a deferral, not a watch, and belongs to **[the user]**.

**Never close a tag as no-longer-relevant on your own judgment.** That's the one thing that would hollow out the whole mandate — allowing it means the cheapest response to an inconvenient finding is always to drop it.

**Batch the ask.** Everything that needs **[the user]**'s attention goes in one message at the end of a task — never one prompt per tag.

<!--
Replace [the user] above with however this project already names whoever
holds final authority (an "architect of record," a maintainer, a lead) —
the authority split itself is what matters, not the label. Delete this
comment once adapted.
-->
