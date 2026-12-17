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

claude-box uses the first of these that exists:

1. The one passed with `-f`, e.g. `claude-box -f ~/docker/Dockerfile my-project`.
2. `.claude-box/Dockerfile` inside the project folder, e.g.
   `~/code/my-project/.claude-box/Dockerfile`. Use this to add tools for one project,
   and commit it with the project.
3. `~/.config/claude-box/Dockerfile`, the default for every project. Edit it to change
   every project.

A project's own `Dockerfile` (at the top of the project) is never used, because it
usually builds the project's app. If you set up a project before `.claude-box/`
existed, move its claude-box `Dockerfile` to `.claude-box/Dockerfile`. The script
prints a note when it spots one.

The Dockerfile's own folder is the build context, so it can `COPY` files next to it.
The rest of the project is never sent to Docker.

## Images and rebuilds

- **Each project gets its own image**, named after the folder plus a hash of its
  path. You can run several sessions on one project at once.
- **The image rebuilds on every run.** With Docker's cache this takes a second or two
  unless the Dockerfile has changed. The build output is hidden unless the build
  fails. To see it, set `CLAUDE_BOX_VERBOSE=1`.
- **`claude-box update my-project`** pulls the newest Node base image, reinstalls the
  latest Claude Code and removes the project's previous image. It takes `-f` too.
  Claude's own auto-updater is turned off in the default image, because it can't
  update itself there.
- **`claude-box list`** shows each image's project, size, age and running sessions. It
  marks images whose project folder is gone, images built before claude-box labelled
  them with their project, and untagged leftovers from earlier rebuilds.
- **`claude-box clean my-project`** removes that project's image. It's rebuilt on the
  next run. `claude-box clean` removes every claude-box image, after asking (`-y`
  skips the question). `clean` removes only images. It skips any image a session is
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
- **The image needs `ssh`.** The default image has it. If a project's own Dockerfile
  doesn't, claude-box says so; add `openssh-client`.
- **A shell that joins a running session** gets whatever that session was started
  with. claude-box tells you if it has no agent.
- **If the agent restarts**, its socket can move, and a running box keeps the old one.
  Start the session again.

claude-box stops with an error if you ask for the agent and none is running.
