#!/usr/bin/env bash
# Installs the skill for every tool with symlinks to this repo,
# so every change in the repo applies at once, without reinstalling.
#
#   ~/.claude/skills/   → Claude Code (and OpenCode, which reads this folder too)
#   ~/.agents/skills/   → OpenCode, Codex and other tools that follow the shared spec
#
# Usage: install.sh [--uninstall] [--target DIR]...
set -euo pipefail
repo="$(cd "$(dirname "$0")" && pwd)"
name=spring-rest-scaffold
skill="$repo/skills/$name"

uninstall=no
targets=()
while (( $# )); do
    case "$1" in
        --uninstall) uninstall=yes; shift ;;
        --target) targets+=("$2"); shift 2 ;;
        *) echo "error: unknown option: $1" >&2; exit 2 ;;
    esac
done
(( ${#targets[@]} )) || targets=("$HOME/.claude/skills" "$HOME/.agents/skills")

for dir in "${targets[@]}"; do
    link="$dir/$name"
    ours=no
    [[ -L "$link" && "$(readlink "$link")" == "$skill" ]] && ours=yes

    if [[ $uninstall == yes ]]; then
        if [[ $ours == yes ]]; then rm "$link"; echo "removed: $link"
        elif [[ -e "$link" || -L "$link" ]]; then echo "skip: $link is not our symlink, left as is"
        fi
        continue
    fi

    if [[ $ours == yes ]]; then
        echo "ok: $link"
    elif [[ -e "$link" || -L "$link" ]]; then
        echo "skip: $link already exists and is not our symlink; remove it yourself to install"
    else
        mkdir -p "$dir"
        ln -s "$skill" "$link"
        echo "installed: $link -> $skill"
    fi
done
