---
title: "Step 5 – SYNTHESIS analyses"
---

**Script:** `scripts/R/05_synthesis.R`  ·  **Parameters:** `config/params.yml`  ·  **Output:** `outputs/exports/*.csv`

The script runs the analyses of the *SYNTHESIS* menu of biblioshiny, plus the trend topics and RPYS, without
the graphical interface. Each result is saved as plain CSV, so the figures can be redrawn and the numbers
checked without running R again. Network results are exported as two tables:
`<name>_nodes.csv` (term, degree, Louvain community, layout coordinates, betweenness, PageRank) and
`<name>_edges.csv` (from, to, weight).

| # | Analysis (biblioshiny menu) | bibliometrix call | Kept options | Exports | Research question |
|---|---|---|---|---|---|
| 1 | Co-occurrence network (Conceptual) | `biblioNetwork(analysis = "co-occurrences", network = "author_keywords")`, `networkPlot` | 50 nodes, association strength, Louvain | `cooc_nodes/edges` | RQ1 |
| 2 | Thematic map (Conceptual) | `thematicMap(field = "DE")` | 250 terms, min. frequency 3, Louvain | `thematic_clusters`, `thematic_words`, `thematic_docs` | RQ1 |
| 3 | Thematic evolution (Conceptual) | `thematicEvolution(field = "DE")` | cuts 2020 and 2022, min. frequency 2 | `te_nodes`, `te_edges`, `te_tm1..3` | RQ2 |
| 4 | Factorial analysis (Conceptual) | `conceptualStructure(method = "MCA")` | author keywords, min. degree 5, automatic k | `mca_terms` | RQ1 |
| 5 | Trend topics | `fieldByYear(field = "DE")` | min. frequency 3, 4 items per year | `trend_topics` | RQ2 |
| 6 | RPYS | `rpys` | 1950–2024 | `rpys`, `rpys_refs` | RQ3 |
| 7 | Co-citation (Intellectual) | `biblioNetwork(analysis = "co-citation")` on references and on sources (`metaTagExtraction(Field = "CR_SO")`) | 40 references, 30 sources, association, Louvain | `cocit_refs_*`, `cocit_sources_*` | RQ3 |
| 8 | Historiograph (Intellectual) | `histNetwork(min.citations = 1)` | | `hist_data`, `hist_links` | RQ3, RQ5 |
| 9 | Collaboration (Social) | `biblioNetwork(analysis = "collaboration")` on authors and countries (`AU_CO`) | 50 authors, 30 countries | `collab_authors_*`, `collab_countries_*`, `country_docs`, `country_matrix` | RQ4 |
| 10 | Coupling map (Clustering) | `couplingMap(analysis = "documents", field = "CR")` | 250 documents, min. frequency 3, local impact | `coupling_clusters`, `coupling_docs` | RQ4, RQ5 |

`outputs/tables/network_summary.csv` gives the size, number of communities and modularity of each network.

```bash
Rscript scripts/R/05_synthesis.R     # about 25 seconds
```

`outputs/exports/M.csv` (per-document fields, including the cited references) is needed by the Python
figures. It is derived from the licensed records and is therefore not committed.
