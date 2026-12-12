---
title: "Step 0 – Environments"
---

The pipeline uses R for the bibliometric analyses, Python for screening and figures, LaTeX for the paper
and Quarto for the website. All versions are pinned.

## R (bibliometrix)

| Item | Version |
|---|---|
| R | 4.3.3 |
| bibliometrix | 5.5.0 |
| igraph | 1.6.0 |
| full list (121 packages) | `renv.lock` |

```bash
Rscript scripts/R/00_install.R     # renv::restore() from renv.lock
```

`renv.lock` was written with `renv::snapshot(type = "explicit")` from the packages listed in `DESCRIPTION`.
In Positron or RStudio, open `marl-markets-bibliometrics.Rproj`: the `here` package then finds the
repository root, so every script runs from any working directory.

## Python (screening, figures)

Tested with Python 3.13 in a virtual environment:

```bash
python3 -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install -r requirements.txt    # pandas 3.0.5, numpy 2.5.3 (screening and checks)
```

Conda alternative with the same versions: `conda env create -f environment.yml && conda activate marl-biblio`.
The `Makefile` uses `.venv/bin/python` automatically when the virtual environment exists.

## LaTeX and Quarto

* LaTeX for the paper and the TikZ figures: TeX Live 2023 or TinyTeX
  (`install.packages("tinytex"); tinytex::install_tinytex()`, then
  `tinytex::tlmgr_install(c("ieeetran", "pgfplots", "standalone", "listings", "booktabs", "combelow"))`).
* `pdftoppm` (poppler-utils) converts the TikZ figures to PNG.
* Quarto 1.8 renders the website (bundled with Positron and recent RStudio).

## Reproducibility measures

* **Seeds.** `config/params.yml` sets `seed: 2026`. Every Louvain or k-means run in R is seeded with it.
  Figure labels are placed by a deterministic search in `08_pgfplots_data.R`, so the figures do not depend
  on machine speed.
* **OpenRefine.** The cleaning is the replayable history `openrefine/operations.json` (OpenRefine 3.8.7).
* **Relative paths.** R uses `here::here()`, Python uses the location of the script; nothing refers to a
  user directory.
* **Reference values.** `make check` compares 14 key numbers with `config/reference_values.csv`.
