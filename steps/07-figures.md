---
title: "Step 7 – Figures"
---

bibliometrix draws most of its results with `networkPlot()` (igraph) or ggplot2. In a script without a
screen `networkPlot()` draws nothing, and the ggplot output carries the bibliometrix logo. The figures are
therefore redrawn from the exported CSV files, with the same layout coordinates and communities.

| Script | Figures (`outputs/figures/`) | Source data |
|---|---|---|
| `scripts/R/07_worldmap.R` | `fig_worldmap` – countries' production and co-authorship links (ggplot2 + maps) | `country_docs.csv`, `country_matrix.csv` |
| `scripts/python/08_figures.py` | `fig_cooc`, `fig_cocit`, `fig_collab` (networks), `fig_te` (thematic-evolution alluvial), `fig_mca`, `fig_hist` (historiograph), `fig_threefield` | `outputs/exports/*.csv` |
| `scripts/python/09_pgfplots_data.py` | `outputs/pgfplots/*.dat` for the thematic map, trend topics, RPYS and coupling map | `thematic_clusters`, `trend_topics`, `rpys`, `coupling_clusters` |
| `scripts/10_tikz_figures.sh` | `tikz_workflow`, `tikz_thematic_map`, `tikz_trend_topics`, `tikz_rpys`, `tikz_coupling_map` (PDF + PNG, for the website) | `paper/tikz/*.tex` |

Design choices:

* one categorical palette (8 colours, checked for contrast and colour-vision deficiency) for all communities;
* RPYS uses two stacked panels instead of a second y-axis;
* bubble areas are proportional to frequency; map lines in the thematic map are the medians;
* the coupling fronts are named after reading their documents (`coupling_docs.csv`), because bibliometrix
  labels them only with frequent keywords (names in `09_pgfplots_data.py`).

```bash
Rscript scripts/R/07_worldmap.R
python scripts/python/08_figures.py
python scripts/python/09_pgfplots_data.py
bash scripts/10_tikz_figures.sh
```
