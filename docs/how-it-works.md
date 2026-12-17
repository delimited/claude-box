# How claude-box works

[Back to the README](../README.md)

## What you need

- Linux with Docker. The installer supports Debian and derivatives such as Ubuntu and
  Pop!_OS, plus RHEL and Fedora.
- A Claude account. You sign in once with `claude-box login`, or per project the
  first time you run it.

## Installing

`./install.sh ~/code` copies `claude-box` to `~/.local/bin`, puts the default
`Dockerfile` in `~/.config/claude-box/`, and sets `CLAUDE_PROJECTS` in your shell's
startup file. Then open a new shell, or run the `source` command it prints.

Run it again to change the projects folder or to get a newer default `Dockerfile`.
If you've edited the default, your edits are kept. An unedited default is replaced
with the newer one.

## Which project is used

| Command | Project |
|---|---|
| `claude-box` | The current folder |
| `claude-box my-project` | `$CLAUDE_PROJECTS/my-project` (default `~/code`) |
| `claude-box ~/somewhere/repo` | That path |

Everything after `--` goes to Claude, for example `claude-box my-project -- --continue`,
or `claude-box -- --continue` for the current folder.

If a project is called `update`, `login`, `shell`, `devcontainer`, `list` or `clean`,
use its path instead, e.g. `claude-box ./update`.

## Which Dockerfile is used

Every project builds on one **base image**, `claude-box-base`, which claude-box builds
from `~/.config/claude-box/Dockerfile` at the start of each run. It holds Node, Claude
Code, generic tools such as git and ripgrep, and the user and entrypoint setup. Edit
that file to add a tool for every project: each one picks it up on its next run.

To add tools for one project, give it its own Dockerfile that starts
`FROM claude-box-base` and adds only what that project needs:

```dockerfile
FROM claude-box-base
USER root
RUN apt-get update && apt-get install -y --no-install-recommends maven \
 && rm -rf /var/lib/apt/lists/*
USER node
```

The base already sets the user, `WORKDIR`, `ENTRYPOINT` and Claude's environment, so
don't repeat them. Do switch back to `USER node` after installing as root.

claude-box looks for the project's Dockerfile here, and uses the first it finds:

1. The one passed with `-f`, e.g. `claude-box -f ~/docker/Dockerfile my-project`.
2. `.claude-box/Dockerfile` inside the project folder, e.g.
   `~/code/my-project/.claude-box/Dockerfile`. Commit it with the project.

