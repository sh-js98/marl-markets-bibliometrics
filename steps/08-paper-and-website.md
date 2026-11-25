---
title: "Step 8 – Paper and website"
---

## Paper (IEEE conference format)

`paper/main.tex` uses the `IEEEtran` class. Figures are read from `outputs/figures/` (`\graphicspath`) and
pgfplots data from `outputs/pgfplots/`, so the paper always shows the current results. The TikZ and pgfplots
figures are in `paper/tikz/` and are shared with the stand-alone build used for the website.

```bash
make paper        # pdflatex + bibtex + pdflatex x2  ->  paper/main.pdf
```

For Overleaf, upload `paper/` together with `outputs/figures/` and `outputs/pgfplots/`, keeping the
folder structure.

## Website (Quarto)

The website is a Quarto project (`_quarto.yml` at the repository root). It renders the pages in `site/`
and these step descriptions. Tables are built at render time from `outputs/tables/` and
`outputs/exports/` with `knitr::kable`, so they always match the data.

```bash
quarto preview    # local preview
quarto render     # writes the site to docs/
```

### Publishing on GitHub Pages

*Option A, the `docs/` folder (used here).* Commit `docs/`, then on GitHub: *Settings → Pages → Build and
deployment → Deploy from a branch → `main` / `/docs`*.

*Option B, the `gh-pages` branch.* `quarto publish gh-pages` renders the site and pushes it to a
`gh-pages` branch (Positron and RStudio offer the same command from the Quarto menu).

Other formats can be produced from the same sources, for example a PDF of a page
(`quarto render site/methodology.qmd --to pdf`, needs LaTeX) or slides (`format: revealjs`).
