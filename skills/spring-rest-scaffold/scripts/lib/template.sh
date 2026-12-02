#!/usr/bin/env bash
# Πολύ απλό templating για markdown: blocks υπό συνθήκη.
#
#   <!-- if:db -->
#   ...κείμενο που μένει μόνο αν δοθεί το flag "db"...
#   <!-- endif:db -->
#
# Οι γραμμές-markers αφαιρούνται πάντα. Nested blocks δεν επιτρέπονται,
# για να μένει το template εύκολο στην ανάγνωση.

# render_template TEMPLATE_FILE FLAG... → τυπώνει το αποτέλεσμα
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
