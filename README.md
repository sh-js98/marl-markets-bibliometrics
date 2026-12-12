# Learning, Colluding and Thinking Agents in Financial Markets: a science-mapping study (2015–2024)

Supplementary material for the bibliographic investigation of the *Research Methodology* course
(MSc in Artificial Intelligence and Distributed Computing, West University of Timișoara).

**Website with the findings:** <https://sh-js98.github.io/marl-markets-bibliometrics/>
**Paper (IEEE conference format):** [`paper/main.pdf`](paper/main.pdf)

The study maps the literature on multi-agent and reinforcement-learning (RL) agents in financial markets,
emergent collusion between market-making agents, and trading agents with Theory of Mind (ToM) and trust.
A Scopus corpus of **140 screened documents** is analysed with **bibliometrix 5.5.0** (R): keyword co-occurrence,
thematic map and thematic evolution, factorial analysis, reference publication year spectroscopy (RPYS),
co-citation, historiograph, bibliographic coupling and collaboration networks. The analyses end with a reading
base of documents, cited works and venues for the next research step.

## Repository layout

```
config/            analysis parameters, keyword thesaurus, reference values used by `make check`
data/
  raw/             the Scopus CSV exports (licensed, NOT in the repository; see data/README.md)
  search/          exact queries of every search version, search log with counts, seed papers, WoS cross-check
  screening/       title/abstract screening decision for every exported record + the codebook
  processed/       intermediate data built by the scripts (not committed)
scripts/
  python/          01 screening, check of reference values
  R/               00 install, 01b-01c curation (conversion tools, OpenRefine), 02 import, 03 reference matching,
                   04 overview, 05 synthesis, 06 options, 07 world map, 08 pgfplots data, 09 snowballing (planned)
  R/lib/           convert.R (Scopus/WoS <-> OpenRefine table -> WoS text), openrefine.R (OpenRefine API client)
  10_tikz_figures.sh
outputs/
  tables/          aggregated tables (main information, PRISMA counts, option comparisons, ...)
  exports/         every bibliometrix result as CSV (network nodes and edges, thematic clusters, ...)
  figures/         the figures of the paper and the website (PDF + PNG)
  pgfplots/        data files of the pgfplots figures (written by scripts/R/08_pgfplots_data.R)
openrefine/        operations.json: the OpenRefine cleaning history (replayable); screenshots/ of the replay
paper/             LaTeX source of the paper (IEEEtran); figure templates in paper/tikz/templates/, figures in paper/tikz/
steps/             one Markdown file per step, with the detailed description of what each script does
site/              Quarto pages of the website
docs/              the rendered website (served by GitHub Pages)
```

## Reproduce the results

| Step | What | Script | Description |
|---|---|---|---|
| 0 | Environments | `scripts/R/00_install.R`, `requirements.txt` | [steps/00-environment.md](steps/00-environment.md) |
| 1 | Search Scopus, export | – (manual, queries in `data/search/queries/`) | [steps/01-search.md](steps/01-search.md) |
| 2 | Apply the screening decisions | `scripts/python/01_screen.py` | [steps/02-screening.md](steps/02-screening.md) |
| 3 | Convert, clean in OpenRefine, import, match references | `01b_to_refine.R`, `01c_openrefine.R`, `02_import.R`, `03_reference_matching.R` | [steps/03-data-preparation.md](steps/03-data-preparation.md) |
| 4 | Descriptive overview | `scripts/R/04_overview.R` | [steps/04-overview.md](steps/04-overview.md) |
| 5 | SYNTHESIS analyses | `scripts/R/05_synthesis.R` | [steps/05-synthesis.md](steps/05-synthesis.md) |
| 6 | Option comparison | `scripts/R/06_options.R` | [steps/06-options.md](steps/06-options.md) |
| 7 | Figures (pgfplots templates) | `08_pgfplots_data.R`, `10_tikz_figures.sh` (+ `07_worldmap.R` for the website) | [steps/07-figures.md](steps/07-figures.md) |
| 8 | Paper and website | `make paper`, `quarto render` | [steps/08-paper-and-website.md](steps/08-paper-and-website.md) |

Quick start (Linux/macOS; on Windows use Git Bash and `run_all.sh`):

```bash
git clone https://github.com/sh-js98/marl-markets-bibliometrics.git && cd marl-markets-bibliometrics
Rscript scripts/R/00_install.R                      # R packages at the versions of renv.lock
python3 -m venv .venv && .venv/bin/pip install -r requirements.txt
# put the three Scopus exports in data/raw/ (see data/README.md), start OpenRefine 3.8 (./refine), then
make all                                            # or: bash run_all.sh
make check                                          # compares the results with the published values
```

The whole pipeline runs in about two minutes. Every random step (Louvain community detection, k-means,
label placement) is seeded, so a re-run gives byte-identical tables and figures.

## Software

R 4.3.3 with bibliometrix 5.5.0 (full list with versions in `renv.lock`), Python 3.13 (versions in
`requirements.txt`, conda alternative in `environment.yml`), Quarto 1.8, TeX Live 2023 or TinyTeX.

## Data and licences

The Scopus records are licensed by Elsevier and are not redistributed. The repository contains everything
needed to retrieve them again (exact queries, search date, reference counts, the EID of every screened record)
and every derived, aggregated result. Code: MIT licence. Text and figures: CC BY 4.0.

## How to cite

Jedarisefidgari, S. (2026). *Learning, colluding and thinking agents in financial markets: a science-mapping
study of the literature, 2015–2024.* Research Methodology course project, West University of Timișoara.
See `CITATION.cff`.
