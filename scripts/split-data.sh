
#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

INPUT="${1:-$PROJECT_DIR/dados/frasesPublico10000.txt}"
OUT="${2:-$PROJECT_DIR/resultados}"
SEED="${3:-16}"

if [ -z "$INPUT" ] || [ ! -f "$INPUT" ]; then
    echo "File issue" >&2
    exit 1
fi

export LC_ALL=C
mkdir -p "$OUT"
TMP="$OUT/shuf.tmp"

#random gen
awk -v seed="$SEED" '
    BEGIN {
        RS = ""
        x = seed % 2147483647
        if (x <= 0) x = 1
    }
    {
        gsub(/\n/, "\001")
        x = (x * 16807) % 2147483647
        printf "%d\t%s\n", x, $0
    }
' "$INPUT" | sort -s -n -t "$(printf '\t')" -k1,1 | cut -f2- > "$TMP"

# Calc para number
TOTAL=$(wc -l < "$TMP")
Nprac=$(( TOTAL * 80 / 100 ))

# original
restore() {
    awk '{ gsub(/\001/, "\n"); print; print "" }'
}

# division
head -n "$Nprac" "$TMP" | restore > "$OUT/prac.txt"
tail -n +"$(( Nprac + 1 ))" "$TMP" | restore > "$OUT/test.txt"

rm -f "$TMP"

#results
echo "Paragraphs: $TOTAL | prac: $Nprac | test: $(( TOTAL - Nprac ))"

for f in prac test; do
    echo "$f.txt: $(wc -l < "$OUT/$f.txt") lines, $(wc -w < "$OUT/$f.txt") words"
done
