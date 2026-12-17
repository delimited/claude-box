# claude-box: next stories

This plan comes from talking through two ideas:

1. A box that builds a real project (for example Java with Maven or Gradle) without
   you writing its Dockerfile by hand.
2. Committing and pushing to GitHub from inside the box, using SSH keys that stay on
   the host in KeePassXC.

Each story is a vertical slice: one change to the script, the image and the docs,
which can be built, tested and shipped by itself.

## Stories

| # | Story | Depends on | Size |
|---|---|---|---|
| 00 | [A short README: what it is, what it does, how to use it](00-trim-readme.md) (**top priority**) | none | M |
| 01 | [Push and pull over SSH from inside the box (opt-in)](01-ssh-agent-forwarding.md) | none | S |
| 02 | [A shared base image that project Dockerfiles build on](02-shared-base-image.md) | none | M |
| 03 | [Generate a project's Dockerfile on first run](03-generate-dockerfile-on-first-run.md) | 02 | L |
| 04 | [Regenerate a project's Dockerfile on request](04-regenerate-dockerfile.md) | 03 | S |
| 05 | [Keep build tool caches between runs](05-persistent-build-caches.md) (suggested, not discussed) | none | M |
| 06 | [Debian 13 (Trixie) slim base, built in stages](06-trixie-multi-stage-base.md) | none | M |

Do 00 first: every other story changes the README, so it should add to the new
layout. After that, 01, 02, 05 and 06 don't depend on each other and can be done in
any order. 03 needs 02, and 04 needs 03.

## Already done

These came up on the call, but the code already handles them:

- **Git in the default image.** The `Dockerfile` already installs `git`, along with
  `ripgrep`, `curl` and `ca-certificates`. Once Story 02 is done, it comes from the
  base image, so every project has it.
- **Git identity.** `claude-box` passes your `user.name` and `user.email` (the
  project's config, else your global config) in as `GIT_AUTHOR_*` and
  `GIT_COMMITTER_*`.
- **Matching UID.** The image is built with your UID and GID, which Story 01 needs so
  the container can use the SSH agent socket.

## Decisions so far

- The README becomes a short introduction (what it is, its features, getting started)
  and a "to do this, run that" reference. The detail moves to `docs/`. New features
  add a bullet and a reference row, not paragraphs. This rule is in `CLAUDE.md` at the
  root of the repository, so it applies to every story.

- The default Dockerfile becomes a shared base image, `claude-box-base`, built locally
  by claude-box (no registry needed). Project Dockerfiles start `FROM claude-box-base`
  and only add what that project needs. Tools for every project, such as `jq`, go in
  the base.
- There's one base, with only generic tools in it. Language toolchains (Java, Node,
  Python and so on) go in each project's own Dockerfile. A hierarchy of bases (general,
  then Java, then Node) was discussed and left for later.
- The base moves to Debian 13 (Trixie) slim, to match the host, and is built in
  stages. It isn't distroless: Claude needs a shell and tools, and project files need
  `apt-get`.
- A generated Dockerfile is written once, to `.claude-box/Dockerfile`, and then
  belongs to the project. Later runs use it as it is.
- Regenerating is only on request (a flag) and relies on git: it refuses outside a
  repository, and asks before overwriting uncommitted edits.
- Your keys never enter the container. Only the host agent's socket is mounted into
  it.
- The SSH agent is opt-in: it's mounted only with `--ssh-agent` or
  `CLAUDE_BOX_SSH_AGENT=1`. While it's mounted, Claude could push wherever your keys
  can reach, until KeePassXC locks.
- The VS Code dev container gets claude-box's agent only with the flag. VS Code's own
  sharing of its SSH agent and git credentials can't be turned off from
  `devcontainer.json`, so it stays: a dev container trusts VS Code. This is
  documented rather than worked around (see Story 01).

## Still to decide

Nothing major. Each story lists its own smaller open questions.
