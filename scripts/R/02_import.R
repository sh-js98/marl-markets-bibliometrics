# Step 3a - Convert the refined table into the bibliometrix "text" format and import it.
# Input : data/processed/corpus_refined.tsv  (exported by OpenRefine, scripts/R/01c_openrefine.R)
# Output: data/processed/corpus_refined.txt  (Web of Science field-tagged plaintext)
#         data/processed/M.rds                (bibliographic data frame, 140 documents)
#         outputs/tables/corpus_sets.csv      (documents per query combination)
source(here::here("scripts/R/_common.R"))
source(here::here("scripts/R/lib/convert.R"))

f_tsv <- file.path(dir_proc, "corpus_refined.tsv")
f_txt <- file.path(dir_proc, "corpus_refined.txt")
refine_to_wos(f_tsv, f_txt)
M <- convert2df(f_txt, dbsource = "wos", format = "plaintext")

# ZQ carries the queries that found each document (duplicates across queries were merged in 01b_to_refine.R)
d <- read_refine_tsv(f_tsv)
M$SETS <- d$ZQ[match(M$UT, toupper(d$UT))]
stopifnot(!anyNA(M$SETS), !anyDuplicated(M$UT))
M <- M[order(M$PY), ]; rownames(M) <- M$SR

cat("documents:", nrow(M), "\n"); print(table(M$SETS))
write.csv(as.data.frame(table(sets = M$SETS), responseName = "documents"),
          file.path(dir_tab, "corpus_sets.csv"), row.names = FALSE)
saveRDS(M, file.path(dir_proc, "M.rds"))
