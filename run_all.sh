#!/usr/bin/env bash
# Same as `make all`, for systems without make (e.g. Git Bash on Windows).
# OpenRefine must be running for 01c_openrefine.R (see steps/03-data-preparation.md).
set -euo pipefail
cd "$(dirname "$0")"
export SOURCE_DATE_EPOCH=1795564800 FORCE_SOURCE_DATE=1   # fixed PDF timestamps
PY=python3; [ -x .venv/bin/python ] && PY=.venv/bin/python; [ -x .venv/Scripts/python ] && PY=.venv/Scripts/python
$PY scripts/python/01_screen.py
for s in 01b_to_refine 01c_openrefine check_conversion 02_import 03_reference_matching 04_overview 05_synthesis 06_options 07_worldmap 08_pgfplots_data session_info; do Rscript scripts/R/$s.R; done
bash scripts/10_tikz_figures.sh
$PY scripts/python/check_reference_values.py
quarto render
