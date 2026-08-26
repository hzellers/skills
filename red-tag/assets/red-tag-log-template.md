# Red tag log

Path -> open issue numbers. **Not a backup.** The issue tracker is the source
of truth and holds all tag content; this file holds only the lookup, so that:

- `check-red-tag-on-push.sh` can find tags by file. Hooks are shell scripts
  and typically can't reach an API-backed issue tracker.
- The lookup keeps working when that tracker is unreachable.

If this file were lost, nothing would be lost with it — it can be rebuilt
from every open issue's own file list.

## Maintenance

Whichever agent applies or removes a tag updates this file **in the same
commit**. The log only needs to be roughly right: a stale entry causes an
unnecessary reminder, which is the safe direction to be wrong in.

## Format

    <repo-relative path>  #<issue> [#<issue> ...]

One suffix marks a tag with no disposition-on-write obligation, excluded
from the push reminder entirely: `#123[watch]` — its stated trigger is
unmet, so acting on it would be wrong. Remove the suffix once the trigger
fires and the tag becomes an ordinary one.

Lines starting with `#` are comments. Paths with no open tags are simply
absent.

## Log

