# Story 04: Regenerate a project's Dockerfile on request

[Back to the index](index.md)

## Why

Once a project has a `.claude-box/Dockerfile`, claude-box always uses it. That keeps
builds stable. But projects change: you move to Java 21, switch from Maven to Gradle,
or add a native dependency. When that happens you need a way to ask for the file to be
written again. Git is the safety net: regenerating overwrites the file, and
`git diff` shows exactly what changed, so you can keep it or revert it.

## What changes

A `--regenerate` flag (short form to be decided) on `run`, `shell` and `devcontainer`,
for example `claude-box --regenerate my-project`. It runs the generation from
[Story 03](03-generate-dockerfile-on-first-run.md), skipping that story's "file
doesn't exist" check, then carries on with the usual command.

Before overwriting, it checks git:

| Situation | What happens |
|---|---|
| The project isn't a git repository | Refuse, saying that regenerating needs git so the change can be reviewed and undone |
| The file is committed, with no local changes | Overwrite, then print `git diff --stat -- .claude-box/Dockerfile` and a hint to review it |
| The file has uncommitted changes | Warn that these edits will be lost. With a terminal, ask `[y/N]`; without one, refuse unless `-y` is passed |
| The file is untracked (never committed) | Same as uncommitted: git couldn't bring it back |

Also:

- Passing both `--regenerate` and `-f` is an error, because `-f` already says which
  Dockerfile to use.
- If regeneration fails the build twice (see Story 03), put the old file back, so a
  failed attempt never leaves the project worse off.
- Also regenerate the image (that happens anyway, since every run builds) and, for
  `devcontainer`, rewrite `devcontainer.json` as usual.

## Acceptance criteria

- [ ] In a git project with a committed file, `--regenerate` rewrites it and the change
      shows in `git diff`.
- [ ] Outside a git repository it refuses and changes nothing.
- [ ] With uncommitted edits it asks first. Answering no changes nothing. Without a
      terminal it refuses unless `-y` is given.
- [ ] If the regenerated file won't build, the previous file is back in place
      unchanged.
- [ ] `--regenerate -f path` gives an error.
- [ ] `-h` and the README list the flag.

## Depends on

[Story 03](03-generate-dockerfile-on-first-run.md), for the generation step itself.
