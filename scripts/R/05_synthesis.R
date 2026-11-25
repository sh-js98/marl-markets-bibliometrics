# Step 5 - The SYNTHESIS analyses of biblioshiny, run with the parameters of config/params.yml.
# Every result is written as plain CSV to outputs/exports/ so that the figures can be redrawn
# (scripts/python/08_figures.py, paper/) without running R again.
source(here::here("scripts/R/_common.R"))
M <- load_corpus()
set.seed(P$seed)
nets <- list()

## Conceptual structure ---------------------------------------------------
# 1 keyword co-occurrence network
p <- P$cooccurrence
N <- biblioNetwork(M, analysis = "co-occurrences", network = p$field, sep = ";", synonyms = syn, remove.terms = rm_terms)
nets$cooc <- export_network(quiet(networkPlot(N, normalize = p$normalize, n = p$nodes, type = "fruchterman", cluster = p$cluster,
                                              remove.isolates = TRUE, verbose = FALSE, community.repulsion = 0.05)), "cooc")
# 2 thematic map (Callon centrality and density)
p <- P$thematic_map
TM <- thematicMap(M, field = p$field, n = p$terms, minfreq = p$minfreq, stemming = FALSE, n.labels = 4,
                  synonyms = syn, remove.terms = rm_terms, cluster = p$cluster)
write.csv(TM$clusters, file.path(dir_exp, "thematic_clusters.csv"), row.names = FALSE)
write.csv(TM$words, file.path(dir_exp, "thematic_words.csv"), row.names = FALSE)
write.csv(TM$documentToClusters[, c("SR", "PY", "TC", "Assigned_cluster")], file.path(dir_exp, "thematic_docs.csv"), row.names = FALSE)
# 3 thematic evolution (lineage strength, Aria et al. 2026)
p <- P$thematic_evolution
TE <- thematicEvolution(M, field = p$field, years = unlist(p$cuts), n = p$terms, minFreq = p$minfreq, n.labels = 2,
                        synonyms = syn, remove.terms = rm_terms, cluster = p$cluster)
write.csv(TE$Nodes, file.path(dir_exp, "te_nodes.csv"), row.names = FALSE)
write.csv(TE$Edges, file.path(dir_exp, "te_edges.csv"), row.names = FALSE)
for (i in seq_along(TE$TM)) write.csv(TE$TM[[i]]$clusters, file.path(dir_exp, sprintf("te_tm%d.csv", i)), row.names = FALSE)
# 4 factorial analysis (MCA)
CS <- quiet(conceptualStructure(M, field = P$mca$field, method = "MCA", minDegree = P$mca$min_degree, clust = "auto",
                                stemming = FALSE, documents = 10, graph = FALSE, synonyms = syn, remove.terms = rm_terms))
tw <- CS$km.res$data.clust; tw$term <- rownames(tw)
write.csv(tw, file.path(dir_exp, "mca_terms.csv"), row.names = FALSE)
# 5 trend topics
p <- P$trend_topics
TT <- quiet(fieldByYear(M, field = p$field, timespan = unlist(p$timespan), min.freq = p$min_freq, n.items = p$n_items,
                        graph = FALSE, synonyms = syn, remove.terms = rm_terms))
write.csv(TT$df_graph, file.path(dir_exp, "trend_topics.csv"), row.names = FALSE)

## Intellectual structure -------------------------------------------------
# 6 reference publication year spectroscopy
R <- quiet(rpys(M, sep = ";", timespan = unlist(P$rpys$timespan), graph = FALSE))
write.csv(R$rpysTable, file.path(dir_exp, "rpys.csv"), row.names = FALSE)
write.csv(head(R$CR[order(-R$CR$Freq), ], 60), file.path(dir_exp, "rpys_refs.csv"), row.names = FALSE)
# 7 co-citation of references and of sources
p <- P$cocitation
N <- biblioNetwork(M, analysis = "co-citation", network = "references", sep = ";")
nets$cocit_refs <- export_network(quiet(networkPlot(N, normalize = p$normalize, n = p$references_n, type = "fruchterman",
                                                    cluster = p$cluster, remove.isolates = TRUE, verbose = FALSE,
                                                    community.repulsion = 0.05)), "cocit_refs")
M2 <- metaTagExtraction(M, Field = "CR_SO", sep = ";")
N <- biblioNetwork(M2, analysis = "co-citation", network = "sources", sep = ";")
nets$cocit_sources <- export_network(quiet(networkPlot(N, normalize = p$normalize, n = p$sources_n, type = "fruchterman",
                                                       cluster = p$cluster, remove.isolates = TRUE, verbose = FALSE)), "cocit_sources")
# 8 historiograph (citation links inside the corpus)
H <- histNetwork(M, min.citations = 1, sep = ";", verbose = FALSE)
write.csv(H$histData, file.path(dir_exp, "hist_data.csv"), row.names = FALSE)
NM <- H$NetMatrix; e <- which(as.matrix(NM) > 0, arr.ind = TRUE)
write.csv(data.frame(citing = rownames(NM)[e[, 1]], cited = colnames(NM)[e[, 2]]), file.path(dir_exp, "hist_links.csv"), row.names = FALSE)

## Social structure and research fronts ----------------------------------
# 9 collaboration: authors and countries
p <- P$collaboration
N <- biblioNetwork(M, analysis = "collaboration", network = "authors", sep = ";")
nets$collab_authors <- export_network(quiet(networkPlot(N, normalize = "association", n = p$authors_n, type = "fruchterman",
                                                        cluster = p$cluster, remove.isolates = TRUE, verbose = FALSE)), "collab_authors")
M3 <- metaTagExtraction(M, Field = "AU_CO", sep = ";")
N <- biblioNetwork(M3, analysis = "collaboration", network = "countries", sep = ";")
nets$collab_countries <- export_network(quiet(networkPlot(N, n = p$countries_n, type = "circle", cluster = p$cluster,
                                                          remove.isolates = FALSE, verbose = FALSE)), "collab_countries")
NM <- as.matrix(N); write.csv(NM, file.path(dir_exp, "country_matrix.csv"))
write.csv(data.frame(country = rownames(NM), docs = diag(NM)), file.path(dir_exp, "country_docs.csv"), row.names = FALSE)
# 10 bibliographic coupling map (research fronts)
p <- P$coupling
CM <- quiet(couplingMap(M, analysis = p$analysis, field = p$field, n = p$units, impact.measure = p$impact, minfreq = p$minfreq,
                        size = 0.5, label.term = "DE", n.labels = 2, repel = FALSE, cluster = p$cluster))
write.csv(CM$clusters, file.path(dir_exp, "coupling_clusters.csv"), row.names = FALSE)
write.csv(CM$data[, setdiff(names(CM$data), "label")], file.path(dir_exp, "coupling_docs.csv"), row.names = FALSE)

write.csv(do.call(rbind, nets), file.path(dir_tab, "network_summary.csv"), row.names = FALSE)
print(do.call(rbind, nets))

# Per-document fields needed by the Python figures (three-field plot, historiograph colours).
# Derived from the licensed Scopus records, so outputs/exports/M.csv is NOT committed (see .gitignore).
write.csv(M[, c("SR", "AU", "TI", "PY", "SO", "TC", "DE", "ID", "CR", "SETS", "AU_UN", "DI")],
          file.path(dir_exp, "M.csv"), row.names = FALSE)
write.csv(data.frame(SR = M$SR, SETS = M$SETS), file.path(dir_exp, "document_sets.csv"), row.names = FALSE)
