# Reproduce the whole study:  make all      (see README.md and steps/ for each step)
# Python runs from the venv when it exists (python3 -m venv .venv && .venv/bin/pip install -r requirements.txt)
PY := $(if $(wildcard .venv/bin/python),.venv/bin/python,python3)
R  := Rscript
# fixed timestamps in PDF files (matplotlib, cairo, pdfTeX), so re-runs give identical bytes
export SOURCE_DATE_EPOCH := 1795564800
export FORCE_SOURCE_DATE := 1

.PHONY: all screen curate refine-build import analysis figures paper site check snowball clean

all: screen curate import analysis figures paper site

screen:                     ## step 2: apply screening decisions to the raw Scopus exports
	$(PY) scripts/python/01_screen.py

curate:                     ## step 2b-c: Scopus -> OpenRefine table; replay the OpenRefine history (server must run)
	$(R) scripts/R/01b_to_refine.R
	$(R) scripts/R/01c_openrefine.R
	$(R) scripts/R/check_conversion.R

refine-build:               ## rebuild openrefine/operations.json (split, cluster, thesaurus, join) instead of replaying it
	$(R) scripts/R/01c_openrefine.R build

import:                     ## step 3: refined table -> WoS text -> bibliometrix data frame, match cited references
	$(R) scripts/R/02_import.R
	$(R) scripts/R/03_reference_matching.R

analysis:                   ## steps 4-6: overview, SYNTHESIS analyses, option comparison
	$(R) scripts/R/04_overview.R
	$(R) scripts/R/05_synthesis.R
	$(R) scripts/R/06_options.R

figures:                    ## steps 7-10: world map (website), data for the pgfplots templates, TikZ figures
	$(R) scripts/R/07_worldmap.R
	$(R) scripts/R/08_pgfplots_data.R
	$(R) scripts/R/session_info.R
	bash scripts/10_tikz_figures.sh

paper:                      ## step 11: compile the IEEE conference paper
	cd paper && pdflatex -interaction=nonstopmode main.tex >/dev/null && bibtex main >/dev/null \
	  && pdflatex -interaction=nonstopmode main.tex >/dev/null && pdflatex -interaction=nonstopmode main.tex >/dev/null \
	  && rm -f main.aux main.log main.out main.blg && echo "paper/main.pdf"

site:                       ## step 12: render the Quarto website into docs/ (GitHub Pages)
	quarto render

check:                      ## compare the key numbers with the published reference values
	$(PY) scripts/python/check_reference_values.py

snowball:                   ## planned: one Wohlin snowballing iteration in OpenAlex (needs OPENALEX_API_KEY)
	$(R) scripts/R/09_snowball_openalex.R

clean:
	rm -rf data/processed/* outputs/exports/* _freeze .quarto
