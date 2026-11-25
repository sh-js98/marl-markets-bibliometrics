# Reproduce the whole study:  make all      (see README.md and steps/ for each step)
# Python runs from the venv when it exists (python3 -m venv .venv && .venv/bin/pip install -r requirements.txt)
PY := $(if $(wildcard .venv/bin/python),.venv/bin/python,python3)
R  := Rscript
# fixed timestamps in PDF files (matplotlib, cairo, pdfTeX), so re-runs give identical bytes
export SOURCE_DATE_EPOCH := 1795564800
export FORCE_SOURCE_DATE := 1

.PHONY: all screen import analysis figures paper site check clean

all: screen import analysis figures paper site

screen:                     ## step 2: apply screening decisions to the raw Scopus exports
	$(PY) scripts/python/01_screen.py

import:                     ## step 3: build the bibliometrix data frame, match cited references
	$(R) scripts/R/02_import.R
	$(R) scripts/R/03_reference_matching.R

analysis:                   ## steps 4-6: overview, SYNTHESIS analyses, option comparison
	$(R) scripts/R/04_overview.R
	$(R) scripts/R/05_synthesis.R
	$(R) scripts/R/06_options.R

figures:                    ## steps 7-10: world map, Python figures, pgfplots data, TikZ figures
	$(R) scripts/R/07_worldmap.R
	$(PY) scripts/python/08_figures.py
	$(PY) scripts/python/09_pgfplots_data.py
	bash scripts/10_tikz_figures.sh

paper:                      ## step 11: compile the IEEE conference paper
	cd paper && pdflatex -interaction=nonstopmode main.tex >/dev/null && bibtex main >/dev/null \
	  && pdflatex -interaction=nonstopmode main.tex >/dev/null && pdflatex -interaction=nonstopmode main.tex >/dev/null \
	  && rm -f main.aux main.log main.out main.blg && echo "paper/main.pdf"

site:                       ## step 12: render the Quarto website into docs/ (GitHub Pages)
	quarto render

check:                      ## compare the key numbers with the published reference values
	$(PY) scripts/python/check_reference_values.py

clean:
	rm -rf data/processed/* outputs/exports/* _freeze .quarto
