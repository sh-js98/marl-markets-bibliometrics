---
title: "Step 2 – Screening"
---

**Script:** `scripts/python/01_screen.py`  ·  **Input:** `data/raw/scopus_Q*.csv`, `data/screening/screening_decisions.csv`
·  **Output:** `data/processed/scopus_Q*_kept.csv`, `outputs/tables/prisma_counts.csv`, `outputs/tables/screening_by_code.csv`

## Criteria

Titles and abstracts were screened against three inclusion rules and three exclusion rules:

* **I1** the setting is a financial market;
* **I2** several interacting agents, or one learning agent inside an agent-based market;
* **I3** the agents learn or adapt, or reason about other agents (ToM, belief, trust).

* **E1** not a financial market (energy, carbon, IoT, housing, ...);
* **E2** a single trading agent on price data, with no other agents modelled;
* **E3** not about trading agents (general AI, methodology, other domain, human-only study).

Each record received a code (`data/screening/codebook.csv`): eight *keep* codes describe why a record is in
(K-SIM learning agents in a simulated market, K-MM multi-agent market making, K-MAS cooperating learning
agents, K-COL collusion or manipulation, K-BEH behavioural ABM, K-NET networks and trust, K-ToM reasoning
about other traders, K-COG cognitive modelling), and the drop codes give the exclusion rule. Records marked
*U* (unsure) in the first pass were resolved in a second pass with the rule "keep if related to MARL or to
cognitive financial agents"; the reason is recorded in the `note` column.

## What the script does

1. Reads each raw export with the same encoding Scopus uses (UTF-8 with BOM).
2. Joins the recorded decisions **by EID**, so a re-export in a different order still works; records that are
   no longer in Scopus are reported.
3. Writes the kept records with the original columns, so bibliometrix reads them as a normal Scopus export.
4. Computes the numbers of the PRISMA 2020 flow diagram.

```bash
python scripts/python/01_screen.py
```

## Result (PRISMA 2020 flow)

| Stage | Records |
|---|---:|
| Identified in Scopus (Q0 210 + Q1 28 + Q2 77) | 315 |
| Identified in Web of Science (cross-check only) | 221 |
| Duplicates removed (same EID in two queries) | 12 |
| Screened on title and abstract | 303 |
| Excluded: E1 not a financial market | 13 |
| Excluded: E2 single agent | 118 |
| Excluded: E3 not about trading agents | 31 |
| Retained after screening | 141 |
| Duplicate removed at import (same title, two EIDs) | 1 |
| **Included in the bibliometric analysis** | **140** |

Full-text retrieval does not apply: bibliometric analysis uses the metadata and cited references only.
