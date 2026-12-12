# Step 2c - Clean keywords, authors and addresses in OpenRefine (run headless through its HTTP API).
# Input : data/processed/corpus_for_refine.tsv
# Output: data/processed/corpus_refined.tsv           (what OpenRefine exports: File -> Export -> Tab-separated value)
#         openrefine/operations.json                  (the operation history; Undo/Redo -> Apply... replays it)
#         outputs/tables/openrefine_edits.csv          (every value OpenRefine changed, for review)
#
#   Rscript scripts/R/01c_openrefine.R          replay openrefine/operations.json (the published cleaning)
#   Rscript scripts/R/01c_openrefine.R build    rebuild the history: split, normalise, cluster, thesaurus, join
#
# OpenRefine must be running (./refine, default http://127.0.0.1:3333; set OPENREFINE_URL otherwise).
# Without a server, do the same by hand: Create project from corpus_for_refine.tsv (TSV, no cell type
# guessing), Undo/Redo -> Apply... -> paste operations.json, Export -> Tab-separated value -> save as
# data/processed/corpus_refined.tsv.
source(here::here("scripts/R/_common.R"))
source(here::here("scripts/R/lib/convert.R"))
source(here::here("scripts/R/lib/openrefine.R"))

mode <- if (length(commandArgs(TRUE))) commandArgs(TRUE)[1] else "replay"
f_in  <- file.path(dir_proc, "corpus_for_refine.tsv")
f_out <- file.path(dir_proc, "corpus_refined.tsv")
f_ops <- here("openrefine/operations.json")
dir.create(here("openrefine"), showWarnings = FALSE)
if (!or_up()) stop("no OpenRefine server at ", OR_URL, " - start OpenRefine or follow the manual steps above")

pid <- or_create(f_in, paste("marl-markets", format(Sys.time(), "%Y%m%d-%H%M%S")))
on.exit(or_delete(pid), add = TRUE)

FIELDS <- c(DE = "; ", ID = "; ", AU = "; ", AF = "; ", C1 = " | ")

