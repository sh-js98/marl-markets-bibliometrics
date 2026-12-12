---
title: "Step 6 – Exploring the options"
---

**Script:** `scripts/R/06_options.R`  ·  **Output:** `outputs/tables/options_networks.csv`, `options_thematic_map.csv`, `options_thematic_evolution.csv`

biblioshiny offers many options for each analysis (field, normalisation, clustering algorithm, thresholds,
time slices). Instead of choosing them by eye in the interface, the script runs a grid and records the result,
so the choice in `config/params.yml` can be justified and checked.

| Analysis | Options compared | Finding | Kept |
|---|---|---|---|
| Keyword co-occurrence | field DE / ID × normalisation association, Salton, inclusion, Jaccard × clustering Louvain, Walktrap, Leiden | Author keywords give four separated communities (modularity 0.316); Keywords Plus give generic ones (≤ 0.098). The normalisation changes only the layout: communities and modularity are identical for all four. | DE, association, Louvain |
| Reference co-citation | association / Salton × Louvain / Walktrap | Louvain 2 schools (0.170); Walktrap splits into 4 less separated groups (0.104) | Louvain |
| Thematic map | field DE / ID × min. frequency 3 / 5 | ID themes are indexing terms (*decision making*, *financial data processing*); DE gives 10 interpretable themes, identical for 3 and 5 | DE, 3 |
| Thematic evolution | cuts 2020+2022, 2019+2022, 2021 | 2020+2022: 52/37/51 documents, 4/5/4 themes. 2019+2022: 40/49/51 documents and 6 fragmented themes in the later periods. 2021 alone hides the post-2022 change. | 2020, 2022 |

```bash
Rscript scripts/R/06_options.R     # about 40 seconds
```
