# Step 4 - Descriptive overview (the "Analysis" part of biblioshiny).
# Output: outputs/tables/main_info.csv, annual_production.csv, top_sources.csv,
#         local_cited_docs.csv, top_cited_refs.csv, bradford.csv
source(here::here("scripts/R/_common.R"))
M <- load_corpus()

res <- biblioAnalysis(M, sep = ";")
S <- summary(res, k = 20, pause = FALSE, verbose = FALSE)
write.csv(S$MainInformationDF, file.path(dir_tab, "main_info.csv"), row.names = FALSE)
write.csv(S$AnnualProduction, file.path(dir_tab, "annual_production.csv"), row.names = FALSE)
write.csv(S$MostRelSources, file.path(dir_tab, "top_sources.csv"), row.names = FALSE)

# local citations: how often each document is cited by the other documents of the corpus
H <- histNetwork(M, min.citations = 0, sep = ";", network = FALSE, verbose = FALSE)
LC <- H$histData[order(-H$histData$LCS), ]
write.csv(LC, file.path(dir_tab, "local_cited_docs.csv"), row.names = FALSE)

CR <- citations(M, field = "article", sep = ";")
write.csv(head(as.data.frame(CR$Cited), 40), file.path(dir_tab, "top_cited_refs.csv"), row.names = FALSE)

B <- bradford(M)
write.csv(B$table, file.path(dir_tab, "bradford.csv"), row.names = FALSE)
print(S$MainInformationDF)
