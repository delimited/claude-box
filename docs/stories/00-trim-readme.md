# Story 00: A short README: what it is, what it does, how to use it

[Back to the index](index.md)

> Do this one first. Every other story changes the README, so they should all add to
> the new layout rather than the old one.

## Why

A colleague who would get a lot out of claude-box read the README and found it had
"a lot of stuff in there". It's about 120 lines, and most of it is detail: which
Dockerfile wins, how the login token is found, image naming, what `clean` skips. A
new reader has to get through all of that before learning what the tool is for and
how to start it. The README should be a short introduction plus a reference, with the
detail moved somewhere you go when you need it.

## The new README, top to bottom

1. **What it is.** Two or three sentences: Claude Code in a Docker container that only
   sees one project folder. Your machine needs only Docker: no Node, no Claude Code
   install.
2. **Features.** A short bullet list, one line each. For example:
   - Works on any project folder, with nothing installed but Docker.
   - Claude sees only that folder.
   - Sign in once for every project.
   - Commits are made in your name, and files stay owned by you.
   - Add tools for one project with its own Dockerfile.
   - Open the same box in VS Code.
   - List and clean up images.
3. **Get started.** Three commands: `./install.sh ~/code`, `claude-box login`,
   `claude-box my-project`.
4. **Reference: "to do this, run that".** One table of tasks, written the way a user
   would think of them:

   | To… | Run |
   |---|---|
   | Install, with the folder that holds your projects | `./install.sh ~/code` |
   | Change the projects folder, or get the newer default Dockerfile | Run `./install.sh` again |
   | Sign in once, for every project | `claude-box login` |
   | Start Claude in a project | `claude-box my-project` |
   | …in the current folder | `claude-box` |
   | Continue the last conversation | `claude-box my-project -- --continue` |
   | Get a shell in the box | `claude-box shell my-project` |
   | Open it in VS Code | `claude-box devcontainer my-project` |
   | Add tools for one project | Put a Dockerfile at `.claude-box/Dockerfile` inside the project folder, e.g. `~/code/my-project/.claude-box/Dockerfile`, and commit it with the project (link to `docs/how-it-works.md`) |
   | Get the latest Claude Code | `claude-box update my-project` |
   | See or remove images | `claude-box list`, `claude-box clean` |
   | Uninstall | `./uninstall.sh` |

   Below it, a line saying `claude-box -h` shows every option. The table covers the
   whole life of the tool, from install to uninstall, so the rows from Get started
   appear here too.
5. **Good to know.** At most three or four lines on what someone must know before
   trusting it with a project: what Claude can and can't see, and that `.claude-user/`
   holds its history (and maybe a login), so it stays out of git. Then a link to the
   details.

## Where the detail goes

Move it, don't delete it. Create `docs/` pages, for example:

- `docs/how-it-works.md`: which Dockerfile is used, the build context, images and
  naming, rebuilds and `update`, signing in and the token, git identity, file
  ownership, what `list` and `clean` do.
- `docs/vscode.md`: the dev container section.
- `docs/uninstall.md`: the two lists and the flags.

Each page should still be short, with headings you can scan.

## Rule for the other stories

From now on, a feature adds one bullet to **Features** if it's worth a mention, and
one row to the **Reference** table. The explanation goes in `docs/`. This rule is
in the project's `CLAUDE.md`, so it applies whenever Claude implements a story.

## Acceptance criteria

- [ ] The README fits in about two screens (under roughly 80 lines).
- [ ] Someone new can say what claude-box is for from the first paragraph, and start
      it with the three commands in Get started.
- [ ] Every command and option the old README covered is in the reference table,
      `claude-box -h`, or a `docs/` page. Check this against the old README section by
      section.
- [ ] Every link works, including from the README to `docs/`.
- [ ] `claude-box -h` and the README agree on command names and options.
- [ ] Ideally, the colleague reads it again and finds it clear.

## Depends on

Nothing. Do this before the other stories.
