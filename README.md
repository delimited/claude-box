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

It copies `claude-box` to `~/.local/bin`, puts the default `Dockerfile` in `~/.config/claude-box/`, and sets `CLAUDE_PROJECTS` in your shell's startup file. Run it again to change the folder or to get a newer default `Dockerfile`. Then open a new shell, or run the `source` command it prints.

Then sign in once, for every project:

```bash
claude-box login
```

It runs `claude setup-token` in the container and saves the token it prints in `~/.config/claude-box/oauth-token`, readable only by you. There's nothing to copy or export: `claude-box` passes the token to every project itself. If it can't find the token in the output, it asks you to paste it. Delete the file to sign out, or revoke the token at claude.ai/settings/claude-code. You can skip this step and sign in per project instead.

## Run it

```bash
claude-box my-project
```

The script builds the image, then starts Claude with your project mounted at `/workspace`.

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
| `claude-box login` | Signs in once for every project |
| `claude-box shell my-project` | Opens bash in the box; joins the project's running session if there is one |
| `claude-box shell my-project -- -c "npm test"` | Runs a command in the box |
| `claude-box devcontainer my-project` | Sets the project up to open in VS Code inside the box |
| `claude-box list` | Lists claude-box images: project, size, age and running sessions |
| `claude-box clean my-project` | Removes that project's image; it rebuilds on the next run |
| `claude-box clean` | Removes all claude-box images, after asking (`-y` skips the question) |
| `CLAUDE_BOX_VERBOSE=1 claude-box my-project` | Shows the build output, which is otherwise hidden unless the build fails |

`claude-box -h` shows the full usage.

### Which Dockerfile is used

The first one that exists:

1. The one passed with `-f`
2. `.claude-box/Dockerfile` in the project, to add tools for one project
3. `~/.config/claude-box/Dockerfile`, the default for every project

A project's own `Dockerfile` is never used, because it usually builds the project's app. If you set up a project before `.claude-box/` existed, move its claude-box `Dockerfile` to `.claude-box/Dockerfile`; the script prints a note when it spots one. To change the default for every project, edit the copy in `~/.config/claude-box/`. Running `install.sh` again keeps your edits; an unedited default is replaced with the newer one.

### Open it in VS Code

```bash
claude-box devcontainer my-project
```

This builds the project's image and writes `.devcontainer/claude-box/devcontainer.json`. Open the project in VS Code with the Dev Containers extension, run **Dev Containers: Reopen in Container** and pick **claude-box: my-project**.

- VS Code, its terminal, and Claude all use the same image, so they share the same tools. The Claude Code extension is installed in the container.
- Your files aren't copied: the project is mounted at `/workspace` as usual. VS Code forwards your git config and credentials itself.
- After `claude-box login`, `claude` in VS Code's terminal starts signed in. The token is read from `~/.config/claude-box`, which is mounted read-only.
- The file names this machine's image and paths, so git ignores it, and a project's own `.devcontainer/devcontainer.json` is left alone. Run the command again if you move the project.
- After changing the Dockerfile, run any `claude-box` command for the project (it rebuilds the image), then **Dev Containers: Rebuild Container** in VS Code.

## Good to know

- **Claude sees only the project folder on disk.** Nothing else on your machine is mounted. It does have full network access, and it can read and write the project's `.git`, including any tokens stored in its remote URLs.
- **Claude's settings and history are stored in the project**, in `.claude-user/`. That folder holds its own `.gitignore`, so git ignores it without changes to your `.gitignore`. If you didn't run `claude-box login`, it holds that project's login too, so don't copy it anywhere you wouldn't put a password.
- **Signing in:** after `claude-box login`, every project starts signed in. The token is passed to the container as `CLAUDE_CODE_OAUTH_TOKEN`; one already set in your environment takes priority. Claude may still ask a first-run question, such as a theme, once per project.
- **Commits are yours.** Your git name and email (the project's git config, else your global one) are passed in, so Claude can commit without asking who you are. `GIT_AUTHOR_*` and `GIT_COMMITTER_*` variables you set take priority.
- **Project skills come along.** Anything in the project's `.claude/` folder (skills, commands, agents, settings) works as normal. Personal skills in `~/.claude` don't.
- **Files stay owned by you.** The image is built with your UID and GID, so files Claude writes belong to you.
- **The image rebuilds on every run.** With Docker's cache this takes a second or two unless the Dockerfile has changed. The Dockerfile's own folder is the build context, so it can `COPY` files next to it, and the rest of the project is never sent to Docker.
- **`update`** pulls the newest Node base image, reinstalls the latest Claude Code and removes the project's previous image. It takes `-f` too. Claude's own auto-updater is switched off in the default image, because it can't update itself there.
- **Each project gets its own image**, named after the folder plus a hash of its path. You can run several sessions on one project at once.
- **Cleaning up:** `claude-box list` marks images whose project folder is gone, images built before claude-box labelled them with their project, and untagged leftovers from earlier rebuilds. `clean` removes images and nothing else: it skips any image a session is using, and leaves `.claude-user/` folders alone. You can clean a project whose folder you've already deleted, by name or path.
- **If a project is actually called `update`, `login`, `shell`, `devcontainer`, `list` or `clean`**, use its path instead, e.g. `claude-box ./update`.

## Uninstall

```bash
./uninstall.sh --dry-run   # see what it would remove
./uninstall.sh
```

It finds everything claude-box created and shows it in two lists, asking about each:

1. **claude-box itself:** `~/.local/bin/claude-box`, the `CLAUDE_PROJECTS` line in your shell's startup file, `~/.config/claude-box` (with the sign-in token), the `claude-box-*` Docker images, and VS Code dev containers made from `.devcontainer/claude-box` along with their images.
2. **Data inside your projects:** `.claude-user/` (Claude's history and any per-project login), `.claude-box/` (custom Dockerfiles), `.devcontainer/claude-box/`, and the `.claude-user/` line early versions added to `.gitignore`. Answer no to keep these.

It looks for projects in `CLAUDE_PROJECTS` and in any project an image names; pass a folder to search somewhere else, e.g. `./uninstall.sh ~/work`. If a claude-box session or its dev container is running, it stops without changing anything. `--yes` removes everything without asking.

Afterwards, revoke the `claude-box login` token at claude.ai/settings/claude-code if you used it, and delete this repository.
