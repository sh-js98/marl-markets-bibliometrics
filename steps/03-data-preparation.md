---
title: "Step 3 – Data preparation"
---

## 3a Import and merge – `scripts/R/02_import.R`

* `convert2df(..., dbsource = "scopus", format = "csv")` for each of the three kept files.
* The three data frames are merged on their common fields, and a `SETS` field records the queries that found
  each document (Q0, Q1, Q2 or a combination).
* Duplicates are removed by Scopus identifier (`UT`) and then by normalised title.
* **Output:** `data/processed/M.rds` (140 documents) and `outputs/tables/corpus_sets.csv`
  (71 only Q0, 16 only Q1, 47 only Q2, 6 in two sets).

## 3b Reference matching – `scripts/R/03_reference_matching.R`

The same cited work appears under many spellings (Gode and Sunder 1993 had 10 variants, Fama 1970 had 11).
Without matching, co-citation counts are split across variants.

* `applyReferenceMatching(M, threshold = 0.9)` clusters the variants; the normalised reference list replaces
  the `CR` field (the original is kept in `CR_original`).
* Reference strings shorter than 25 characters are removed (broken records such as `ENERGY, (2015)`).
* **Result:** 4,938 → 4,132 distinct cited works (`outputs/tables/reference_matching.csv`); the 40 most cited
  works with their number of variants are in `outputs/tables/top_cited_refs_matched.csv`.

## Keyword thesaurus – `config/thesaurus.csv`

Author keywords are merged through 17 synonym groups before every keyword-based analysis (co-occurrence,
thematic map and evolution, MCA, trend topics). For example *MARL*, *multiagent reinforcement learning* and
*multi-agent deep reinforcement learning* become **multi-agent reinforcement learning**; seven spellings of
agent-based model become one term. Generic terms in `config/remove_terms.txt` (*commerce*, *investments*,
*finance*, ...) are removed. The R scripts convert the CSV into the `synonyms` argument of bibliometrix;
the three-field plot in Python reads the same file.
