#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

PRAC="${1:-$PROJECT_DIR/resultados/prac.txt}"
OUT="${2:-$PROJECT_DIR/resultados/abreviaturas_contracao.txt}"

#Verify file 
if [ ! -f "$PRAC" ]; then
    echo "File not found" >&2
    exit 1
fi

mkdir -p "$(dirname "$OUT")"

#lower split words 
LC_ALL=C.UTF-8 sed 's/.*/\L&/' "$PRAC" \
  | LC_ALL=C.UTF-8 grep -oE '[[:alpha:]]+' \
  | LC_ALL=C sort | uniq -c \
  | LC_ALL=C sort -k1,1nr -k2,2 \
  | LC_ALL=C awk '

    #Count char 
    function clen(s) {
        gsub(/[\200-\277]/, "", s)
        return length(s)
    }

    #keep first letter 
    function contract(w, firstW, restW) {
        match(w, /^([\300-\377][\200-\277]*|[^\200-\277])/)
        firstW = substr(w, 1, RLENGTH)
        restW = substr(w, RLENGTH + 1)
     #remove vogals 
        gsub(/a|e|i|o|u|á|à|â|ã|ä|å|è|é|ê|ë|ì|í|î|ï|ò|ó|ô|õ|ö|ù|ú|û|ü/, "", restW)

        return firstW restW
    }

    #Save words, freq and vocab         
    {
        word[NR] = $2
        Wfreq[NR] = $1
        Wvocab[$2] = $1
    }

    #gen abv 
    END {
        for (i = 1; i <= NR; i++) {
            w = word[i]
            a = contract(w)

           if (clen(a) >= clen(w))
                continue

            if ((a in Wvocab) && Wvocab[a] >= Wfreq[i])
                continue

            if (a in owner)
                continue

            owner[a] = w
        }

        for (a in owner)
            printf "%s\t%s\n", a, owner[a]
    }' \
  | LC_ALL=C sort > "$OUT"

echo "Added $OUT ($(wc -l < "$OUT") abbreviations)"
