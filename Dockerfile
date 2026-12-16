FROM node:22-slim

# Tools Claude Code leans on day to day
RUN apt-get update \
 && apt-get install -y --no-install-recommends git ripgrep curl ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# Claude Code itself (Node only ever lives in here)
RUN npm install -g @anthropic-ai/claude-code

# Claude can't update itself here (it is installed as root, runs as 'node'),
# so don't let it try; 'claude-box update' rebuilds with the latest version
ENV DISABLE_AUTOUPDATER=1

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
