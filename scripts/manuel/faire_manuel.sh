#!/bin/bash
# Refait docs/Arpege-manuel.pdf : données et captures tirées de l'app, mise en page HTML, PDF par Chrome.
#   bash scripts/manuel/faire_manuel.sh        (demande ffmpeg, python3 et Google Chrome)
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
W="$ROOT/build/manuel"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
VERSION="$(sed -n 's/^VERSION="\(.*\)"/\1/p' "$ROOT/build_app.sh")"
mkdir -p "$W/src" "$W/home"

if [ "${1:-}" != "--mise-en-page" ]; then
    echo "▸ données et captures"
    cp "$ROOT"/Sources/Arpege/*.swift "$W/src/"
    rm -f "$W/src/App.swift"
    cp "$HERE/donnees.swift" "$W/src/main.swift"
    sed -i '' 's/private var panel/var panel/' "$W/src/LibraryPicker.swift"
    swiftc -Onone -target "$(uname -m)-apple-macosx12.3" "$W"/src/*.swift -o "$W/donnees"
    # Un dossier personnel à part : les motifs de l'utilisateur ne sont ni lus ni touchés.
    CFFIXED_USER_HOME="$W/home" "$W/donnees" "$W"
    # Négatif noir et blanc, pour l'impression ; la grille (déjà claire), le piano et les cadrans gardent leurs vraies teintes.
    neg() { ffmpeg -loglevel error -y -i "$W/$1.png" -vf "format=gray,split=4[a][b][c][d];[a]negate,eq=contrast=1.15[n];[b]crop=$2[p];[c]crop=480:154:2050:166[v];[d]crop=$4[g];[n][p]overlay=$3[q];[q][g]overlay=$5[s];[s][v]overlay=2050:166" "$W/$1-nb.png"; }
    neg ecran 1964:164:28:1970 28:1970 1964:888:28:540 28:540
    neg accord 1964:164:28:1490 28:1490 1964:408:28:540 28:540
    ffmpeg -loglevel error -y -i "$W/biblio.png" -vf "format=gray,negate,eq=contrast=1.15" "$W/biblio-nb.png"
fi

echo "▸ mise en page"
python3 "$HERE/manuel.py" "$W" "$VERSION"
C=("$CHROME" --headless=new --disable-gpu --no-first-run --user-data-dir="$W/chrome" --virtual-time-budget=4000)
"${C[@]}" --dump-dom "file://$W/manuel.html" 2>/dev/null | grep -o 'data-trop="[^"]*"' || { echo "contrôle des pages impossible"; exit 1; }
"${C[@]}" --no-pdf-header-footer --print-to-pdf="$ROOT/docs/Arpege-manuel.pdf" "file://$W/manuel.html" 2>/dev/null
ls -lh "$ROOT/docs/Arpege-manuel.pdf"
