# Story 03: Generate a project's Dockerfile on first run

[Back to the index](index.md)

## Why

Today a project gets either the base image (Node and Claude Code only) or a
`.claude-box/Dockerfile` you write yourself. For a Java project, that means Claude
can't build or test anything until you've written that file by hand. Instead,
claude-box should notice the project's build tooling the first time it runs and have
Claude write `.claude-box/Dockerfile` for it. After that it's the project's own file:
you commit it, review it and edit it like any other.

## When it runs

All of these must be true:

- No `-f` was passed.
- `<project>/.claude-box/Dockerfile` doesn't exist.
- The project has at least one recognised build file. Checking for these in the shell
  is cheap, and it stops a Claude call on every run of a plain project. Start with:
  - Java: `pom.xml`, `mvnw`, `build.gradle`, `build.gradle.kts`, `gradlew`
  - Others to add later: `go.mod`, `Cargo.toml`, `pyproject.toml`,
    `requirements.txt`, `Gemfile`, `composer.json`, `*.csproj`
  - `package.json` alone doesn't count, because Node is already in the image.
- Generation isn't turned off (`--no-generate`, or `CLAUDE_BOX_GENERATE=0`).
- A sign-in is available: the `claude-box login` token, or one in the environment.
  Without one, print a line that says why it was skipped and use the default.

Otherwise, behave exactly as today.

## How it works

1. Build the base image ([Story 02](02-shared-base-image.md)). Generation runs
   inside it, so the host still only needs Docker.
2. Run Claude headless (`claude -p`) in the base image with the project mounted,
   limited to reading files and writing `.claude-box/Dockerfile`. Check the exact
   flags against the current CLI, for example `--allowedTools` with Read, Glob, Grep
   and Write. The prompt gives it these rules:
   - Start with `FROM claude-box-base`, switch to `USER root` to install, and end
     with `USER node`. Don't repeat anything the base already has (Node, Claude Code,
     git, ripgrep, the entrypoint, the UID setup).
   - Use the versions the project asks for: `maven.compiler.release`/`<java.version>`,
     the Gradle toolchain, `.java-version`, `.sdkmanrc`, `.tool-versions`.
   - Prefer the project's wrappers (`mvnw`, `gradlew`) to installing Maven or Gradle.
     Install a build tool only when there's no wrapper.
   - For JDKs that Debian doesn't package, copy from the official image, e.g.
     `COPY --from=eclipse-temurin:21-jdk /opt/java/openjdk /opt/java/openjdk`, and set
     `JAVA_HOME` and `PATH`.
   - Don't `COPY` project files, and don't add secrets or repository credentials.
   - Start the file with a comment saying it was generated, from which build files,
     that it needs claude-box's base image, and how to regenerate it
     ([Story 04](04-regenerate-dockerfile.md)).
3. Build the generated file. If the build fails, give Claude the build log and let it
   fix the file once.
4. If it still fails, rename it to `.claude-box/Dockerfile.failed`, say so, and run
   with the default. The next run tries again.
5. If it succeeds, print the path and suggest committing it. If the project isn't a git
   repository, also warn that regenerating will need one.

## Acceptance criteria

Built, with these changes from the plan above:

- **Claude doesn't write the file itself.** It runs with only Read, Glob and Grep
  (`--tools` and `--allowedTools`, `--permission-mode dontAsk`), the project mounted
  read-only and `.claude-user/` hidden behind an empty tmpfs, and replies with the
  file's text. claude-box writes it. That way nothing depends on the syntax of
  path-scoped write rules, and Claude can't change anything in the project.
- **claude-box writes the header comment**, not Claude, so it's always there and
  always the same. It says to delete the file and run again to regenerate, until
  [Story 04](04-regenerate-dockerfile.md) adds the flag.
- **The candidate is checked before it's built:** its last `FROM` must be
  `claude-box-base`, and its last `USER` must be `node`. A failed check counts as a
  failed attempt, and Claude sees why.
- **Claude's settings and history** go in a throwaway folder in the container
  (`CLAUDE_CONFIG_DIR=/tmp/...`, plus `--no-session-persistence`), so
  `claude-box my-project -- --continue` never picks up the generation conversation.
- **Open questions:** `run`, `shell` and `devcontainer` generate; `login` and `update`
  don't. Private repositories are left to a comment in the file.

Tested with a stub `claude` for the generate, fix, give-up, no-sign-in,
`--no-generate`, plain-project and `-f` paths, and with the real CLI to check its
flags. The criteria below need a real sign-in and real projects.

- [ ] A Maven project with `mvnw` and Java 17 gets a `.claude-box/Dockerfile`, and in
      the box `./mvnw -q test` runs.
- [ ] A Gradle project with a Java 21 toolchain gets JDK 21, and `./gradlew build` runs.
- [ ] A Maven project without a wrapper gets Maven installed.
- [ ] The second run uses the committed file and doesn't call Claude again.
- [ ] A project with no recognised build files runs exactly as today: no Claude call,
      no file written.
- [ ] Without a sign-in, or with `--no-generate`, the default is used and the reason
      printed.
- [ ] The generated file starts `FROM claude-box-base` and only adds the toolchain.
      The image still runs as your UID, starts Claude, and has git.
- [ ] `devcontainer`, `shell` and `update` all use the generated file, because it's
      just `.claude-box/Dockerfile`.

## Open questions

- **Which modes generate?** The suggestion is `run`, `shell` and `devcontainer`, but
  not `login`.
- **Private Maven or Gradle repositories** (`settings.xml`, tokens) are out of scope.
  The file should only note that the project uses them.

## Depends on

[Story 02](02-shared-base-image.md), for the base image the generated file starts
from. [Story 04](04-regenerate-dockerfile.md) builds on this one.
