# claude-box: working notes for Claude

## Stories

Planned work is in `docs/stories/`. Start from `index.md`, which gives the order, the
dependencies and the decisions made so far. Story 00 (the README rewrite) comes
before all the others.

## Updating the README with every story

Every story you implement must update `README.md` before it counts as done. Add the
bare minimum:

- At most **one line** under Features, and only if it's something a new user would
  want to know about.
- At most **one row** in the Reference table ("To… | Run"), for each new command or
  option a user would actually type.
- Nothing else. Explanations, edge cases, flags most people won't use, and the
  reasons behind decisions go in the right page under `docs/`, or only in
  `claude-box -h`.

Before finishing, check that `claude-box -h`, the README and `docs/` agree on command
and option names, and that the README is still about two screens long. If the README
has grown, move text out to `docs/`.

Until story 00 is done, the README still has its old layout. Keep changes to it
minimal and don't add new sections.
