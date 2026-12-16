# claude-box

Run Claude Code in a Docker container whose filesystem is one project folder.
Node and Claude Code live in the container; your machine only needs Docker.

## What you need

- Linux with Docker (the installer supports Debian and derivatives such as Ubuntu and Pop!_OS, RHEL and Fedora)
- A Claude account (you sign in the first time you run it)

## Setup

Run the install script, passing the folder that holds your projects:

```bash
./install.sh ~/code
```

It copies `claude-box` to `~/.local/bin`, puts the default `Dockerfile` in `~/.config/claude-box/`, and sets `CLAUDE_PROJECTS` in your shell's startup file. Run it again to change the folder. Then open a new shell, or run the `source` command it prints.

## Run it

```bash
claude-box my-project
```

The script builds the image, then starts Claude with your project mounted at `/workspace`.
The first time you run it, sign in when Claude asks.

### Other ways to run it

| Command | What it does |
|---|---|
| `claude-box` | Uses the current folder |
| `claude-box my-project` | Uses `$CLAUDE_PROJECTS/my-project` (default `~/code`) |
| `claude-box ~/somewhere/repo` | Uses that path |
| `claude-box -f ~/docker/Dockerfile my-project` | Uses that Dockerfile for this run |
| `claude-box my-project -- --continue` | Passes everything after `--` to Claude |
| `claude-box -- --continue` | The same, for the current folder |
| `claude-box update my-project` | Rebuilds the image with the latest Node and Claude Code, then exits |

`claude-box -h` shows the full usage.

### Which Dockerfile is used

The first one that exists:

1. The one passed with `-f`
2. `.claude-box/Dockerfile` in the project, to add tools for one project
3. `~/.config/claude-box/Dockerfile`, the default for every project

A project's own `Dockerfile` is never used, because it usually builds the project's app. If you set up a project before `.claude-box/` existed, move its claude-box `Dockerfile` to `.claude-box/Dockerfile`; the script prints a note when it spots one. To change the default for every project, edit the copy in `~/.config/claude-box/`. Running `install.sh` again keeps your edits.

## Good to know

- **Claude sees only the project folder on disk.** Nothing else on your machine is mounted. It does have full network access, and it can read and write the project's `.git`, including any tokens stored in its remote URLs.
- **Your login is stored in the project**, in `.claude-user/`. That folder holds its own `.gitignore`, so git ignores it without changes to your `.gitignore`. Don't copy it anywhere you wouldn't put a password.
- **You sign in once per project**, because each project keeps its own login.
- **Project skills come along.** Anything in the project's `.claude/` folder (skills, commands, agents, settings) works as normal. Personal skills in `~/.claude` don't.
- **Files stay owned by you.** The image is built with your UID and GID, so files Claude writes belong to you.
- **The image rebuilds on every run.** With Docker's cache this takes a second or two unless the Dockerfile has changed. The Dockerfile's own folder is the build context, so it can `COPY` files next to it, and the rest of the project is never sent to Docker.
- **`update`** pulls the newest Node base image, reinstalls the latest Claude Code and removes the project's previous image. It takes `-f` too.
- **Each project gets its own image**, named after the folder plus a hash of its path. You can run several sessions on one project at once.
- **If a project is actually called `update`**, use its path instead, e.g. `claude-box ./update`.
