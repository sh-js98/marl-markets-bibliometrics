# Step 6 - Explore the options of the main analyses (the tabs and option menus of biblioshiny)
# and record what changes. The chosen settings in config/params.yml are justified by these tables.
# Output: outputs/tables/options_networks.csv, options_thematic_map.csv, options_thematic_evolution.csv
source(here::here("scripts/R/_common.R"))
M <- load_corpus()
out <- list()

grid <- expand.grid(field = c("author_keywords", "keywords"), norm = c("association", "salton", "inclusion", "jaccard"),
                    cl = c("louvain", "walktrap", "leiden"), stringsAsFactors = FALSE)
for (i in seq_len(nrow(grid))) {
  g <- grid[i, ]
  N <- biblioNetwork(M, analysis = "co-occurrences", network = g$field, sep = ";", synonyms = syn, remove.terms = rm_terms)
  r <- tryCatch({ set.seed(P$seed); quiet(networkPlot(N, normalize = g$norm, n = 50, cluster = g$cl, remove.isolates = TRUE, verbose = FALSE)) },
                error = function(e) NULL)
  if (!is.null(r)) {
    V <- r$cluster_res
    top <- sapply(split(V, V$cluster), function(d) d$vertex[which.max(d$pagerank_centrality)])
    out[[length(out) + 1]] <- data.frame(analysis = "co-occurrence", field = g$field, normalize = g$norm, cluster = g$cl,
                                         k = length(unique(V$cluster)), modularity = round(r$modularity, 3),
                                         leaders = paste(top, collapse = " | "))
  }
}
for (nn in c("association", "salton")) for (cl in c("louvain", "walktrap")) {
  N <- biblioNetwork(M, analysis = "co-citation", network = "references", sep = ";"); set.seed(P$seed)
  r <- quiet(networkPlot(N, normalize = nn, n = 40, cluster = cl, remove.isolates = TRUE, verbose = FALSE)); V <- r$cluster_res
  out[[length(out) + 1]] <- data.frame(analysis = "co-citation refs", field = "CR", normalize = nn, cluster = cl,
                                       k = length(unique(V$cluster)), modularity = round(r$modularity, 3),
                                       leaders = paste(sapply(split(V, V$cluster), function(d) d$vertex[which.max(d$pagerank_centrality)]), collapse = " | "))
}
R <- do.call(rbind, out); write.csv(R, file.path(dir_tab, "options_networks.csv"), row.names = FALSE); print(R, right = FALSE)

tm <- list()
for (f in c("DE", "ID")) for (mf in c(3, 5)) {
  set.seed(P$seed)
  TM <- thematicMap(M, field = f, n = 250, minfreq = mf, synonyms = syn, remove.terms = rm_terms, cluster = "louvain")
  tm[[length(tm) + 1]] <- data.frame(field = f, minfreq = mf, themes = nrow(TM$clusters), names = paste(TM$clusters$name, collapse = " | "))
}
write.csv(do.call(rbind, tm), file.path(dir_tab, "options_thematic_map.csv"), row.names = FALSE)

te <- list()
for (cuts in list(c(2020, 2022), c(2019, 2022), c(2021))) {
  set.seed(P$seed)
  TE <- thematicEvolution(M, field = "DE", years = cuts, n = 250, minFreq = 2, synonyms = syn, remove.terms = rm_terms, cluster = "louvain")
  te[[length(te) + 1]] <- data.frame(cuts = paste(cuts, collapse = ","),
                                     docs_per_period = paste(table(cut(M$PY, c(-Inf, cuts, Inf))), collapse = "/"),
                                     themes_per_period = paste(table(TE$Nodes$group), collapse = "/"), links = nrow(TE$Edges))
}
write.csv(do.call(rbind, te), file.path(dir_tab, "options_thematic_evolution.csv"), row.names = FALSE)
print(do.call(rbind, te))