With neither, the project uses the base as it is, unless it's a Java project: then
Claude writes `.claude-box/Dockerfile` for it the first time it runs (see
[A Dockerfile written for you](#a-dockerfile-written-for-you)).

- **No registry.** The base only exists in Docker's local image store; nothing is
  pushed or pulled. So a project Dockerfile won't build on a machine without
  claude-box, or with Docker's builder switched to a `docker-container` buildx
  builder, which can't see local images. The default builder can.
- **Older project Dockerfiles** that copy the whole default (starting `FROM node:…`)
  still work unchanged, but don't get later changes to the base. Change them to
  `FROM claude-box-base` and keep only the lines that project needs.
- **A project's own `Dockerfile`** (at the top of the project) is never used, because
  it usually builds the project's app. If you set up a project before `.claude-box/`
  existed, move its claude-box `Dockerfile` to `.claude-box/Dockerfile`. The script
  prints a note when it spots one.
- **Build context.** Each Dockerfile's own folder is its build context, so it can
  `COPY` files next to it. The rest of the project is never sent to Docker.

## A Dockerfile written for you

The first time you run a project that has Java build files (`pom.xml`, `mvnw`,
`build.gradle`, `build.gradle.kts` or `gradlew`) but no `.claude-box/Dockerfile`,
claude-box asks Claude to write one. This takes a minute or two, once. Claude reads
the build files to pick the JDK version, uses the project's `mvnw` or `gradlew` if
it has one, and installs Maven or Gradle only if it doesn't. The file starts
`FROM claude-box-base` and only adds the toolchain.

- **It's then the project's file.** claude-box adds a comment at the top saying where
  it came from, and uses it as it is from then on. Review it, edit it and commit it.
  To have it written again, delete it and run claude-box.
- **What Claude can do while writing it.** It runs in the base image, with the project
  mounted read-only and only the tools to read and search files. `.claude-user/` is
  hidden from it. It replies with the file's text, and claude-box writes it. It
  isn't saved in the project's Claude history.
- **If it doesn't build**, Claude sees the build log and gets one try to fix it. If
  that fails too, the file is kept as `.claude-box/Dockerfile.failed`, the project
  uses the base for now, and the next run tries again. Set `CLAUDE_BOX_VERBOSE=1` to
  see each attempt.
- **When it happens:** `claude-box`, `shell` and `devcontainer`, without `-f`. It
  needs a sign-in, from `claude-box login` or `CLAUDE_CODE_OAUTH_TOKEN`; without one,
  claude-box says so and uses the base. Turn it off with `--no-generate`, or with
  `CLAUDE_BOX_GENERATE=0` for every run.
- **Not covered:** private Maven or Gradle repositories (`settings.xml`, tokens).
  Claude only notes in the file that the project uses one; add what's needed
  yourself, without putting secrets in the file.

Other languages (Go, Rust, Python and so on) aren't recognised yet. Node needs
nothing, since it's already in the base.

## Images and rebuilds

- **Each project gets its own image**, named after the folder plus a hash of its
  path, built on `claude-box-base`. You can run several sessions on one project at
  once.
- **Images rebuild on every run**, the base first, then the project's. With Docker's
  cache this takes a second or two unless a Dockerfile has changed. The build output
  is hidden unless a build fails. To see it, set `CLAUDE_BOX_VERBOSE=1`.
- **`claude-box update my-project`** rebuilds the base with the newest Node image and
  the latest Claude Code, then rebuilds the project's image on it, and removes the
  previous ones. It takes `-f` too. Claude's own auto-updater is turned off in the
  base image, because it can't update itself there. Other projects pick up the new
  base on their next run.
- **`claude-box list`** shows each image's project, size, age and running sessions,
  with the base on its own line. It marks images whose project folder is gone, images
  built before claude-box labelled them with their project, and untagged leftovers
  from earlier rebuilds.
- **`claude-box clean my-project`** removes that project's image, and leaves the base
  alone. It's rebuilt on the next run. `claude-box clean` removes every claude-box
  image, the base included, after asking (`-y` skips the question). `clean` removes only images. It skips any image a session is
  using, and leaves `.claude-user/` folders alone. You can clean a project whose folder
  you've already deleted, by name or path.

## Signing in

`claude-box login` runs `claude setup-token` in the container and saves the token it
prints in `~/.config/claude-box/oauth-token`, which only you can read. claude-box
passes it to every project as `CLAUDE_CODE_OAUTH_TOKEN`, so there's nothing to copy or
export. A token already set in your environment takes priority. If claude-box can't
find the token in the output, it asks you to paste it.

To sign out, delete the file, or revoke the token at claude.ai/settings/claude-code.

Claude may still ask a first-run question, such as which theme, once per project.

## Shells

`claude-box shell my-project` opens bash in the box. If a session is already running
for that project, the shell joins it. `claude-box shell my-project -- -c "npm test"`
runs one command.

## What Claude can see

- **Only the project folder on disk.** Nothing else on your machine is mounted.
  Claude has full network access, though, and it can read and write the project's
  `.git`, including any tokens stored in its remote URLs. With `--ssh-agent` it can
  also use your SSH keys (see [Git over SSH](#git-over-ssh)).
- **Claude's settings and history are stored in the project**, in `.claude-user/`.
  That folder has its own `.gitignore`, so git ignores it without changes to your
  `.gitignore`. If you didn't run `claude-box login`, it also holds that project's
  login, so don't copy it anywhere you wouldn't put a password.
- **Project skills come along.** Anything in the project's `.claude/` folder (skills,
  commands, agents, settings) works as normal. Personal skills in `~/.claude` don't.

## Git and file ownership

- **Commits are yours.** Your git name and email are passed in: the project's git
  config, otherwise your global one. So Claude can commit without asking who you are.
  `GIT_AUTHOR_*` and `GIT_COMMITTER_*` variables you set take priority.
- **Files stay owned by you.** The image is built with your UID and GID, so files
  Claude writes belong to you.

## Git over SSH

By default the box can commit but can't push or pull over SSH: your keys stay on the
host and nothing SSH-related is passed in. To turn it on for one session:

```bash
claude-box --ssh-agent my-project
claude-box shell --ssh-agent my-project
```

Or set `CLAUDE_BOX_SSH_AGENT=1` to turn it on for every run (`0` turns it off).

- **Only the agent's socket goes in.** claude-box mounts the socket of the SSH agent
  already running on your host (`$SSH_AUTH_SOCK`) at `/run/ssh-agent.sock`. Your
  private keys never enter the box, and its `~/.ssh` stays empty.
- **No host-key questions.** Your `~/.ssh/known_hosts` is mounted read-only as the
  box's system-wide list, so hosts you already trust, such as `github.com`, are
  trusted in the box too. A host that isn't in it is asked about, so connect to it
  once on the host first.
- **What Claude can do with it.** Anything in the box, Claude included, can ask your
  agent to sign with your keys. It can't copy the keys out, but while the session
  runs it can push to any repository your keys can write to, not just this project.
  If your password manager (KeePassXC, for example) adds keys to the agent only while
  it's unlocked, locking it cuts the box off straight away. To be asked every time a
  key is used, turn on confirmation for it (in KeePassXC: **Require user confirmation
  when this key is used**).
- **The image needs `ssh`.** The base image has it. If a project's own Dockerfile
  doesn't, claude-box says so; add `openssh-client`.
- **A shell that joins a running session** gets whatever that session was started
  with. claude-box tells you if it has no agent.
- **If the agent restarts**, its socket can move, and a running box keeps the old one.
  Start the session again.

claude-box stops with an error if you ask for the agent and none is running.
