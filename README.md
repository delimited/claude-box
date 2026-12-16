# claude-box

Run Claude Code in a Docker container that can only see one project folder.
You only need Docker on your machine. Node and Claude Code are installed in the container.

## What you need

- Docker
- A Claude account (you sign in the first time you run it)

## Setup

1. Run the install script from this repo, passing the folder that holds your projects. It copies `claude-box` to `~/.local/bin` and sets `CLAUDE_PROJECTS` to that folder in your shell's startup file. It supports Debian (and derivatives such as Ubuntu and Pop!_OS), RHEL and Fedora.

   ```bash
   ./install.sh ~/code
   ```

   The folder is required. Running the script again with a different folder replaces the old `CLAUDE_PROJECTS` value. If you run it without a folder, it exits with an error and changes nothing.

   Open a new shell afterwards, or run the `source` command the script prints.

2. Copy the example `Dockerfile` into your project folder:

   ```bash
   cp Dockerfile ~/code/my-project/
   ```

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
| `claude-box my-project` | Uses `$CLAUDE_PROJECTS/my-project` |
| `claude-box ~/somewhere/repo` | Uses that path |
| `claude-box -f ~/docker/Dockerfile my-project` | Uses a Dockerfile from somewhere else |
| `claude-box my-project -- --continue` | Passes everything after `--` to Claude |
| `claude-box update my-project` | Rebuilds the image with the latest Node and Claude Code |

## Good to know

- **Claude can only see the project folder.** Nothing else on your machine is mounted.
- **Your login is stored in the project**, in `.claude-user/`. The script adds that folder to `.gitignore` for you. Never commit it, because it holds your credentials.
- **You sign in once per project**, because each project keeps its own login.
- **Project skills come along for free.** Anything in the project's `.claude/` folder (skills, commands, agents, settings) works as normal. Personal skills in `~/.claude` don't come across.
- **Files stay owned by you.** The container runs as UID 1000, which is usually your user on Linux. If your UID is different, run `id -u` to check it.
- **The image rebuilds on every run.** Docker's cache makes this take a second or two, unless the Dockerfile has changed.
- **To update Claude Code and Node**, run `claude-box update my-project`. It pulls the newest Node base image, reinstalls the latest Claude Code, and exits without starting Claude. It takes the same `-f` option.
- **If a project is actually called `update`**, use its path instead, e.g. `claude-box ./update`.
