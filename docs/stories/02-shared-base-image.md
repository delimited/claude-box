# Story 02: A shared base image that project Dockerfiles build on

[Back to the index](index.md)

## Why

Today a project gets either the default Dockerfile or its own
`.claude-box/Dockerfile`, which has to repeat everything in the default: Node,
Claude Code, git, the UID setup and the entrypoint. If you add a tool that every
project should have, such as `jq`, you have to add it to each project's file as well.

Instead, the default Dockerfile becomes a **base image** that claude-box builds
itself. A project's Dockerfile starts `FROM claude-box-base` and only adds what that
project needs, the same way you'd build on any published image. Anything added to the
base reaches every project the next time it runs.

There's **one** base, and it holds only generic tools (git, jq, curl, ripgrep and so
on). Language toolchains go in each project's own Dockerfile. We considered a
hierarchy (a general base, then Java and Node bases on top) and decided against it
for now: it adds images to maintain, and needs rules for picking one and for mixed
projects. If the same toolchain ends up in many projects, revisit this.
[Story 06](06-trixie-multi-stage-base.md) covers what goes in the base.

## No registry needed

Docker keeps images you build in its local image store, and a later build can start
`FROM` any of them by name. Nothing is pushed or pulled. The only rule is that the
base has to be built before a project image that uses it, and claude-box takes care
of that.

## What changes

1. **Build the base first, every run.** Build `~/.config/claude-box/Dockerfile` (the
   current default) as `claude-box-base`, with the `UID`/`GID` build args and the
   label `claude-box.base=1`. Docker's cache keeps this to about a second when nothing
   has changed. Then build the project image as today.
2. **Project images.**
   - With a `.claude-box/Dockerfile` (or `-f`): build it as the project's image, as
     today. It's expected to start `FROM claude-box-base`, but one that doesn't still
     works.
   - Without one: tag `claude-box-base` as the project's image too, so `list`,
     `clean`, labels and dev containers carry on working as they do now.
3. **A project Dockerfile is short**, for example:
   ```dockerfile
   FROM claude-box-base
   USER root
   RUN apt-get update && apt-get install -y --no-install-recommends maven \
    && rm -rf /var/lib/apt/lists/*
   USER node
   ```
   The base sets the user, `WORKDIR`, `ENTRYPOINT` and Claude's environment, so the
   project file doesn't repeat them. It does have to switch back to `USER node` after
   installing as root.
4. **`update`.** Rebuild the base with `--pull --no-cache`, for the latest Node and
   Claude Code. Then rebuild the project image with `--no-cache` but **without**
   `--pull`: `--pull` would try to fetch `claude-box-base` from Docker Hub and fail,
   because it only exists locally.
5. **`list` and `clean`.** `list` shows the base image on its own line. `clean` with
   no project also removes the base, after asking as it does now. `clean my-project`
   leaves it alone. `uninstall.sh` already matches `claude-box-*`, so it finds the
   base too.
6. **Docs.** The README's "Which Dockerfile is used" section explains the base, and
   gives the example above as the way to add tools for one project. Edit the base (the
   copy in `~/.config/claude-box/`) for tools that every project should have.
7. **Existing project files** that copy the whole default keep working, unchanged. The
   README suggests changing them to `FROM claude-box-base`.

## Trade-offs

- A project Dockerfile now needs claude-box to have built the base, so it won't build
  on its own, or on a machine without claude-box. For a personal tool, with the file
  kept in git, that's acceptable. Generated files say so in their header comment
  ([Story 03](03-generate-dockerfile-on-first-run.md)).
- The base is built with your UID and GID, so it belongs to this machine and this
  user. That's no change from today.
- Building `FROM` a local image works with Docker's default builder. A `buildx`
  builder using the `docker-container` driver can't see local images. claude-box uses
  the default builder, so this only matters if you've changed it. Check this and note
  it in the README.

## Acceptance criteria

Done. One change from the plan above: a project without its own Dockerfile gets a
one-line `FROM claude-box-base` image rather than a second tag on the base. A tag
can't carry the project's label, which `list`, `clean` and `shell` rely on.

- [x] Adding `jq` to `~/.config/claude-box/Dockerfile` makes it available in every
      project on that project's next run, without changing any project files.
- [x] A project with a five-line `.claude-box/Dockerfile` starting
      `FROM claude-box-base` builds and runs, as your UID, with Claude starting as
      usual.
- [x] A project with no `.claude-box/Dockerfile` works exactly as today.
- [x] An existing `.claude-box/Dockerfile` that copies the whole default still builds.
- [x] `claude-box update my-project` picks up the latest Claude Code in both the base
      and the project image, and doesn't try to pull `claude-box-base`.
- [x] On a machine with no `claude-box-base` yet (after `clean`), the first run
      builds it with no extra step.
- [x] `list` shows the base; `clean` with no project removes it after asking.
- [x] `devcontainer` and `shell` work for projects with and without their own file.

## Depends on

Nothing. [Story 03](03-generate-dockerfile-on-first-run.md) builds on this one.
