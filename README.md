# Claude Box

Run Claude Code in a Docker container that can only see one project folder. Your
machine needs nothing but Docker: Node and Claude Code live in the container.

## Features

- Works on any project folder, with nothing installed but Docker
- Claude sees only that folder, not the rest of your machine
- Sign in once for every project
- Commits are made in your name, and files stay owned by you
- Push and pull over SSH with your host's agent, if you ask for it; keys stay on the host
- Add tools for every project in one base image, or for one project on top of it
- Java projects (Maven, Gradle) get a Dockerfile for their toolchain, written by Claude on the first run
- Open the same box in VS Code
- List and clean up the images it builds

## Get started

```bash
./install.sh ~/code       # the folder that holds your projects
claude-box login          # sign in once, for every project
claude-box my-project     # start Claude in ~/code/my-project
```

You need Linux with Docker and a Claude account. Open a new shell after installing.

## Reference

| To… | Run |
|---|---|
| Install, passing your parent dir | `./install.sh ~/code` |
| Change the parent dir, or get the newer default Dockerfile | Run `./install.sh` again |
| Sign in to Claude once, for every project | `claude-box login` |
| Start Claude in a project | `claude-box my-project` |
| …in the current folder | `claude-box` |
| …in a folder anywhere else | `claude-box ~/somewhere/repo` |
| Continue the last conversation | `claude-box my-project -- --continue` |
| Get a shell in the box | `claude-box shell my-project` |
| Push and pull over SSH | `claude-box --ssh-agent my-project` ([more](docs/how-it-works.md#git-over-ssh)) |
| Open it in VS Code | `claude-box devcontainer my-project` ([more](docs/vscode.md)) |
| Add tools for every project | Edit `~/.config/claude-box/Dockerfile` |
| Add tools for one project | Put a Dockerfile starting `FROM claude-box-base` at `.claude-box/Dockerfile` inside the project folder and commit it ([more](docs/how-it-works.md#which-dockerfile-is-used)) |
| Get the latest Claude Code | `claude-box update my-project` |
| See or remove images | `claude-box list`, `claude-box clean` |
| Uninstall | `./uninstall.sh` ([more](docs/uninstall.md)) |

`claude-box -h` shows every option.

## Good to know

- Claude can't see anything on disk outside the project folder, but it has full
  network access and can read and write the project's `.git`.
- Claude's history (and a login, if you skip `claude-box login`) is kept in the
  project's `.claude-user/` folder. git ignores it; don't copy it anywhere you
  wouldn't put a password.

More detail: [how claude-box works](docs/how-it-works.md).
