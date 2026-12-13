#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

PRAC="${1:-$PROJECT_DIR/resultados/prac.txt}"
OUT="${2:-$PROJECT_DIR/resultados/abreviaturas_metodo3.txt}"
MAX="${3:-2500}"    

#Verify file
if [ ! -f "$PRAC" ]; then
    echo "File not found" >&2
    exit 1
fi

mkdir -p "$(dirname "$OUT")"

#lower split words, count and order freq
LC_ALL=C.UTF-8 sed 's/.*/\L&/' "$PRAC" \
  | LC_ALL=C.UTF-8 grep -oE '[[:alpha:]]+' \
  | LC_ALL=C sort | uniq -c \
  | LC_ALL=C sort -k1,1nr -k2,2 \
  | LC_ALL=C awk '

    #count char
    function clen(s) {
        gsub(/[\200-\277]/, "", s)
        return length(s)
    }


    function prefix(w, k,   i, n, c, L) {
        L = length(w)
        n = 0
        for (i = 1; i <= L; i++) {
            c = substr(w, i, 1)
            if (c !~ /[\200-\277]/) {
                n++
                if (n > k)
                    return substr(w, 1, i - 1)
            }
        }
        return w
    }

    {
        word[NR] = $2
        Wfreq[NR] = $1
        Wvocab[$2] = $1
    }

    #trunc
    END {
        for (i = 1; i <= NR; i++) {
            w = word[i]
            n = clen(w)

            for (k = 1; k < n; k++) {
                a = prefix(w, k)

                if ((a in Wvocab) && Wvocab[a] >= Wfreq[i])
                    continue
                if (a in owner)
                    continue

                #freq * char
                owner[a] = w
                value[a] = Wfreq[i] * (n - k)    
                break
            }
        }

        for (a in owner)
            printf "%d\t%s\t%s\n", value[a], a, owner[a]
    }' \
  | LC_ALL=C sort -t "$(printf '\t')" -k1,1nr -k2,2 \
  | { if [ "$MAX" -gt 0 ]; then head -n "$MAX"; else cat; fi; } \
  | cut -f2- \
  | LC_ALL=C sort > "$OUT"

echo "Added $OUT ($(wc -l < "$OUT") abbreviations)"
