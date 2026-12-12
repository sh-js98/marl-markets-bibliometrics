---
title: "Step 3 – Data curation and preparation"
---

![Low-level workflow of the curation (template-free TikZ drawing, `paper/tikz/workflow_curation.tex`).](../outputs/figures/tikz_workflow_curation.png)

## 3a Scopus/WoS → OpenRefine table – `scripts/R/01b_to_refine.R`

The conversion tools are in `scripts/R/lib/convert.R` (base R only):

| Function | From | To |
|---|---|---|
| `scopus_to_refine(files, out_tsv, sets)` | Scopus CSV exports | TSV, one row per document, one column per WoS tag |
| `wos_to_refine(files, out_tsv)` | WoS plaintext exports | the same TSV layout |
| `refine_to_wos(tsv, out_txt)` | TSV exported by OpenRefine | WoS field-tagged plaintext for `convert2df(dbsource = "wos", format = "plaintext")` |

* Multi-valued fields keep their values separated by `"; "` (AU, AF, CR, DE, ID) or `" | "` (C1, one address
  per author group, `[Surname, I; Surname, I] address`): the separators OpenRefine splits and joins on.
* Scopus authors `Pham H.X.` become `Pham, HX`; each Scopus reference becomes `AUTHOR I, YEAR, SOURCE, V, P, DOI`.
* A reference to a document of the corpus itself is written in the canonical WoS form `AU, PY, J9, V, P, DOI`
  (recognised by first author + year + title, or first author + year + first page when the reference has no
  title), so that local citations survive the conversion.
* Documents found by two queries become one row; `ZQ` lists the queries (Q0, Q0+Q1, ...).
* **Output:** `data/processed/corpus_for_refine.tsv` (140 rows, 30 columns).

**Check – `scripts/R/check_conversion.R`.** The same records imported directly (`dbsource = "scopus"`) and through
the tools (`dbsource = "wos"`), before cleaning: identical main information (documents, sources, growth, authors,
keywords, co-authorship, countries); fewer distinct reference strings (the WoS form has no titles); 95 instead of
92 local citations (references without a title). `outputs/tables/conversion_check.csv`. A round trip
WoS text → TSV → WoS text gives the same file byte for byte.

## 3b OpenRefine – `scripts/R/01c_openrefine.R`

OpenRefine 3.8 runs with its HTTP API (`./refine`, `http://127.0.0.1:3333`; `scripts/R/lib/openrefine.R` is a
small client). The script either **replays** `openrefine/operations.json` (default) or **rebuilds** it (`build`):

1. split DE, ID, AU, AF, C1 into one value per row;
2. trim and collapse spaces; keywords in lower case with a plain hyphen;
3. cluster DE and ID (fingerprint → 2-gram fingerprint → Levenshtein radius 1) and AF (fingerprint → Levenshtein
   radius 2); the most used value names each cluster; `config/openrefine_keep_apart.csv` blocks wrong merges
   (*e-learning* is not *q-learning*);
4. mass-edit DE and ID with `config/thesaurus.csv`; AU follows the AF clusters (abbreviated names alone would
   merge different people, e.g. *Li, J* and *Li, H*); cluster C1 (institution spellings);
5. join the cells again and export `data/processed/corpus_refined.tsv`.

| Field | Before | After |
|---|---|---|
| DE author keywords | 352 | 307 |
| ID Keywords Plus | 644 | 623 |
| AF / AU authors | 344 / 334 | 339 / 331 |
| C1 addresses | 278 | 270 |

The same history replayed in the OpenRefine interface (screenshots in `openrefine/screenshots/`):

::: {layout-ncol=2}
![Cluster and edit on DE (after the split, before lower-casing): key collision, fingerprint – 38 clusters.](../openrefine/screenshots/cluster_fingerprint_38.png)

![Nearest neighbour, Levenshtein radius 1 – 63 overlapping clusters, hence one method after the other.](../openrefine/screenshots/cluster_levenshtein_63.png)
:::

![The 30 operations of `operations.json` in Undo / Redo.](../openrefine/screenshots/history_30_steps.png){width=60%}

![The cleaned project after step 30: 140 rows.](../openrefine/screenshots/final_140_rows.png)

Every changed value is in `outputs/tables/openrefine_edits.csv`. **By hand:** create a project from
`corpus_for_refine.tsv` (TSV, no cell-type guessing), *Undo / Redo → Apply...*, paste `operations.json`,
*Export → Tab-separated value*, save as `data/processed/corpus_refined.tsv`.

## 3c Import – `scripts/R/02_import.R`

`refine_to_wos()` → `data/processed/corpus_refined.txt` → `convert2df(dbsource = "wos", format = "plaintext")`;
the query sets come from `ZQ`. **Output:** `data/processed/M.rds` (140 documents) and
`outputs/tables/corpus_sets.csv` (71 only Q0, 16 only Q1, 47 only Q2, 6 in two sets).

## 3d Reference matching – `scripts/R/03_reference_matching.R`

`applyReferenceMatching(M, threshold = 0.9)` merges the variants of a cited work (for WoS references: first author,
year, ISO 4 journal, volume, first page); the result replaces `CR` (the original is kept in `CR_original`).
Strings shorter than 25 characters are removed. **Result:** 4,661 → 3,528 distinct cited works
(`outputs/tables/reference_matching.csv`).

## Keyword thesaurus – `config/thesaurus.csv`

17 synonym groups (55 variants), applied to the data by OpenRefine and passed again to every keyword-based
analysis; generic terms in `config/remove_terms.txt` are removed.
