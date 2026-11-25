# Step 3a - Import the screened Scopus records into a bibliometrix data frame and merge the three queries.
# Input : data/processed/scopus_Q{0,1,2}_kept.csv   (from scripts/python/01_screen.py)
# Output: data/processed/M.rds                       (bibliographic data frame, 140 documents)
#         outputs/tables/corpus_sets.csv             (documents per query combination)
source(here::here("scripts/R/_common.R"))

L <- lapply(c("Q0", "Q1", "Q2"), function(q) {
  m <- convert2df(file.path(dir_proc, sprintf("scopus_%s_kept.csv", q)), dbsource = "scopus", format = "csv")
  m$SET <- q; m
})
common_fields <- Reduce(intersect, lapply(L, names))
M <- do.call(rbind, lapply(L, function(m) m[, common_fields]))

# remember in which queries each document was found, then de-duplicate:
# 1) same Scopus record (UT = EID) found by two queries, 2) same title under two different EIDs
sets <- tapply(M$SET, M$UT, function(s) paste(sort(unique(s)), collapse = "+"))
M <- M[!duplicated(M$UT), ]; M$SETS <- sets[M$UT]
M <- M[!duplicated(toupper(trimws(M$TI))), ]
M <- M[order(M$PY), ]; rownames(M) <- M$SR

cat("documents:", nrow(M), "\n"); print(table(M$SETS))
write.csv(as.data.frame(table(sets = M$SETS), responseName = "documents"),
          file.path(dir_tab, "corpus_sets.csv"), row.names = FALSE)
saveRDS(M, file.path(dir_proc, "M.rds"))
