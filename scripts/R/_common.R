# Shared set-up for every R step: packages, paths, parameters, thesaurus and small helpers.
# Each step script starts with  source(here::here("scripts/R/_common.R")).

suppressPackageStartupMessages({
  library(here)        # paths relative to the repository root (found through the .Rproj file)
  library(yaml)
  library(bibliometrix)
  library(igraph)
})

P <- yaml::read_yaml(here("config/params.yml"))

dir_proc <- here("data/processed")
dir_tab  <- here("outputs/tables")
dir_exp  <- here("outputs/exports")
dir_fig  <- here("outputs/figures")
for (d in c(dir_proc, dir_tab, dir_exp, dir_fig)) dir.create(d, recursive = TRUE, showWarnings = FALSE)

# Keyword thesaurus -> bibliometrix "synonyms" format: "canonical;variant1;variant2"
th <- read.csv(here("config/thesaurus.csv"), stringsAsFactors = FALSE)
syn <- vapply(unique(th$canonical), function(k) {
  v <- th$variant[th$canonical == k]
  paste(c(k, setdiff(v, k)), collapse = ";")
}, "", USE.NAMES = FALSE)
rm_terms <- readLines(here("config/remove_terms.txt"))
rm_terms <- rm_terms[nzchar(rm_terms)]

# Run an expression with graphics sent to a null device (networkPlot etc. draw by default)
quiet <- function(expr) { pdf(NULL); on.exit(dev.off()); force(expr) }

# Write a networkPlot result as node and edge tables (layout and Louvain community included)
export_network <- function(net, name) {
  g <- net$graph; L <- net$layout
  V <- data.frame(id = seq_len(vcount(g)), name = V(g)$name, deg = V(g)$deg, size = V(g)$size,
                  community = V(g)$community, x = L[, 1], y = L[, 2])
  cr <- net$cluster_res
  if (!is.null(cr)) {
    V$btw <- cr$btw_centrality[match(V$name, cr$vertex)]
    V$pagerank <- cr$pagerank_centrality[match(V$name, cr$vertex)]
  }
  E <- as.data.frame(as_edgelist(g, names = FALSE)); names(E) <- c("from", "to"); E$w <- E(g)$num
  write.csv(V, file.path(dir_exp, paste0(name, "_nodes.csv")), row.names = FALSE)
  write.csv(E, file.path(dir_exp, paste0(name, "_edges.csv")), row.names = FALSE)
  data.frame(network = name, nodes = nrow(V), edges = nrow(E),
             communities = length(unique(V$community)), modularity = round(net$modularity, 3))
}

load_corpus <- function() readRDS(file.path(dir_proc, "M.rds"))
