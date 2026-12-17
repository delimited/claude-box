# Story 01: Push and pull over SSH from inside the box (opt-in)

[Back to the index](index.md)

## Why

Claude (and you, in `claude-box shell`) can commit inside the box today, but can't
talk to GitHub over SSH. The image has no SSH client, and your keys are on the host.
On this Debian 13 machine they're in KeePassXC, which adds them to the host's SSH
agent when the database is unlocked and removes them when it locks. When you ask for
it, the box should be able to use that agent, so `git pull`, `git push` and
`git clone` over SSH work while the keys stay on the host.

## What changes

1. **SSH client in the default image.** Add `openssh-client` to the `apt-get install`
   line in `Dockerfile`. Git is already installed there.
2. **Opt-in flag.** Add `--ssh-agent` on `run`, `shell` and `devcontainer` (for
   example `claude-box --ssh-agent my-project`), or set `CLAUDE_BOX_SSH_AGENT=1` to
   turn it on for every run. Without either, nothing SSH-related is passed in, which
   is how it works today.
3. **Share the host's agent socket.** With the flag, `claude-box` checks that
   `SSH_AUTH_SOCK` is set and is a socket, then adds:
   ```
   -v "$SSH_AUTH_SOCK":/run/ssh-agent.sock -e SSH_AUTH_SOCK=/run/ssh-agent.sock
   ```
   This bind-mounts the socket of the agent already running on the host, so nobody
   has to SSH into the container. The container user already has your UID (it's set
   at build time), so the socket's permissions let it connect. If the flag is given
   but there's no agent, stop with an error saying so, rather than running without
   it.
4. **Known hosts.** Without these, the first connection to GitHub asks a yes/no
   question, and Claude can't answer it. With the flag, mount the host's
   `~/.ssh/known_hosts` read-only at `/etc/ssh/ssh_known_hosts` when it exists. This
   keeps the box's `~/.ssh` empty and covers every host you already trust.
5. **Dev container works the same way.** The dev container is still a claude-box
   container, so it follows the same rule: no agent without the flag, and the agent
   with it. VS Code Dev Containers shares the host's SSH agent on its own, and it
   passes on git credentials too, so claude-box has to turn those off itself:
   - **Without `--ssh-agent`:** stop VS Code from sharing the agent and the git
     credentials. To try first: `"remoteEnv": { "SSH_AUTH_SOCK": "" }` in the
     generated `devcontainer.json`, plus whatever settings Dev Containers offers to
     turn off agent sharing and its git credential helper. Check whether those
     settings work from `devcontainer.json` or only in VS Code's own user settings.
     Whatever approach is used, test it from inside the container. Unsetting the
     variable may still leave VS Code's socket in `/tmp`, where a process could find
     and use it.
   - **With `--ssh-agent`:** write the same socket and `known_hosts` mounts into
     `devcontainer.json`, and set `SSH_AUTH_SOCK` to the mounted socket, so the dev
     container uses the same agent as `claude-box` itself.
   - Record the choice in `devcontainer.json` (it's rewritten each time the command
     runs), so you switch by running `claude-box devcontainer` again, with or without
     the flag, and then **Rebuild Container**.
   - If VS Code can't be fully stopped from sharing the agent, this story isn't done.
     Stop and decide what to do then, rather than just documenting the gap.
   - Update the README line saying VS Code passes on your git config and credentials
     itself.
6. **Joining a session.** `claude-box shell` joining a running session
   (`docker exec`) gets whatever that session was started with.
7. **README.** Explain the flag and what it gives Claude access to (see Security).

## Security

This is opt-in because it changes the README's promise that Claude sees only the
project folder. With the flag on, anything in the container, Claude included, can ask
your agent to sign with your keys. It can't copy the keys out. But while the session
runs, it could push to any repository your keys can write to, not just the mounted
project.

With your KeePassXC setup, the keys are in the agent only while the database is
unlocked. Locking it, by hand or on its timeout, removes them, and the box loses
access straight away. That's the outer limit. If you want a prompt on every use
instead, turn on **Require user confirmation when this key is used** for each key in
KeePassXC.

## Acceptance criteria

- [ ] Without the flag, the container has no `SSH_AUTH_SOCK` and no socket mount,
      exactly as today.
- [ ] With KeePassXC unlocked,
      `claude-box shell --ssh-agent my-project -- -c "ssh -T git@github.com"` prints
      GitHub's greeting with your username, and asks no host-key question.
- [ ] With the flag, in a project cloned over SSH, Claude can make a commit and
      `git push` it from the box. The commit shows your name and email (already passed
      in today).
- [ ] After locking KeePassXC during a session, `ssh -T git@github.com` in the box
      fails because no key is available.
- [ ] `ls -la ~/.ssh` in the box shows no private keys.
- [ ] `--ssh-agent` with no agent running gives a clear error.
- [ ] `CLAUDE_BOX_SSH_AGENT=1` works the same as the flag.
- [ ] A dev container written without the flag can't use SSH keys: in VS Code's
      terminal, `ssh-add -l` finds no agent, `ssh -T git@github.com` fails, and no
      agent socket from VS Code can be found under `/tmp` or `/run`.
- [ ] A dev container written without the flag doesn't get git credentials from VS
      Code either.
- [ ] A dev container written with `--ssh-agent` can reach GitHub, like
      `claude-box --ssh-agent`.

## Notes and edge cases

- If the host agent restarts, the socket path can change. A running box keeps the old
  one, so you need to restart it. Document this; don't try to fix it.
- Once [Story 02](02-shared-base-image.md) is done, project Dockerfiles that start
  `FROM claude-box-base` get `openssh-client` from the base. Older project files that
  copy the whole default, and edited defaults, need it added by hand. If the flag is
  on and `ssh` is missing from the image, say so instead of failing later with a
  confusing error.
- Out of scope: HTTPS remotes and credential helpers, macOS or Docker Desktop socket
  paths, and Windows.

## Depends on

Nothing. This can be done on its own.
