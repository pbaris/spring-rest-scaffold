#!/usr/bin/env bash
# Very simple templating for markdown: conditional blocks.
#
#   <!-- if:db -->
#   ...text kept only when the "db" flag is given...
#   <!-- endif:db -->
#
# Marker lines are always removed. Nested blocks are not allowed,
# so the template stays easy to read.

# render_template TEMPLATE_FILE FLAG... → prints the result
render_template() {
    local file=$1; shift
    awk -v flags=" $* " '
        match($0, /^[[:space:]]*<!-- if:[a-z-]+ -->[[:space:]]*$/) {
            if (open != "") { print "nested block if:" $0 " inside if:" open > "/dev/stderr"; exit 2 }
            open = $0; sub(/.*if:/, "", open); sub(/ -->.*/, "", open)
            keep = index(flags, " " open " ") > 0
            next
        }
        match($0, /^[[:space:]]*<!-- endif:[a-z-]+ -->[[:space:]]*$/) {
            name = $0; sub(/.*endif:/, "", name); sub(/ -->.*/, "", name)
            if (name != open) { print "endif:" name " does not close if:" open > "/dev/stderr"; exit 2 }
            open = ""
            next
        }
        open == "" || keep { print }
        END { if (open != "") { print "unclosed block if:" open > "/dev/stderr"; exit 2 } }
    ' "$file"
}

# fill_placeholders FILE KEY=VALUE... → prints FILE with every {{KEY}} replaced by VALUE.
# A {{placeholder}} left without a value is an error (exit 2), so nothing half-filled is written.
fill_placeholders() {
    local file=$1; shift
    awk -v file="$file" '
        BEGIN {
            for (i = 1; i < ARGC; i++) {
                eq = index(ARGV[i], "=")
                vals["{{" substr(ARGV[i], 1, eq - 1) "}}"] = substr(ARGV[i], eq + 1)
                delete ARGV[i]
            }
            ARGV[1] = file
            ARGC = 2
        }
        {
            line = $0; out = ""
            while (match(line, /\{\{[a-z_]+\}\}/)) {
                key = substr(line, RSTART, RLENGTH)
                if (!(key in vals)) { print "no value for " key > "/dev/stderr"; bad = 1; exit 2 }
                out = out substr(line, 1, RSTART - 1) vals[key]
                line = substr(line, RSTART + RLENGTH)
            }
            print out line
        }
        END { if (bad) exit 2 }
    ' "$@" </dev/null
}
