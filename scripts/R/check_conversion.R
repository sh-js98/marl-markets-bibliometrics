# Check of the conversion tools: the screened Scopus records imported directly (convert2df, dbsource = "scopus")
# against the same records passed through scopus_to_refine() -> refine_to_wos() -> convert2df(dbsource = "wos"),
# before any OpenRefine cleaning, so that every difference is caused by the conversion alone.
# Output: outputs/tables/conversion_check.csv
source(here::here("scripts/R/_common.R"))
source(here::here("scripts/R/lib/convert.R"))

L <- lapply(c("Q0", "Q1", "Q2"), function(q) convert2df(file.path(dir_proc, sprintf("scopus_%s_kept.csv", q)), dbsource = "scopus", format = "csv"))
cm <- Reduce(intersect, lapply(L, names)); A <- do.call(rbind, lapply(L, function(m) m[, cm]))
A <- A[!duplicated(A$UT), ]; A <- A[!duplicated(toupper(trimws(A$TI))), ]

tmp <- tempfile(fileext = ".txt"); refine_to_wos(file.path(dir_proc, "corpus_for_refine.tsv"), tmp)
B <- convert2df(tmp, dbsource = "wos", format = "plaintext")

main <- function(M) { S <- summary(biblioAnalysis(M), k = 10, pause = FALSE, verbose = FALSE)$MainInformationDF
  setNames(trimws(S$Results), trimws(S$Description)) }
a <- main(A); b <- main(B)
items <- c("Timespan", "Sources (Journals, Books, etc)", "Documents", "Annual Growth Rate %", "Average citations per doc",
           "article", "conference paper", "review", "Keywords Plus (ID)", "Author's Keywords (DE)", "Authors",
           "Author Appearances", "Single-authored docs", "Co-Authors per Doc", "International co-authorships %", "References")
terms <- function(M, f) length(unique(trimws(unlist(strsplit(M[[f]], ";")))))
lcs <- function(M) histNetwork(M, min.citations = 0, sep = ";", network = FALSE, verbose = FALSE)$histData
la <- lcs(A); lb <- lcs(B); j <- merge(data.frame(k = toupper(la$Title), a = la$LCS), data.frame(k = toupper(lb$Title), b = lb$LCS))
co <- function(M) { M <- metaTagExtraction(M, "AU_CO"); t <- table(unlist(strsplit(M$AU_CO, ";"))); paste(names(t), t, collapse = ";") }
out <- rbind(
  data.frame(item = items, scopus_csv = a[items], converted_wos_text = b[items]),
  data.frame(item = c("local citations (sum of LCS)", "documents with the same LCS", "country appearances identical"),
             scopus_csv = c(sum(la$LCS), nrow(j), "-"),
             converted_wos_text = c(sum(lb$LCS), sum(j$a == j$b), if (co(A) == co(B)) "yes" else "no")))
out$same <- out$scopus_csv == out$converted_wos_text | out$item %in% c("documents with the same LCS", "country appearances identical")
print(out, row.names = FALSE)
write.csv(out, file.path(dir_tab, "conversion_check.csv"), row.names = FALSE)