if (mode == "build") {
  keep_apart <- read.csv(here("config/openrefine_keep_apart.csv"), stringsAsFactors = FALSE)
  # 1. one value per row, 2. normalise spacing (all fields), case and hyphen characters (keywords)
  or_apply(pid, unname(Map(op_split, names(FIELDS), FIELDS)))
  or_apply(pid, lapply(names(FIELDS), function(f) op_transform(f, 'value.replace(/\\s+/, " ").trim()', "collapse spaces, trim")))
  or_apply(pid, lapply(c("DE", "ID"), function(f) op_transform(f, 'value.toLowercase().replace(/[\\u2010\\u2011\\u2013]/, "-")', "lower case, plain hyphen")))

  # 3. cluster and merge, one method after the other (each on the result of the previous one);
  #    the value used most often becomes the label of the cluster, as in the Cluster and edit dialog
  cluster_merge <- function(col, type, fun, params, what) {
    k <- or_clusters(pid, col, type, fun, params)
    k <- lapply(k, function(x) x[!x$v %in% keep_apart$value[keep_apart$column == col], ])
    k <- Filter(function(x) nrow(x) >= 2, k)
    if (!length(k)) return(NULL)
    edits <- lapply(k, function(x) { x <- x[order(-x$c, x$v), ]; list(from = x$v[-1], to = x$v[1]) })
    or_apply(pid, list(op_mass_edit(col, edits, what)))
    do.call(rbind, lapply(edits, function(e) data.frame(column = col, method = what, from = e$from, to = e$to)))
  }
  log <- list()
  for (col in c("DE", "ID")) {
    log[[length(log) + 1]] <- cluster_merge(col, "binning", "fingerprint", list(), "key collision: fingerprint")
    log[[length(log) + 1]] <- cluster_merge(col, "binning", "ngram-fingerprint", list(`ngram-size` = 2), "key collision: 2-gram fingerprint")
    log[[length(log) + 1]] <- cluster_merge(col, "knn", "levenshtein", list(radius = 1, `blocking-ngram-size` = 6), "nearest neighbour: Levenshtein, radius 1")
  }
  # 4. the project thesaurus (config/thesaurus.csv) for synonyms that no string distance can find
  th_edits <- lapply(unique(th$canonical), function(k) list(from = setdiff(th$variant[th$canonical == k], k), to = k))
  th_edits <- Filter(function(e) length(e$from) > 0, th_edits)
  for (col in c("DE", "ID")) {
    or_apply(pid, list(op_mass_edit(col, th_edits, "thesaurus config/thesaurus.csv")))
    log[[length(log) + 1]] <- do.call(rbind, lapply(th_edits, function(e) data.frame(column = col, method = "thesaurus", from = e$from, to = e$to)))
  }
  # 5. authors: identity is decided on full names (AF); the abbreviated names (AU) follow the AF decision
  af <- rbind(cluster_merge("AF", "binning", "fingerprint", list(), "key collision: fingerprint"),
              cluster_merge("AF", "knn", "levenshtein", list(radius = 2, `blocking-ngram-size` = 6), "nearest neighbour: Levenshtein, radius 2"))
  log[[length(log) + 1]] <- af
  if (!is.null(af)) {
    d <- read_refine_tsv(f_in)
    pairs <- unique(do.call(rbind, lapply(seq_len(nrow(d)), function(i) {
      a <- split_semi(d$AU[i]); f <- split_semi(d$AF[i]); n <- min(length(a), length(f))
      if (n) data.frame(AU = a[seq_len(n)], AF = f[seq_len(n)])
    })))
    final_af <- function(x) { while (x %in% af$from) x <- af$to[match(x, af$from)]; x }
    pairs$AF_final <- vapply(pairs$AF, final_af, "")
    canon_au <- tapply(pairs$AU[pairs$AF == pairs$AF_final], pairs$AF_final[pairs$AF == pairs$AF_final], function(x) names(sort(table(x), decreasing = TRUE))[1])
    au <- unique(data.frame(from = pairs$AU, to = unname(canon_au[pairs$AF_final])))
    au <- au[!is.na(au$to) & au$from != au$to, ]
    if (nrow(au)) {
      au_edits <- lapply(unique(au$to), function(t) list(from = unique(au$from[au$to == t]), to = t))
      or_apply(pid, list(op_mass_edit("AU", au_edits, "follow the AF clusters")))
      log[[length(log) + 1]] <- data.frame(column = "AU", method = "follows AF", from = au$from, to = au$to)
    }
  }
  # 6. addresses (institution spelling variants)
  log[[length(log) + 1]] <- cluster_merge("C1", "binning", "fingerprint", list(), "key collision: fingerprint")
  log[[length(log) + 1]] <- cluster_merge("C1", "binning", "ngram-fingerprint", list(`ngram-size` = 2), "key collision: 2-gram fingerprint")
  # 7. back to one row per document
  or_apply(pid, unname(Map(op_join, names(FIELDS), FIELDS)))

  ops <- or_history(pid)
  writeLines(jsonlite::toJSON(ops, auto_unbox = TRUE, pretty = TRUE, null = "null", digits = NA), f_ops, useBytes = TRUE)
  cat("operation history:", length(ops), "operations ->", f_ops, "\n")
} else {
  ops <- jsonlite::fromJSON(f_ops, simplifyVector = FALSE)
  or_apply(pid, ops)
  cat("replayed", length(ops), "operations from", f_ops, "\n")
}
or_export(pid, f_out, "tsv")

# what changed: every distinct value before vs after, per cleaned field
a <- read_refine_tsv(f_in); b <- read_refine_tsv(f_out)
stopifnot(nrow(a) == nrow(b), identical(a$UT, b$UT))
vals <- function(d, f) unique(trimws(unlist(if (f == "C1") strsplit(d[[f]], "|", fixed = TRUE) else strsplit(d[[f]], ";", fixed = TRUE))))
summ <- do.call(rbind, lapply(names(FIELDS), function(f) {
  data.frame(field = f, distinct_before = length(unique(toupper(vals(a, f)))), distinct_after = length(unique(toupper(vals(b, f)))))
}))
print(summ, row.names = FALSE)
write.csv(summ, file.path(dir_tab, "openrefine_summary.csv"), row.names = FALSE)
if (mode == "build") write.csv(do.call(rbind, log), file.path(dir_tab, "openrefine_edits.csv"), row.names = FALSE)
