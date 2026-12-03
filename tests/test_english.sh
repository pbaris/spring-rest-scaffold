#!/usr/bin/env bash
# All plugin documentation, comments and generated text are in English (offline).
source "$(dirname "$0")/lib.sh"
cd "$REPO_ROOT" || exit 1
# Greek and Coptic block, U+0370..U+03FF, as UTF-8 bytes: CE 80-BF and CF 80-BF.
greek=$(LC_ALL=C grep -rlE $'\xce[\x80-\xbf]|\xcf[\x80-\xbf]' --exclude-dir=.git --exclude-dir=.superpowers . || true)
[[ -z "$greek" ]] || fail "non-English text in: $(echo $greek)"
finish
