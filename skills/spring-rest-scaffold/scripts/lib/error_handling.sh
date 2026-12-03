#!/usr/bin/env bash
# Which error-handling-spring-boot-starter version goes with which Spring Boot version.
# This file is `source`d; it has no side effects.
#
# The starter's README.adoc has a "Spring Boot compatibility" table: one row per starter version, with the
# Spring Boot versions in the next cell, e.g.
#
#   |https://github.com/wimdeblauwe/error-handling-spring-boot-starter/releases/tag/5.2.0[5.2.0]
#   |4.1.x
#
# The Spring Boot cell can also list several minors ("3.3.x, 3.4.x, 3.5.x") or a whole major ("3.x").

# Where apply-assets.sh reads the table, and the version it uses when it cannot.
ERROR_HANDLING_TABLE_URL_DEFAULT="https://raw.githubusercontent.com/wimdeblauwe/error-handling-spring-boot-starter/master/README.adoc"
ERROR_HANDLING_FALLBACK_VERSION="5.2.0"

# error_handling_version BOOT_VERSION README_ADOC → "<version> exact" or "<version> nearest", or nothing.
# exact: the newest stable starter whose row lists the Boot minor (or its whole major).
# nearest: the Boot minor is not in the table yet; the newest starter of the nearest older minor of the same
# major (the table is updated by hand and can be late).
error_handling_version() {
    awk -v boot="$1" '
        function newer(a, b,    x, y, i) { # 1 if version a > version b
            split(a, x, "."); split(b, y, ".")
            for (i = 1; i <= 3; i++) if (x[i] + 0 != y[i] + 0) return x[i] + 0 > y[i] + 0
            return 0
        }
        function consider(v, rank) {
            if (rank > best_rank || (rank == best_rank && newer(v, best))) { best = v; best_rank = rank }
        }
        BEGIN { split(boot, b, "."); major = b[1] + 0; minor = b[2] + 0; best_rank = -1 }
        /^== Spring Boot compatibility/ { intable = 1; next }
        intable && /^== / { exit }
        !intable { next }
        /releases\/tag\/[^[]*\[[0-9]+\.[0-9]+\.[0-9]+\]$/ {
            version = $0; sub(/.*\[/, "", version); sub(/\]$/, "", version); pending = 1; next
        }
        pending && /^\|/ {
            pending = 0
            n = split(substr($0, 2), cells, /, */)
            for (i = 1; i <= n; i++) {
                cell = cells[i]
                if (cell == major ".x" || cell == major "." minor ".x") consider(version, 1000)
                else if (split(cell, p, ".") == 3 && p[1] + 0 == major && p[2] + 0 < minor && p[3] == "x")
                    consider(version, p[2] + 0)
            }
        }
        END {
            if (best_rank >= 1000) print best " exact"
            else if (best_rank >= 0) print best " nearest"
        }
    ' "$2"
}
