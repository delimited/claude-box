# The base image for every project. claude-box builds this file as
# 'claude-box-base' at the start of each run, in Docker's local image store
# (nothing is pushed or pulled). Add tools every project should have here.
# For one project's tools, put a Dockerfile at .claude-box/Dockerfile in that
# project, starting 'FROM claude-box-base'.
FROM node:26-slim

# Tools Claude Code leans on day to day. openssh-client is for git over SSH
# with 'claude-box --ssh-agent' (your keys stay in the host's agent)
RUN apt-get update \
 && apt-get install -y --no-install-recommends git openssh-client ripgrep curl ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# Claude Code itself (Node only ever lives in here)
RUN npm install -g @anthropic-ai/claude-code

# Claude can't update itself here (it is installed as root, runs as 'node'),
# so don't let it try; 'claude-box update' rebuilds with the latest version
ENV DISABLE_AUTOUPDATER=1

# In the VS Code dev container ('claude-box devcontainer'), ~/.config/claude-box
# is mounted at /run/claude-box; shells there pick up the 'claude-box login'
# token from it, so Claude starts signed in. claude-box itself passes the token
# in directly, so this only matters for the dev container.
RUN printf '%s\n' \
      'if [ -z "$CLAUDE_CODE_OAUTH_TOKEN" ] && [ -r /run/claude-box/oauth-token ]; then' \
      '  export CLAUDE_CODE_OAUTH_TOKEN="$(tr -d "[:space:]" < /run/claude-box/oauth-token)"' \
      'fi' >> /etc/bash.bashrc

# Keep Claude's login and user config inside the mounted project, not the image.
# The project's own .claude folder (skills, commands, agents, settings) is
# picked up as normal; this is just the user-level config. Keep it out of git.
ENV CLAUDE_CONFIG_DIR=/workspace/.claude-user

# Run as the 'node' user, renumbered to your UID/GID (claude-box passes them),
# so files Claude writes in the mounted folder stay owned by you
ARG UID=1000
ARG GID=1000
RUN groupmod -o -g "$GID" node \
 && usermod -o -u "$UID" -g "$GID" node \
 && chown -R node:node /home/node
USER node
WORKDIR /workspace

ENTRYPOINT ["claude"]
