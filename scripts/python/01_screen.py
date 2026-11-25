"""Step 2 - Apply the recorded title/abstract screening decisions to the raw Scopus exports.

Inputs
  data/raw/scopus_Q0.csv, scopus_Q1.csv, scopus_Q2.csv   (Scopus CSV exports, all fields; not in the repo)
  data/screening/screening_decisions.csv                  (one row per exported record, in export order)

Outputs
  data/processed/scopus_Q{0,1,2}_kept.csv     the kept records, same columns and encoding as the export
  outputs/tables/prisma_counts.csv            the numbers of the PRISMA 2020 flow diagram
  outputs/tables/screening_by_code.csv        records per screening code and query

Run from the repository root:  python scripts/python/01_screen.py
"""
from pathlib import Path
import sys
import pandas as pd

ROOT = Path(__file__).resolve().parents[2]
RAW, PROC, TAB = ROOT / "data/raw", ROOT / "data/processed", ROOT / "outputs/tables"
PROC.mkdir(parents=True, exist_ok=True); TAB.mkdir(parents=True, exist_ok=True)

QUERIES = ["Q0", "Q1", "Q2"]
dec = pd.read_csv(ROOT / "data/screening/screening_decisions.csv", dtype=str, keep_default_na=False)

kept_all = []
for q in QUERIES:
    f = RAW / f"scopus_{q}.csv"
    if not f.exists():
        sys.exit(f"Missing {f}. Export the query {q} from Scopus (see data/search/queries.md) and save it there.")
    raw = pd.read_csv(f, dtype=str, keep_default_na=False, encoding="utf-8-sig")
    d = dec[dec["query"] == q].sort_values("row", key=lambda s: s.astype(int))
    # The decisions are stored with the EID of each record; check that the export is the same record set.
    missing = set(d.EID) - set(raw.EID)
    if missing:
        print(f"WARNING {q}: {len(missing)} screened records are not in this export "
              "(Scopus content changes over time; see the reference counts in data/search/search_log.csv)")
    keep_ids = set(d.loc[d.decision == "keep", "EID"])
    kept = raw[raw.EID.isin(keep_ids)]
    kept.to_csv(PROC / f"scopus_{q}_kept.csv", index=False, encoding="utf-8-sig")
    kept_all.append(kept.assign(query=q))
    print(f"{q}: exported {len(raw):4d}  screened {len(d):4d}  kept {len(kept):4d}")

# ---------- PRISMA 2020 flow numbers
n_ident = {q: int((dec["query"] == q).sum()) for q in QUERIES}
uniq = dec.drop_duplicates("EID")
n_dup = len(dec) - len(uniq)
codes = uniq.code_final
kept_u = uniq[uniq.decision == "keep"]
# records kept in several queries share the EID; a further duplicate (same title, two EIDs)
# is removed by scripts/R/01_import.R, which reports the final corpus size.
k = pd.concat(kept_all, ignore_index=True).drop_duplicates("EID")
n_title_dup = int(k.Title.str.upper().str.strip().duplicated().sum())
rows = [
    ("identification", "Records identified, Scopus Q0 (core)", n_ident["Q0"]),
    ("identification", "Records identified, Scopus Q1 (collusion)", n_ident["Q1"]),
    ("identification", "Records identified, Scopus Q2 (cognition)", n_ident["Q2"]),
    ("identification", "Records identified, Scopus total", sum(n_ident.values())),
    ("identification", "Records identified, Web of Science (cross-check only, not screened)", 130 + 24 + 67),
    ("identification", "Duplicate records removed (same Scopus EID in two queries)", n_dup),
    ("screening", "Records screened (title and abstract, unique)", len(uniq)),
    ("screening", "Records excluded: E1 not a financial market", int((codes == "E1").sum())),
    ("screening", "Records excluded: E2 single agent, no other agents modelled", int(codes.str.startswith("E2").sum())),
    ("screening", "Records excluded: E3 not about trading agents", int((codes == "E3").sum())),
    ("screening", "Records retained after screening (unique EID)", len(kept_u)),
    ("screening", "Duplicates removed at import (same title, different EID)", n_title_dup),
    ("included", "Documents included in the bibliometric analysis", len(kept_u) - n_title_dup),
]
pd.DataFrame(rows, columns=["stage", "item", "n"]).to_csv(TAB / "prisma_counts.csv", index=False)
(dec.groupby(["code_final", "query"]).size().unstack(fill_value=0)
    .reset_index().rename(columns={"code_final": "code"}).to_csv(TAB / "screening_by_code.csv", index=False))
for s, i, n in rows:
    print(f"  {s:15s} {i:75s} {n:4d}")
