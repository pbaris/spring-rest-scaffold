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
