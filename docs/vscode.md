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
  Code passes on your git config and credentials itself.
- **Signed in.** After `claude-box login`, `claude` in VS Code's terminal starts signed
  in. The token is read from `~/.config/claude-box`, which is mounted read-only.
- **Not committed.** The file names this machine's image and paths, so git ignores it.
  A project's own `.devcontainer/devcontainer.json` is left alone. If you move the
  project, run the command again.
- **After changing the Dockerfile**, run any `claude-box` command for the project
  (it rebuilds the image), then **Dev Containers: Rebuild Container** in VS Code.
