#!/usr/bin/env bash
# Step 10 - Render every TikZ/pgfplots figure of the paper (paper/tikz/fig_*.tex and workflow_*.tex) as a
# stand-alone PDF and PNG for the website. The figures read outputs/pgfplots/ (scripts/R/08_pgfplots_data.R).
# Needs pdflatex (TeX Live or TinyTeX with tikz/pgfplots/pgfplotstable/standalone/mathptmx) and pdftoppm (poppler).
set -euo pipefail
cd "$(dirname "$0")/../paper"
OUT=../outputs/figures
for t in tikz/fig_*.tex tikz/workflow_*.tex; do
  f=$(basename "$t" .tex)
  pdflatex -interaction=nonstopmode -halt-on-error -jobname="$f" "\def\figname{$f}\input{tikz/standalone.tex}" > /dev/null
  mv "$f.pdf" "$OUT/tikz_$f.pdf"
  pdftoppm -png -r 200 -singlefile "$OUT/tikz_$f.pdf" "$OUT/tikz_$f"
  rm -f "$f.aux" "$f.log"
  echo "tikz_$f.png"
done
