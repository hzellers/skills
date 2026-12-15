## Backlog

Observations that aren't this task's job go into a **ticket**, not into the work — a finding attached to the specific file(s) it concerns, surfaced again whenever that file is next touched, recorded instead of acted on out of scope. Full protocol and vocabulary: the `backlog` skill.

**Source of truth is the issue tracker.** `.claude/backlog-index.md` is a local path -> issue-number lookup only — it holds no ticket content and is not a backup. Whichever agent applies or removes a ticket updates this file in the same commit.

**The bar for opening one:** it trips a real question (a breaking bug, a style divergence, a silent-failure risk) *and* a cold agent could act on it from the ticket alone.

**Reading a ticketed file is free; writing to it isn't.** Every open ticket against a file you're changing needs a disposition before that branch ships.

**Four dispositions, two authority levels:**

| Disposition | Who decides |
|---|---|
| Fixed | Agent, no confirmation needed |
| Duplicate | Agent proposes, **[the user]** confirms |
| Deferred | **[the user]** only |
| Dropped | **[the user]** only |

A **watch** ticket is not a disposition — it's exempt while an objectively checkable trigger is unmet, verifiable by any agent without judgment. If the trigger is a judgment call ("is this worth it yet?") rather than a fact ("does X exist yet?"), it's a deferral, not a watch, and belongs to **[the user]**.

**Never close a ticket as no-longer-relevant on your own judgment.** That's the one thing that would hollow out the whole mandate — allowing it means the cheapest response to an inconvenient finding is always to drop it.

**A met watch trigger ends the watch** in the change that finds it: remove `[watch]`, comment on the ticket. **Moving a file updates its tickets** and index rows. **A revert stamps its tickets** (`↩️ Reverted by #N`, reopen if needed). **Every session-log observation ends in `→ #N`, `→ info` or `→ asked`.** **Never `fixes #N` a ticket you only partly fixed.** **In chat, give a ticket's link and title**, not a bare number. Details: the `backlog` skill.

**Batch the ask.** Everything that needs **[the user]**'s attention goes in one message at the end of a task — never one prompt per ticket.

<!--
Replace [the user] above with however this project already names whoever
holds final authority (an "architect of record," a maintainer, a lead) —
the authority split itself is what matters, not the label. Delete this
comment once adapted.
-->
