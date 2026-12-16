FROM node:22-slim

# Tools Claude Code leans on day to day
RUN apt-get update \
 && apt-get install -y --no-install-recommends git ripgrep curl ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# Claude Code itself (Node only ever lives in here)
RUN npm install -g @anthropic-ai/claude-code

# Keep Claude's login and user config inside the mounted project, not the image.
# The project's own .claude folder (skills, commands, agents, settings) is
# picked up as normal; this is just the user-level config. Keep it out of git.
ENV CLAUDE_CONFIG_DIR=/workspace/.claude-user

# The 'node' user is UID 1000, which usually matches your Debian user,
# so files Claude writes in the mounted folder stay owned by you
USER node
WORKDIR /workspace

ENTRYPOINT ["claude"]
