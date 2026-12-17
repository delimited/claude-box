# Using claude-box from VS Code

[Back to the README](../README.md)

```bash
claude-box devcontainer my-project
```

This builds the project's image and writes `.devcontainer/claude-box/devcontainer.json`.
Open the project in VS Code with the Dev Containers extension. Run
**Dev Containers: Reopen in Container** and pick **claude-box: my-project**.

- **One toolchain.** VS Code, its terminal and Claude all use the same image, so they
  have the same tools. The Claude Code extension is installed in the container.
- **Your files aren't copied.** The project is mounted at `/workspace` as usual. VS
  Code copies in your git config itself.
- **SSH.** `claude-box devcontainer --ssh-agent my-project` gives the dev container
  the same SSH agent and `known_hosts` as `claude-box --ssh-agent` (see
  [Git over SSH](how-it-works.md#git-over-ssh)). To switch, run the command again
  with or without the flag, then **Dev Containers: Rebuild Container**.
- **VS Code shares its own SSH agent and git credentials**, with or without the flag,
  whenever VS Code itself has them. So in a dev container, Claude can push wherever
  your keys or saved git credentials reach, as if you'd used `--ssh-agent`.
  claude-box can't turn this off. If that matters, use `claude-box` in a terminal
  instead, or start VS Code without `SSH_AUTH_SOCK` set. To stop VS Code passing on
  git credentials to every dev container, set
  `"dev.containers.gitCredentialHelperConfigLocation": "none"` in your VS Code user
  settings.
- **Signed in.** After `claude-box login`, `claude` in VS Code's terminal starts signed
  in. The token is read from `~/.config/claude-box`, which is mounted read-only.
- **Not committed.** The file names this machine's image and paths, so git ignores it.
  A project's own `.devcontainer/devcontainer.json` is left alone. If you move the
  project, run the command again.
- **After changing the Dockerfile**, run any `claude-box` command for the project
  (it rebuilds the image), then **Dev Containers: Rebuild Container** in VS Code.
