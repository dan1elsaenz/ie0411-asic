#!/usr/bin/env bash
###############################################################################
# TABLAS EN MARKDOWN
#
# Convierte filas separadas por tabuladores en una tabla con columnas alineadas.
###############################################################################

LC_ALL=C awk -F'\t' '
    function width(s,   t) { t = s; return length(s) - gsub(/[\200-\277]/, "", t) }
    function pad(s, w)     { return s sprintf("%" (w - width(s) + 1) "s", "") }

    {
        for (i = 1; i <= NF; i++) {
            cell[NR, i] = $i
            if (width($i) > w[i]) w[i] = width($i)
        }
        if (NF > cols) cols = NF
    }

    END {
        for (i = 1; i <= cols; i++) if (w[i] < 3) w[i] = 3

        for (r = 1; r <= NR; r++) {
            line = "|"
            for (i = 1; i <= cols; i++) line = line " " pad(cell[r, i], w[i]) "|"
            print line

            if (r == 1) {
                line = "|"
                for (i = 1; i <= cols; i++) {
                    dashes = ""
                    for (k = 0; k < w[i] + 2; k++) dashes = dashes "-"
                    line = line dashes "|"
                }
                print line
            }
        }
    }'
