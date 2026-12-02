#!/usr/bin/env bash
# Εγκαθιστά το skill για όλα τα εργαλεία με symlinks προς αυτό το repo.
# Έτσι κάθε αλλαγή στο repo ισχύει αμέσως, χωρίς επανεγκατάσταση.
#
#   ~/.claude/skills/   → Claude Code (και OpenCode, που διαβάζει κι αυτόν τον φάκελο)
#   ~/.agents/skills/   → OpenCode, Codex και άλλα εργαλεία που ακολουθούν το κοινό spec
#
# Χρήση: install.sh [--uninstall] [--target DIR]...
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
