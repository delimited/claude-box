#!/usr/bin/env bash
# uninstall.sh - removes claude-box and everything it created for this user.
#
# Usage: ./uninstall.sh [-n|--dry-run] [-y|--yes] [projects-dir]
#   -n, --dry-run  show what would be removed, change nothing
#   -y, --yes      don't ask; remove everything, project data included
#   projects-dir   where to look for project data; defaults to
#                  CLAUDE_PROJECTS, or the line install.sh wrote
#
# It shows everything it finds, then asks twice: once for the tool itself
# (script, settings, sign-in token, Docker images and VS Code dev container
# images), and once more for data kept inside your projects (Claude's
# history and per-project logins in .claude-user/, custom .claude-box/
# Dockerfiles, generated dev container files). Answer no to the second to
# keep that data.
#
# What it looks for:
#   ~/.local/bin/claude-box
#   the CLAUDE_PROJECTS line install.sh wrote to ~/.bashrc or ~/.zshenv
#   $XDG_CONFIG_HOME/claude-box (default Dockerfile, sign-in token)
#   Docker images claude-box-* (claude-box-base included) and untagged ones
#   labelled claude-box.project or claude-box.base
#   VS Code dev containers made from .devcontainer/claude-box, and their images
#   in projects under CLAUDE_PROJECTS, and any project an image names:
#     .claude-user/, .claude-box/, .devcontainer/claude-box/, and the
#     ".claude-user/" line early versions added to .gitignore
#
# It stops without changing anything if a claude-box session or one of its
# dev containers is running. This repository itself is left for you to delete.

set -euo pipefail

info() { printf '==> %s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die()  { printf 'uninstall.sh: %s\n' "$*" >&2; exit 1; }

dry_run="" assume_yes="" projects_arg=""
for arg in "$@"; do
    case $arg in
        -n|--dry-run) dry_run=1 ;;
        -y|--yes)     assume_yes=1 ;;
        -h|--help)    awk 'NR > 1 && !/^#/ { exit } NR > 1' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        -*)           die "unknown option: $arg (see --help)" ;;
        *)            [[ -z ${projects_arg:-} ]] || die "only one projects-dir, please"
                      projects_arg=$arg ;;
    esac
done

LABEL_KEY=claude-box.project
config_dir=${XDG_CONFIG_HOME:-$HOME/.config}/claude-box
bin=$HOME/.local/bin/claude-box
rc_files=("$HOME/.bashrc" "${ZDOTDIR:-$HOME}/.zshenv")
rc_pattern='^[[:space:]]*(export[[:space:]]+)?CLAUDE_PROJECTS='

have_docker=""
if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    have_docker=1
else
    warn "Docker isn't available, so images and dev containers are left alone."
fi

