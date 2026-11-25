"""Compare the reproduced results with the reference values reported in the paper and on the website.

Reads config/reference_values.csv and prints OK / DIFF for each quantity; exits with status 1 if any differs.
Run after the pipeline:  python scripts/python/check_reference_values.py
"""
from pathlib import Path
import sys
import pandas as pd

ROOT = Path(__file__).resolve().parents[2]
ref = pd.read_csv(ROOT / "config/reference_values.csv")
bad = 0
for r in ref.itertuples():
    f = ROOT / r.file
    if not f.exists():
        print(f"MISSING {r.file}"); bad += 1; continue
    t = pd.read_csv(f)
    if r.selector == "rows":
        got = len(t)
    elif "Description" in t.columns:                      # main_info.csv
        got = t.loc[t.Description.str.strip() == r.selector, "Results"].iloc[0]
    elif "item" in t.columns:                             # prisma_counts.csv
        got = t.loc[t["item"] == r.selector, "n"].iloc[0]
    elif "network" in t.columns:                          # network_summary.csv
        got = t.loc[t.network == r.selector, "modularity"].iloc[0]
    else:                                                 # reference_matching.csv
        got = t.loc[t.iloc[:, 0] == r.selector, t.columns[1]].iloc[0]
    ok = abs(float(got) - float(r.expected)) < 1e-6
    bad += not ok
    print(f"{'OK  ' if ok else 'DIFF'} {r.quantity:45s} expected {r.expected:>8}  got {got}")
print("all reference values reproduced" if not bad else f"{bad} value(s) differ")
sys.exit(1 if bad else 0)
