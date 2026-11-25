# Data

## `raw/` – the Scopus exports (not in the repository)

Scopus records are licensed by Elsevier and may not be redistributed, so `data/raw/` is listed in
`.gitignore`. To reproduce the study, export the three queries yourself and save them as:

| File | Query | Records on 10 Nov 2026 |
|---|---|---|
| `data/raw/scopus_Q0.csv` | `search/queries/scopus_v3_Q0_core.txt` | 210 |
| `data/raw/scopus_Q1.csv` | `search/queries/scopus_v4_Q1_collusion.txt` | 28 |
| `data/raw/scopus_Q2.csv` | `search/queries/scopus_v5_Q2_cognition.txt` | 77 |

Export settings in Scopus: *Advanced document search* → paste the query → *Export* → **CSV**, select
**all information** (Citation information, Bibliographical information, Abstract & keywords, Funding details,
Other information, **including References**). Cited references are required by the co-citation, coupling,
historiograph and RPYS analyses.

Scopus content changes over time (new records, corrected metadata, citation counts). If the counts differ
from the table above, `scripts/python/01_screen.py` still applies the recorded decisions by EID and reports
the records that are missing from the new export. The reference counts let you judge the difference.

## `search/`

| File | Content |
|---|---|
| `queries/*.txt` | exact text of every query version, ready to paste (Scopus v1–v5, seed checks, WoS v6a–c) |
| `search_log.csv` | version, database, date, number of records, seed recall, decision |
| `seed_papers.csv` | the six known-relevant papers used to test recall |
| `wos_Q*_refine.xlsx` | Web of Science *Analyze results* exports (years, categories, countries, sources) used as a cross-check |

## `screening/`

| File | Content |
|---|---|
| `screening_decisions.csv` | one row per exported record: query, position in the export, EID, DOI, year, title, source, first-pass code, final code, keep/drop, note |
| `codebook.csv` | definition of every screening code (K-* keep, E* drop, U unsure) |

## `processed/` (generated, not committed)

`scopus_Q*_kept.csv` (from step 2) and `M.rds`, the bibliometrix data frame of the 140 documents
(from step 3).
