#!/usr/bin/env bash
# Checks a skill directory against the Agent Skills spec (agentskills.io)
# and the portability rules of this repo.
# Usage: validate-skill.sh SKILL_DIR   → exit 0 if it is valid.
set -u
dir="${1:?usage: validate-skill.sh SKILL_DIR}"
file="$dir/SKILL.md"
errors=0
err() { echo "INVALID: $*"; errors=$((errors + 1)); }

[[ -f "$file" ]] || { err "no SKILL.md in $dir"; exit 1; }

# Frontmatter = the lines between the first and the second '---'.
[[ "$(head -n1 "$file")" == "---" ]] || err "SKILL.md must start with '---'"
frontmatter=$(awk 'NR==1{next} /^---$/{exit} {print}' "$file")
body=$(awk 'f>=2{print} /^---$/{f++}' "$file")

# Only these keys are portable across tools.
while IFS= read -r key; do
    case "$key" in
        name|description|license|compatibility|metadata) ;;
        *) err "non-portable frontmatter key: $key" ;;
    esac
done < <(grep -oE '^[A-Za-z_-]+:' <<<"$frontmatter" | tr -d ':')

name=$(sed -n 's/^name:[[:space:]]*//p' <<<"$frontmatter")
desc=$(sed -n 's/^description:[[:space:]]*//p' <<<"$frontmatter")

[[ -n "$name" ]] || err "missing name"
[[ "$name" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] || err "name must be lowercase letters, digits and single hyphens: '$name'"
(( ${#name} <= 64 )) || err "name longer than 64 chars"
[[ "$name" == "$(basename "$dir")" ]] || err "name '$name' must match directory '$(basename "$dir")'"

[[ -n "$desc" ]] || err "missing description"
(( ${#desc} <= 1024 )) || err "description longer than 1024 chars (${#desc})"

lines=$(wc -l < "$file")
(( lines < 500 )) || err "SKILL.md has $lines lines (must be < 500)"

# Every reference to references/, assets/, scripts/ must exist.
while IFS= read -r ref; do
    ref="${ref%.}"   # full stop at the end of a sentence
    [[ -e "$dir/$ref" ]] || err "referenced file not found: $ref"
done < <(grep -oE '(references|assets|scripts)/[A-Za-z0-9._/-]+' <<<"$body" | sort -u)

(( errors == 0 ))
