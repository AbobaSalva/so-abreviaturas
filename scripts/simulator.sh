#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

#simulate
TEST="${1:-$PROJECT_DIR/resultados/test.txt}"
shift


if [ "$#" -gt 0 ]; then
    DICTS=("$@")
else
    DICTS=("$PROJECT_DIR/resultados/abreviaturas_contracao.txt" \
           "$PROJECT_DIR/resultados/abreviaturas_truncagem.txt" \
           "$PROJECT_DIR/resultados/abreviaturas_metodo3.txt")
fi

#Verify 
if [ ! -f "$TEST" ]; then
    echo "File not found: $TEST" >&2
    exit 1
fi
for D in "${DICTS[@]}"; do
    if [ ! -f "$D" ]; then
        echo "File not found: $D" >&2
        exit 1
    fi
done

TOKENS="$(mktemp)"
trap 'rm -f "$TOKENS"' EXIT

#Structure text
LC_ALL=C.UTF-8 sed 's/.*/\L&/' "$TEST" \
  | tr '\n' ' ' | tr -s ' ' \
  | LC_ALL=C.UTF-8 grep -oE '[[:alpha:]]+|[^[:alpha:]]+' > "$TOKENS"


TOTAL_WORDS="$(LC_ALL=C.UTF-8 grep -cE '^[[:alpha:]]' "$TOKENS")"

printf '%-26s %8s %12s %9s %12s %12s %10s\n' \
    "Dictionary" "Entries" "Replaced" "Words(%)" "Orig.chars" "Abbr.chars" "Saving(%)"

for D in "${DICTS[@]}"; do
    LC_ALL=C awk -v D="$D" -v TOTAL_WORDS="$TOTAL_WORDS" -v NAME="$(basename "$D" .txt)" '

        #count char 
        function clen(s) {
            gsub(/[\200-\277]/, "", s)
            return length(s)
        }

        BEGIN {
            while ((getline line < D) > 0) {
                split(line, p, "\t")
                ab[p[2]] = p[1]
                entries++
            }
        }

        #exec token
        {
            n = clen($0)
            orig += n
            if ($0 in ab) {          
                replaced++
                abbr += clen(ab[$0])
            } else {
                abbr += n
            }
        }

        END {
            printf "%-26s %8d %12d %8.1f%% %12d %12d %9.2f%%\n", \
                   NAME, entries, replaced, replaced / TOTAL_WORDS * 100, \
                   orig, abbr, (orig - abbr) / orig * 100
        }' "$TOKENS"
done
