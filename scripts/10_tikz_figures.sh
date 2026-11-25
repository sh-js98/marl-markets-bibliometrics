#!/usr/bin/env bash
# Step 10 - Render the TikZ/pgfplots figures of the paper (workflow, thematic map, trend topics, RPYS,
# coupling map) as stand-alone PDF and PNG files for the website.
# Needs pdflatex (TeX Live or TinyTeX with tikz/pgfplots/standalone/mathptmx) and pdftoppm (poppler).
set -euo pipefail
cd "$(dirname "$0")/../paper/tikz"
OUT=../../outputs/figures
for f in workflow thematic_map trend_topics rpys coupling_map; do
  pdflatex -interaction=nonstopmode -halt-on-error -jobname="$f" "\def\figname{$f}\input{standalone.tex}" > /dev/null
  mv "$f.pdf" "$OUT/tikz_$f.pdf"
  pdftoppm -png -r 220 -singlefile "$OUT/tikz_$f.pdf" "$OUT/tikz_$f"
  rm -f "$f.aux" "$f.log"
  echo "tikz_$f.png"
done
