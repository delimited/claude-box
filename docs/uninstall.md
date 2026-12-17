# Uninstalling claude-box

[Back to the README](../README.md)

```bash
./uninstall.sh --dry-run   # see what it would remove
./uninstall.sh
```

It finds everything claude-box created and shows it in two lists, asking about each:

1. **claude-box itself:** `~/.local/bin/claude-box`, the `CLAUDE_PROJECTS` line in
   your shell's startup file, `~/.config/claude-box` (with the sign-in token), the
   `claude-box-*` Docker images, and VS Code dev containers made from
   `.devcontainer/claude-box`, along with their images.
2. **Data inside your projects:** `.claude-user/` (Claude's history and any
   per-project login), `.claude-box/` (custom Dockerfiles), `.devcontainer/claude-box/`,
   and the `.claude-user/` line early versions added to `.gitignore`. Answer no to
   keep these.

It looks for projects in `CLAUDE_PROJECTS` and in any project an image names. To
search somewhere else, pass a folder, e.g. `./uninstall.sh ~/work`. If a claude-box
session or its dev container is running, it stops without changing anything.
`--yes` removes everything without asking.

Afterwards, if you used `claude-box login`, revoke its token at
claude.ai/settings/claude-code, then delete this repository.
