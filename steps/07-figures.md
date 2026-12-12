---
title: "Step 7 – Figures: pgfplots/TikZ templates"
---

Every figure of the paper is drawn by LaTeX. R writes the data; eight templates draw them; no figure is exported
with `tikzDevice`.

1. `scripts/R/08_pgfplots_data.R` writes `outputs/pgfplots/<figure>.dat` (tab-separated, one column per variable)
   and `<figure>_meta.tex` (medians, axis limits, ticks as `\pgfkeys` values). R also computes what pgfplots cannot:
   network layouts (from bibliometrix), the boxes and bands of the alluvial diagrams, and label positions that
   avoid overlaps (a greedy search over eight positions around each point).
2. `paper/tikz/templates/*.tex` – one template per class of graphical representation:

| Template | Class | Figures |
|---|---|---|
| `hbar` | ranked horizontal bars, optional 2-part stack | sources, countries (SCP/MCP), keywords |
| `twopanel` | two yearly series on one axis, labelled peaks | annual production, RPYS |
| `quadrant` | bubble map split at the medians | thematic map, coupling map |
| `rangedot` | quartile range and median per item | trend topics |
| `scatterlabel` | labelled 2-D map coloured by cluster | MCA |
| `flows` | alluvial columns and bands | thematic evolution, three-field plot |
| `network` | nodes, straight edges or arrows, labels; optional year axis | co-occurrence, co-citation, collaboration, historiograph |
| `prisma` | PRISMA 2020 flow diagram | PRISMA |

3. `paper/tikz/fig_*.tex` – one figure = one template call with its own labels and sizes, e.g.
   `\QuadrantPlot[xlabel={...}, tr={Motor themes}]{thematic}`. The workflows (`workflow_*.tex`) are drawn directly in TikZ.
4. `scripts/10_tikz_figures.sh` renders every figure as a stand-alone PDF/PNG (`outputs/figures/tikz_*`) for the website.

Labels that come from reading the documents (coupling-front names, RPYS peaks) are in `config/figure_labels.yml`.

```bash
Rscript scripts/R/08_pgfplots_data.R
bash scripts/10_tikz_figures.sh
```
