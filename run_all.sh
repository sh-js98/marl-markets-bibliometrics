#!/usr/bin/env bash
# Same as `make all`, for systems without make (e.g. Git Bash on Windows).
set -euo pipefail
cd "$(dirname "$0")"
export SOURCE_DATE_EPOCH=1795564800 FORCE_SOURCE_DATE=1   # fixed PDF timestamps
PY=python3; [ -x .venv/bin/python ] && PY=.venv/bin/python; [ -x .venv/Scripts/python ] && PY=.venv/Scripts/python
$PY scripts/python/01_screen.py
for s in 02_import 03_reference_matching 04_overview 05_synthesis 06_options 07_worldmap; do Rscript scripts/R/$s.R; done
$PY scripts/python/08_figures.py
$PY scripts/python/09_pgfplots_data.py
bash scripts/10_tikz_figures.sh
$PY scripts/python/check_reference_values.py
quarto render
