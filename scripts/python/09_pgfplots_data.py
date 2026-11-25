"""Step 9 - Tab-separated data files for the pgfplots figures of the paper (paper/main.tex)
and for the website. bibliometrix only offers these four results as ggplot images or tables,
so they are redrawn with pgfplots from the exported numbers.

Input : outputs/exports/{thematic_clusters,trend_topics,rpys,coupling_clusters}.csv
Output: outputs/pgfplots/{thematic,trend,rpys,coupling}.dat
Run   : python scripts/python/09_pgfplots_data.py
"""
from pathlib import Path
import pandas as pd

ROOT = Path(__file__).resolve().parents[2]
EXP, OUT = ROOT / "outputs/exports", ROOT / "outputs/pgfplots"
OUT.mkdir(parents=True, exist_ok=True)

# thematic map: one bubble per theme (Callon centrality x density, size = keyword frequency)
t = pd.read_csv(EXP / "thematic_clusters.csv")
t[["centrality", "density", "freq", "name"]].rename(columns={"name": "label"}) \
    .to_csv(OUT / "thematic.dat", sep="\t", index=False)
print("thematic medians: centrality %.4f density %.2f" % (t.centrality.median(), t.density.median()))

# trend topics: median year with first and third quartile as asymmetric error bars
tr = pd.read_csv(EXP / "trend_topics.csv").reset_index(names="row")
tr["errm"] = tr.year_med - tr.year_q1
tr["errp"] = tr.year_q3 - tr.year_med
tr.to_csv(OUT / "trend.dat", sep="\t", index=False)

# RPYS: cited references per year and deviation from the 5-year median, 1960-2022
r = pd.read_csv(EXP / "rpys.csv")
r[(r.Year >= 1960) & (r.Year <= 2022)][["Year", "Citations", "diffMedian5"]] \
    .to_csv(OUT / "rpys.dat", sep="\t", index=False)

# coupling map: research fronts. The names are given by reading the documents of each cluster
# (outputs/exports/coupling_docs.csv); bibliometrix labels them only with frequent keywords.
FRONTS = {1: "C1 MARL trading and portfolios", 2: "C2 Behavioural ABMs", 3: "C3 Manipulation and spoofing",
          4: "C4 Cognitive RL market models", 5: "C5 ABM calibration (Neri)",
          6: "C6 Crypto and market calibration", 7: "C7 RL stock trading"}
c = pd.read_csv(EXP / "coupling_clusters.csv")
c["label"] = c.group.map(FRONTS)
c[["centrality", "impact", "freq", "group", "label"]].to_csv(OUT / "coupling.dat", sep="\t", index=False)
print("written:", ", ".join(p.name for p in sorted(OUT.glob("*.dat"))))