# --- Find the projects folder ----------------------------------------------
# From the argument, the environment, the line install.sh wrote, or the default
projects_root=${projects_arg:-${CLAUDE_PROJECTS:-}}
if [[ -z $projects_root ]]; then
    for rc in "${rc_files[@]}"; do
        line=$(grep -E "$rc_pattern" "$rc" 2>/dev/null | head -n 1) || continue
        value=${line#*=}; value=${value#\"}; value=${value%\"}
        value=${value//\$HOME/$HOME}; value=${value//\\/}
        projects_root=$value
        break
    done
fi
projects_root=${projects_root:-$HOME/code}
[[ -d $projects_root ]] && projects_root=$(cd "$projects_root" && pwd)

# --- Docker: running sessions, images, dev containers ----------------------
images=() devcontainers=() devcontainer_images=() label_projects=()
if [[ -n $have_docker ]]; then
    running=$(docker ps -q --filter "label=$LABEL_KEY")
    dc_running=$(docker ps --filter label=devcontainer.config_file \
        --format '{{.ID}} {{.Label "devcontainer.config_file"}}' \
        | awk '$2 ~ /\/\.devcontainer\/claude-box\/devcontainer\.json$/ { print $1 }')
    if [[ -n $running || -n $dc_running ]]; then
        echo "These claude-box containers are running:" >&2
        for id in $running; do
            docker ps --filter "id=$id" --format '  {{.Names}} ({{.Image}})' >&2
        done
        for id in $dc_running; do
            docker ps --filter "id=$id" --format '  {{.Names}} (VS Code dev container)' >&2
        done
        die "close them (exit Claude, or close VS Code's dev container window) and run this again. Nothing was changed."
    fi

    mapfile -t images < <(
        # The base last, after the project images built on it
        docker images --format '{{.Repository}}' --filter 'reference=claude-box-*' \
            | grep -vx claude-box-base | sort -u || true
        { docker images -q --no-trunc --filter dangling=true --filter "label=$LABEL_KEY"
          docker images -q --no-trunc --filter dangling=true --filter label=claude-box.base
        } | sort -u
        docker images --format '{{.Repository}}' --filter reference=claude-box-base
    )
    # The project each image was built for, to find projects outside
    # CLAUDE_PROJECTS ('index' copes with images that have no labels)
    for img in "${images[@]}"; do
        p=$(docker image inspect -f "{{with index .Config \"Labels\"}}{{index . \"$LABEL_KEY\"}}{{end}}" "$img" 2>/dev/null || true)
        [[ -n $p ]] && label_projects+=("$p")
    done

    # Stopped VS Code dev containers made from claude-box's devcontainer.json
    while read -r id image cfg; do
        [[ $cfg == */.devcontainer/claude-box/devcontainer.json ]] || continue
        devcontainers+=("$id")
        # VS Code's own derived image (vsc-...), not the claude-box one
        [[ $image == claude-box-* ]] || devcontainer_images+=("$image")
        label_projects+=("${cfg%/.devcontainer/claude-box/devcontainer.json}")
    done < <(docker ps -a --filter label=devcontainer.config_file \
        --format '{{.ID}} {{.Image}} {{.Label "devcontainer.config_file"}}')
    mapfile -t devcontainer_images < <(printf '%s\n' "${devcontainer_images[@]}" | grep . | sort -u || true)
fi

# --- Project data ----------------------------------------------------------
# Search the projects folder a few levels down (skipping dependency folders
# and git internals), plus every project an image or dev container names.
search_roots=()
[[ -d $projects_root ]] && search_roots+=("$projects_root")
for p in "${label_projects[@]}"; do
    [[ -d $p ]] && search_roots+=("$p")
done

project_paths=() gitignores=()
if [[ ${#search_roots[@]} -gt 0 ]]; then
    mapfile -t project_paths < <(
        find "${search_roots[@]}" -maxdepth 3 \
            \( -name node_modules -o -name .git -o -name .venv \) -prune -o \
            \( -type d \( -name .claude-user -o -path '*/.devcontainer/claude-box' \) -print \) \
            -o \( -type f -path '*/.claude-box/Dockerfile' -printf '%h\n' \) \
            2>/dev/null | sort -u
    )
    mapfile -t gitignores < <(
        find "${search_roots[@]}" -maxdepth 3 \
            \( -name node_modules -o -name .git -o -name .venv \) -prune -o \
            -type f -name .gitignore -print 2>/dev/null \
            | sort -u | while read -r f; do grep -qx '.claude-user/' "$f" && echo "$f"; done
    )
fi

# --- Show what was found ---------------------------------------------------
tool_items=0
show() { printf '  %s\n' "$@"; }

echo "claude-box itself:"
[[ -f $bin ]] && { show "$bin"; tool_items=$((tool_items + 1)); }
for rc in "${rc_files[@]}"; do
    if grep -qE "$rc_pattern" "$rc" 2>/dev/null; then
        show "CLAUDE_PROJECTS line in $rc"
        tool_items=$((tool_items + 1))
    fi
done
if [[ -d $config_dir ]]; then
    note=""; [[ -f $config_dir/oauth-token ]] && note=" (includes your sign-in token)"
    show "$config_dir$note"
    tool_items=$((tool_items + 1))
fi
for img in "${images[@]}"; do
    [[ $img == sha256:* ]] && show "Docker image (untagged leftover) ${img:7:12}" || show "Docker image $img"
    tool_items=$((tool_items + 1))
done
for id in "${devcontainers[@]}"; do
    show "VS Code dev container ${id:0:12} (stopped)"
    tool_items=$((tool_items + 1))
done
for img in "${devcontainer_images[@]}"; do
    show "VS Code dev container image $img"
    tool_items=$((tool_items + 1))
done
[[ $tool_items -eq 0 ]] && show "(nothing found)"

echo
echo "Data inside your projects (searched $projects_root${label_projects:+ and projects named by images}):"
for p in "${project_paths[@]}"; do
    case $p in
        */.claude-user) show "$p  (Claude's settings and history for the project, maybe a login)" ;;
        */.devcontainer/claude-box) show "$p  (generated dev container files)" ;;
        */.claude-box) show "$p  (a custom Dockerfile you added)" ;;
    esac
done
for f in "${gitignores[@]}"; do
    show "the .claude-user/ line in $f"
done
project_items=$(( ${#project_paths[@]} + ${#gitignores[@]} ))
[[ $project_items -eq 0 ]] && show "(nothing found)"
echo

if [[ $tool_items -eq 0 && $project_items -eq 0 ]]; then
    info "Nothing of claude-box is left on this machine."
    exit 0
fi
if [[ -n $dry_run ]]; then
    info "Dry run: nothing was changed."
    exit 0
fi

ask() {  # ask "question" -> 0 for yes
    [[ -n $assume_yes ]] && return 0
    [[ -t 0 ]] || die "no terminal to ask on; pass --yes to confirm, or --dry-run to look. Nothing was changed."
    local answer
    read -rp "$1 [y/N] " answer
    [[ $answer == [yY]* ]]
}

remove_tool=""; remove_projects=""
if [[ $tool_items -gt 0 ]] && ask "Remove claude-box itself (the first list)?"; then
    remove_tool=1
fi
if [[ $project_items -gt 0 ]] && ask "Also delete the data inside your projects (the second list)? This can't be undone."; then
    remove_projects=1
fi
[[ -n $remove_tool || -n $remove_projects ]] || { info "Nothing was changed."; exit 0; }
echo

# --- Remove ----------------------------------------------------------------
if [[ -n $remove_tool ]]; then
    if [[ -f $bin ]]; then rm -f "$bin" && info "Removed $bin"; fi

    for rc in "${rc_files[@]}"; do
        grep -qE "$rc_pattern" "$rc" 2>/dev/null || continue
        # Drop the line; if install.sh appended it (a blank line, then it, at
        # the end of the file), drop that blank line too
        tmp=$(mktemp "$rc.XXXXXX")
        awk -v pat="$rc_pattern" '
            { lines[NR] = $0 }
            END {
                n = NR
                while (n > 0 && lines[n] ~ pat) n--          # trailing export lines
                if (n < NR && n > 0 && lines[n] == "") n--  # and the blank line before
                for (i = 1; i <= n; i++) if (lines[i] !~ pat) print lines[i]
            }' "$rc" > "$tmp"
        cat "$tmp" > "$rc"
        rm -f "$tmp"
        info "Removed the CLAUDE_PROJECTS line from $rc"
    done

    if [[ -d $config_dir ]]; then
        rm -rf "$config_dir"
        info "Removed $config_dir"
    fi

    for id in "${devcontainers[@]}"; do
        docker rm "$id" >/dev/null && info "Removed VS Code dev container ${id:0:12}"
    done
    for img in "${devcontainer_images[@]}" "${images[@]}"; do
        shown=$img; [[ $img == sha256:* ]] && shown="leftover ${img:7:12}"
        if err=$(docker image rm "$img" 2>&1 >/dev/null); then
            info "Removed Docker image $shown"
        else
            warn "couldn't remove Docker image $shown: ${err##*: }"
        fi
    done
fi

if [[ -n $remove_projects ]]; then
    for p in "${project_paths[@]}"; do
        rm -rf "$p" && info "Removed $p"
        # Don't leave an empty .devcontainer behind
        if [[ $p == */.devcontainer/claude-box ]]; then
            rmdir "${p%/claude-box}" 2>/dev/null || true
        fi
    done
    for f in "${gitignores[@]}"; do
        tmp=$(mktemp "$f.XXXXXX")
        grep -vx '.claude-user/' "$f" > "$tmp" || true
        cat "$tmp" > "$f"
        rm -f "$tmp"
        info "Removed the .claude-user/ line from $f"
    done
fi

echo
info "Done."
[[ -n $remove_tool ]] && echo "Open a new shell so CLAUDE_PROJECTS is no longer set."
[[ -n $remove_tool ]] && echo "If you used 'claude-box login', also revoke that token at https://claude.ai/settings/claude-code"
[[ -n $remove_tool && -n $have_docker ]] && echo "Docker's build cache may still hold layers; 'docker builder prune' clears it (for all images)."
echo "This repository ($(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)) is still here; delete it when you like."
