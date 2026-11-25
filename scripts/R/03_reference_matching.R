# Step 3b - Merge spelling variants of the same cited reference (needed for co-citation, coupling, RPYS).
# Input : data/processed/M.rds
# Output: data/processed/M.rds (CR replaced by the normalised references; original kept in CR_original)
#         outputs/tables/top_cited_refs_matched.csv, outputs/tables/reference_matching.csv
source(here::here("scripts/R/_common.R"))
M <- load_corpus()

R <- applyReferenceMatching(M, threshold = P$reference_matching_threshold)
N <- R$CR_normalized
M$CR_original <- M$CR
M$CR <- N$CR[match(M$SR, N$SR)]
# drop fragments of broken references (e.g. "ENERGY, (2015)")
clean <- function(x) { r <- trimws(strsplit(x, ";")[[1]]); paste(r[nchar(r) >= P$min_reference_length], collapse = ";") }
M$CR <- vapply(M$CR, clean, "")

n_before <- length(unique(trimws(unlist(strsplit(M$CR_original, ";")))))
n_after  <- length(unique(trimws(unlist(strsplit(M$CR, ";")))))
cat("distinct cited references before", n_before, "after", n_after, "\n")
write.csv(data.frame(step = c("before matching", "after matching and cleaning"), distinct_references = c(n_before, n_after)),
          file.path(dir_tab, "reference_matching.csv"), row.names = FALSE)
write.csv(head(R$summary, 40), file.path(dir_tab, "top_cited_refs_matched.csv"), row.names = FALSE)
saveRDS(M, file.path(dir_proc, "M.rds"))
