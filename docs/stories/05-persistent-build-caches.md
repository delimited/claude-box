# Story 05: Keep build tool caches between runs

[Back to the index](index.md)

> Not discussed on the call. Suggested because Story 03 makes it matter.

## Why

Each box is started with `--rm`, so everything under `/home/node` goes when the
session ends. For a Java project, that includes `~/.m2` and `~/.gradle`: every new
session downloads the wrapper's distribution and all of the project's dependencies
again. That's minutes per run, and it gets in the way of the "bootstrap and keep
developing" idea from [Story 03](03-generate-dockerfile-on-first-run.md).

## What changes

1. **One named volume per project**, named after the image, e.g.
   `claude-box-cache-<name>-<hash>`, mounted at `/home/node/.cache`.
2. **Point the tools at it**, with lines in the default Dockerfile. Once
   [Story 02](02-shared-base-image.md) is done, that is the base image, so every
   project gets them:
   ```
   ENV GRADLE_USER_HOME=/home/node/.cache/gradle \
       MAVEN_OPTS="-Dmaven.repo.local=/home/node/.cache/m2" \
       npm_config_cache=/home/node/.cache/npm
   ```
   pip already uses `~/.cache/pip`.
3. **Ownership.** Create `/home/node/.cache` in the image, owned by `node`. Docker
   copies that owner to a new named volume, so the cache doesn't end up owned by root.
4. **Mount it everywhere:** `run`, `shell`, and the `mounts` in `devcontainer.json`.
5. **Clean-up.** `claude-box clean <project>` removes the project's cache volume too,
   and `list` shows it. `uninstall.sh` removes `claude-box-cache-*` volumes in its
   first list.
6. **Opt-out**: `CLAUDE_BOX_CACHE=0`.

## Acceptance criteria

- [ ] A second session on a Maven or Gradle project builds without downloading
      dependencies again.
- [ ] Two sessions of the same project running at once can share the cache without
      errors. Maven and Gradle both lock their caches.
- [ ] Files in the volume are owned by your UID.
- [ ] `clean my-project` removes the volume, and the next run starts with an empty
      cache.
- [ ] `uninstall.sh --dry-run` lists the cache volumes.

## Open questions

- Should the cache be per project (as above) or shared by all projects? A shared one
  saves disk space and downloads, but lets one project's cache affect another's builds.
  The suggestion is per project, which matches one image per project.

## Depends on

Nothing. It helps most once [Story 03](03-generate-dockerfile-on-first-run.md) is done.
