#!/usr/bin/env bash
# install.sh - does Setup steps 1 and 2 from README.md for the current user.
#
#   Step 1: copy claude-box to ~/.local/bin and make it executable
#   Step 2: export CLAUDE_PROJECTS="$HOME/code" from the shell's startup file
#
# Supported: Debian and its derivatives (Ubuntu, Pop!_OS, Mint, ...),
# RHEL and Fedora (and RHEL-based clones such as Rocky and Alma).
#
# Login vs non-login shells: a script can't tell how the user's terminal
# starts its shell, so the variable goes in a file that both kinds read.
#   bash: ~/.bashrc. Interactive non-login shells read it directly. Login
#         shells read it through the profile file, which has to source it.
#         Debian's ~/.profile and Fedora's ~/.bash_profile both do.
#   zsh:  ~/.zshenv. Every zsh reads it, login or not.

set -euo pipefail

info() { printf '==> %s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die()  { printf 'install.sh: %s\n' "$*" >&2; exit 1; }

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
src="$script_dir/claude-box"
[[ -f $src ]] || die "claude-box not found next to install.sh"

# --- Detect the distribution family ----------------------------------------
# OS_RELEASE_FILE can point elsewhere for testing; it defaults to /etc/os-release.
os_release=${OS_RELEASE_FILE:-/etc/os-release}
[[ -r $os_release ]] || die "cannot read $os_release; unsupported system"

os_id=$(. "$os_release"; echo "${ID:-}")
os_like=$(. "$os_release"; echo "${ID_LIKE:-}")
# Pad with spaces so each distro name matches as a whole word
words=" $os_id $os_like "

if [[ $words == *" debian "* ]]; then
    family=debian
    profile=$HOME/.profile          # Debian's default login file
elif [[ $words == *" fedora "* || $words == *" rhel "* ]]; then
    family=rhel
    profile=$HOME/.bash_profile     # Fedora/RHEL default login file
else
    die "unsupported distribution '$os_id'. Supported: Debian family, RHEL, Fedora."
fi
info "Detected $family-family distribution ($os_id)"

# --- Detect the user's login shell -----------------------------------------
user=${USER:-$(id -un)}
login_shell=$(getent passwd "$user" | cut -d: -f7 || true)
[[ -n $login_shell ]] || login_shell=${SHELL:-}
shell_name=$(basename "${login_shell:-unknown}")

case $shell_name in
    bash) rc=$HOME/.bashrc ;;
    zsh)  rc=${ZDOTDIR:-$HOME}/.zshenv ;;
    *)    rc= ;;
esac
info "Login shell: $shell_name"

# --- Step 1: install claude-box --------------------------------------------
info "Installing claude-box to ~/.local/bin"
mkdir -p "$HOME/.local/bin"
install -m 0755 "$src" "$HOME/.local/bin/claude-box"

case :$PATH: in
    *:"$HOME/.local/bin":*) ;;
    *) warn "~/.local/bin is not on your PATH in this shell. Open a new login session, or add it to your PATH." ;;
esac

# --- Step 2: set CLAUDE_PROJECTS -------------------------------------------
if [[ -z $rc ]]; then
    warn "unsupported shell '$shell_name'; skipping step 2."
    echo "Add this to your shell's startup file yourself:"
    echo '  export CLAUDE_PROJECTS="$HOME/code"'
    exit 0
fi

info "Setting CLAUDE_PROJECTS in $rc"
touch "$rc"
if grep -qE '^[[:space:]]*(export[[:space:]]+)?CLAUDE_PROJECTS=' "$rc"; then
    info "CLAUDE_PROJECTS is already set in $rc; leaving it unchanged"
else
    printf '\nexport CLAUDE_PROJECTS="$HOME/code"\n' >> "$rc"
fi

# For bash, check that the login profile reads .bashrc, so login shells pick it up too
if [[ $shell_name == bash ]] && ! grep -q 'bashrc' "$profile" 2>/dev/null; then
    warn "$profile is missing or does not load ~/.bashrc, so login shells won't see CLAUDE_PROJECTS."
    echo "Add these lines to $profile:"
    echo '  if [ -f ~/.bashrc ]; then . ~/.bashrc; fi'
fi

echo
info "Done. Open a new shell, or run: source $rc"
