---
title: "Step 4 – Descriptive overview"
---

**Script:** `scripts/R/04_overview.R` (the *Overview* and *Sources/Authors/Documents* tabs of biblioshiny)

| Function | Output | Content |
|---|---|---|
| `biblioAnalysis`, `summary` | `main_info.csv` | timespan, sources, documents, growth, citations, authors, collaboration |
| | `annual_production.csv`, `top_sources.csv` | documents per year, most relevant sources |
| `histNetwork(min.citations = 0)` | `local_cited_docs.csv` | local (LCS) and global (GCS) citations of every document |
| `citations(field = "article")` | `top_cited_refs.csv` | most cited references |
| `bradford` | `bradford.csv` | Bradford zones of the sources |

All files are in `outputs/tables/`. Main values: 140 documents from 91 sources, 2015–2024, annual growth
12.56 %, 12.19 citations per document, 4,132 cited references, 334 authors, 3.09 co-authors per document,
17.14 % international co-authorship.
