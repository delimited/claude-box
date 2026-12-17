#!/usr/bin/env bash
# install.sh - does the install step from README.md (Get started) for the current user.
#
#   Step 1: copy claude-box to ~/.local/bin and make it executable, and put
#           the default Dockerfile in ~/.config/claude-box/ (an older
#           default there is replaced; one you have edited is kept)
#   Step 2: export CLAUDE_PROJECTS from the shell's startup file
#
# Usage: ./install.sh <projects-dir>
#   projects-dir  folder that holds your projects (required, e.g. ~/code)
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

# --- Arguments -------------------------------------------------------------
usage() {
    echo "Usage: $0 <projects-dir>"
    echo "  projects-dir  folder that holds your projects, e.g. ~/code (required)"
}

# Checked before anything is touched, so a missing argument changes nothing
case ${1:-} in
    -h|--help) usage; exit 0 ;;
    "")
        usage >&2
        echo "install.sh: projects-dir is required. Nothing was changed." >&2
        exit 1 ;;
esac
[[ $# -le 1 ]] || { usage >&2; echo "install.sh: too many arguments. Nothing was changed." >&2; exit 1; }

projects=$1
case $projects in
    "~")   projects=$HOME ;;
    "~/"*) projects=$HOME/${projects#"~/"} ;;
esac
case $projects in
    /*) ;;
    *)  projects=$PWD/$projects ;;
esac
[[ $projects == / ]] || projects=${projects%/}

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
src="$script_dir/claude-box"
[[ -f $src ]] || die "claude-box not found next to install.sh"
src_dockerfile="$script_dir/Dockerfile"
[[ -f $src_dockerfile ]] || die "Dockerfile not found next to install.sh"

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

config_dir=${XDG_CONFIG_HOME:-$HOME/.config}/claude-box
dest_dockerfile=$config_dir/Dockerfile
# A pristine copy of what was last installed tells an edited Dockerfile
# (kept) from an old unedited default (replaced)
orig_dockerfile=$config_dir/.Dockerfile.orig
mkdir -p "$config_dir"
if [[ ! -f $dest_dockerfile ]]; then
    install -m 0644 "$src_dockerfile" "$dest_dockerfile"
    install -m 0644 "$src_dockerfile" "$orig_dockerfile"
    info "Installed the default Dockerfile to $dest_dockerfile"
elif cmp -s "$src_dockerfile" "$dest_dockerfile"; then
    install -m 0644 "$src_dockerfile" "$orig_dockerfile"
    info "Default Dockerfile in $dest_dockerfile is up to date"
elif cmp -s "$dest_dockerfile" "$orig_dockerfile"; then
    install -m 0644 "$src_dockerfile" "$dest_dockerfile"
    install -m 0644 "$src_dockerfile" "$orig_dockerfile"
    info "Updated the default Dockerfile in $dest_dockerfile"
else
    warn "$dest_dockerfile differs from this repo's Dockerfile; keeping yours."
    echo "Compare them with: diff $dest_dockerfile $src_dockerfile"
fi

# --- Step 2: set CLAUDE_PROJECTS -------------------------------------------
# Write $HOME-relative paths as $HOME so the line stays portable; escape the rest
if [[ $projects == "$HOME" || $projects == "$HOME"/* ]]; then
    prefix='$HOME'
    rest=${projects#"$HOME"}
else
    prefix=
    rest=$projects
fi
rest=$(printf '%s' "$rest" | sed -e 's/[\\"$`]/\\&/g')
export_line="export CLAUDE_PROJECTS=\"${prefix}${rest}\""

if [[ -z $rc ]]; then
    warn "unsupported shell '$shell_name'; skipping step 2."
    echo "Add this to your shell's startup file yourself:"
    echo "  $export_line"
    exit 0
fi

[[ -d $projects ]] || warn "$projects does not exist yet; create it before running claude-box."

info "Setting CLAUDE_PROJECTS in $rc"
touch "$rc"
pattern='^[[:space:]]*(export[[:space:]]+)?CLAUDE_PROJECTS='
if grep -qE "$pattern" "$rc"; then
    # Overwrite the first existing line in place and drop any duplicates.
    # ENVIRON keeps the backslashes in export_line intact.
    tmp=$(mktemp "$rc.XXXXXX")
    new="$export_line" awk -v pat="$pattern" '
        $0 ~ pat { if (!done) print ENVIRON["new"]; done = 1; next }
        { print }' "$rc" > "$tmp"
    cat "$tmp" > "$rc"
    rm -f "$tmp"
    info "Replaced the existing CLAUDE_PROJECTS line in $rc"
else
    printf '\n%s\n' "$export_line" >> "$rc"
fi

# For bash, check that the login profile reads .bashrc, so login shells pick it up too
if [[ $shell_name == bash ]] && ! grep -q 'bashrc' "$profile" 2>/dev/null; then
    warn "$profile is missing or does not load ~/.bashrc, so login shells won't see CLAUDE_PROJECTS."
    echo "Add these lines to $profile:"
    echo '  if [ -f ~/.bashrc ]; then . ~/.bashrc; fi'
fi

echo
info "Done. Open a new shell, or run: source $rc"
