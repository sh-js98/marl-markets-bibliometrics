---
title: "Step 1 – Search (manual)"
---

The search is the only manual step, because Scopus and Web of Science are licensed databases.
Everything needed to repeat it is in `data/search/`.

## Vocabulary and concept blocks

Terms were taken from controlled vocabularies, then completed with synonyms found in the keywords of the
seed papers:

* **ACM CCS 2012**: Multi-agent systems; Agent / discrete models; Multi-agent reinforcement learning;
  Reasoning about belief and knowledge.
* **IEEE Thesaurus**: Multi-agent systems; Reinforcement learning; Stock markets.
* **STW Thesaurus for Economics**: Stock market; Electronic trading; Restraints of competition.
* **JEL codes**: C63, C73, D43, D83, D91, G14, G17, L13.

| Block | Concept | Main terms |
|---|---|---|
| A | Agents | multi-agent\*, agent-based, trading agent\*, learning agent\*, cognitive agent\* |
| B | Learning | reinforcement learning, MARL, Q-learning, policy gradient\*, actor-critic, multi-armed bandit\*, fictitious play |
| C | Market | financial / stock market\*, market making, limit order book\*, algorithmic / high-frequency trading, liquidity provi\*, dealer market\*, market microstructure |
| D1 | Collusion | collu\*, cartel\*, supra-competitive, market / price manipulation, spoofing |
| D2 | Cognition | theory of mind, opponent model\*, belief model\*, recursive reasoning, level-k, trust, reputation, bounded rationality, behavio\*ral finance |
| E | Exclusion (titles) | electricity, energy, power market\*, power system\*, smart grid\*, microgrid\* |

Within a block terms are joined with OR, and blocks are joined with AND.

## Query versions and reference counts

All searches were run on **10 November 2026**, limited to 2015–2024, articles, conference papers and
reviews, in English.

| Version | Database | Query | Records | Seeds | Decision |
|---|---|---|---:|---|---|
| v1 | Scopus | A AND C | 1,115 | | too broad |
| v2 | Scopus | A AND B AND C | 225 | | energy-market noise |
| **v3** | Scopus | **Q0** = A AND B AND C AND NOT E | **210** | 6/6 | accepted (E removed 15) |
| **v4** | Scopus | **Q1** = (A OR B) AND C AND D1 AND NOT E | **28** | 2/2 | accepted |
| **v5** | Scopus | **Q2** = A AND C AND D2 AND NOT E | **77** | | accepted |
| v6a–c | Web of Science | Q0 / Q1 / Q2 | 130 / 24 / 67 | | cross-check, not merged |

The exact text of each query is in `data/search/queries/` (one file per version). Example, Q0 as run in Scopus:

```
TITLE-ABS-KEY ( "multi-agent*" OR multiagent* OR "multi agent*" OR "agent-based" OR "agent based"
  OR "trading agent*" OR "learning agent*" OR "autonomous agent*" OR "artificial agent*" OR "cognitive agent*" )
AND TITLE-ABS-KEY ( "reinforcement learning" OR marl OR "q-learning" OR "deep q-network*" OR "policy gradient*"
  OR "actor-critic" OR "proximal policy optimi*" OR maddpg OR "multi-armed bandit*" OR "fictitious play" OR "self-play" )
AND TITLE-ABS-KEY ( "financial market*" OR "stock market*" OR ... OR "stock trading" )
AND PUBYEAR > 2014 AND PUBYEAR < 2025 AND DOCTYPE ( ar OR cp OR re ) AND LANGUAGE ( english )
AND NOT TITLE ( electricity OR energy OR "power market*" OR "power system*" OR "smart grid*" OR microgrid* )
```

## Validation: seed-paper recall

Six papers known to be relevant (`data/search/seed_papers.csv`) were searched with
`scopus_check1_seed_recall.txt`, `scopus_check2_seed_recall.txt` and `scopus_check3_sixth_seed.txt`
(the query AND the seed titles). Q0 retrieved 6 of 6, Q1 retrieved both collusion seeds.

## Export

Each accepted Scopus query was exported as CSV with all information, including references
(see `data/README.md`), and saved as `data/raw/scopus_Q0.csv`, `scopus_Q1.csv`, `scopus_Q2.csv`.
Web of Science was used only through *Analyze results* (`data/search/wos_Q*_refine.xlsx`) to cross-check
the distribution by year, category and country; its records were not merged, so that every document in the
corpus passed the same screening.
