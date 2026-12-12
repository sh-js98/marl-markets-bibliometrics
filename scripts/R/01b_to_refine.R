# Step 2b - Convert the screened Scopus exports into the table that OpenRefine cleans.
# Input : data/processed/scopus_Q{0,1,2}_kept.csv     (from scripts/python/01_screen.py)
# Output: data/processed/corpus_for_refine.tsv        (one row per document, one column per WoS field tag)
# The same layout comes out of wos_to_refine() for a Web of Science plaintext export, so both databases
# enter OpenRefine, and then bibliometrix, through one path.
source(here::here("scripts/R/_common.R"))
source(here::here("scripts/R/lib/convert.R"))

files <- file.path(dir_proc, sprintf("scopus_%s_kept.csv", c("Q0", "Q1", "Q2")))
t <- scopus_to_refine(files, file.path(dir_proc, "corpus_for_refine.tsv"), sets = c("Q0", "Q1", "Q2"))
cat("documents:", nrow(t), "  fields:", ncol(t), "\n"); print(table(t$ZQ))
