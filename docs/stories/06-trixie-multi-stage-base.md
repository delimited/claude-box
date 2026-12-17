# Story 06: Debian 13 (Trixie) slim base, built in stages

[Back to the index](index.md)

## Why

The default image starts `FROM node:22-slim`, which is Debian 12 (Bookworm). Your
host runs Debian 13 (Trixie). Matching them means the same package versions and the
same behaviour inside the box and outside it. The Dockerfile is also one stage, so
anything left over from installing (npm's cache, build files) stays in the image, and
the order of its steps decides what Docker's cache can reuse.

## What changes

1. **Trixie slim.** Base everything on Debian 13 slim: `node:22-trixie-slim` if the
   official Node images offer it (check this), otherwise `debian:trixie-slim` with
   Node copied in (see step 2). Debian unstable (sid) was discussed, but start with
   Trixie. Moving later is a one-line change.
2. **Multi-stage build.**
   - **Builder stage**: install Claude Code with npm (and anything else that leaves
     clutter behind) into a known folder, such as `/opt/claude`.
   - **Final stage**: `debian:trixie-slim`, with the generic tools installed by apt in
     one layer and the apt lists removed. Then `COPY --from=builder` Node and Claude
     Code. Nothing from the builder's caches comes along.
   - Order the final stage's layers from least to most often changed: apt tools, then
     the user setup, then Claude Code. Claude Code changes most often (`update`
     reinstalls it), so it goes last, and a new version doesn't rebuild the layers
     before it.
3. **The `node` user.** `debian:trixie-slim` has no `node` user, unlike the Node
   images. Create it with `useradd`/`groupadd` from the `UID`/`GID` args, with home
   `/home/node`. Keep the name: the dev container's `remoteUser` and the paths in the
   README depend on it.
4. **Generic tools only.** The base has the tools every project needs: `git`,
   `openssh-client` ([Story 01](01-ssh-agent-forwarding.md)), `ripgrep`, `jq`, `curl`,
   `ca-certificates`, and possibly `less` and `procps` (so `ps` works). No language
   toolchains (Java, Python, .NET and so on). Those go in each project's own
   Dockerfile ([Story 02](02-shared-base-image.md), [Story 03](03-generate-dockerfile-on-first-run.md)).
5. **Everything else stays as it is:** `DISABLE_AUTOUPDATER`, `CLAUDE_CONFIG_DIR`, the
   bashrc token lines, `WORKDIR /workspace`, `ENTRYPOINT ["claude"]`.
6. **`install.sh`** replaces an unedited default with the new one, as it does now. An
   edited default keeps your edits, so print a note that the new default is on Trixie
   and built in stages.

## Not distroless

We discussed a distroless final image and decided against it. Claude Code works by
running a shell and command-line tools (git, grep, the project's build), and project
Dockerfiles need `apt-get` to add their toolchain. A distroless image has neither, so
the final stage stays a full slim Debian.

## Acceptance criteria

- [ ] In the box, `cat /etc/debian_version` shows 13.x.
- [ ] `claude`, `git`, `ssh`, `rg`, `jq` and `curl` all work, running as `node` with
      your UID.
- [ ] The image is no bigger than today's (compare with `claude-box list`), and has no
      npm cache or apt lists left in it.
- [ ] Changing only the apt tool list doesn't reinstall Claude Code, and `update`
      doesn't reinstall the apt tools unless their versions changed (check this in the
      build output).
- [ ] `login`, `shell`, `devcontainer`, `update`, `list` and `clean` all work as
      before.
- [ ] A project Dockerfile can still `apt-get install` on top of the base (as root,
      switching back to `USER node`).

## Open questions

- **Is Node needed in the base at all?** Claude Code also has a native installer (a
  single binary, no Node). If that's the supported route now, the base could skip
  Node, and Node projects would add it in their own Dockerfile like any other
  toolchain. Check this before building. If Node stays, say in the README that it's
  there for Claude Code, and that Node projects should still pin their own version.

## Depends on

Nothing. It changes the default Dockerfile, which becomes the base image once
[Story 02](02-shared-base-image.md) is done, so the two fit together well.
