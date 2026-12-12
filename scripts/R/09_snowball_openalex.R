# Step 9 (planned, not run for the published results) - One iteration of citation chasing (snowballing,
# Wohlin 2014) in OpenAlex with openalexR (Aria et al. 2024).
#
#   OPENALEX_API_KEY=... Rscript scripts/R/09_snowball_openalex.R [iteration]
#
# Iteration 1 starts from the documents of the corpus that have a DOI (the start set). Iteration k > 1 starts
# from the documents included in iteration k-1 (data/snowball/decisions_<k-1>.csv, decision == "keep").
# Output: data/snowball/candidates_<k>.csv   new candidates, with the automatic pre-screening and empty
#                                            code/decision columns to fill in as in data/screening/
#         data/snowball/included_<k>.rds     bibliometrix data frame of the kept documents (after the decisions
#                                            exist), ready for bibliometrix::mergeDbSources(M, ...)
# Stop when an iteration includes no new document.
source(here::here("scripts/R/_common.R"))
suppressPackageStartupMessages(library(openalexR))     # install.packages("openalexR")
key <- Sys.getenv("OPENALEX_API_KEY")
if (!nzchar(key)) stop("set OPENALEX_API_KEY (OpenAlex asks for a personal API key)")
options(openalexR.apikey = key, openalexR.mailto = Sys.getenv("OPENALEX_MAILTO"))
k <- if (length(commandArgs(TRUE))) as.integer(commandArgs(TRUE)[1]) else 1L
dir_sb <- here("data/snowball"); dir.create(dir_sb, showWarnings = FALSE)

# ---- start set of this iteration
M <- load_corpus()
seen_doi <- tolower(na.omit(M$DI[nzchar(M$DI)]))
if (k == 1) {
  start <- seen_doi
} else {
  d <- read.csv(file.path(dir_sb, sprintf("decisions_%d.csv", k - 1)), stringsAsFactors = FALSE)
  start <- tolower(d$doi[d$decision == "keep"])
  for (j in seq_len(k - 1)) {                               # everything already screened is not a candidate again
    f <- file.path(dir_sb, sprintf("candidates_%d.csv", j)); if (file.exists(f)) seen_doi <- c(seen_doi, tolower(read.csv(f)$doi))
  }
}
if (!length(start)) { cat("start set is empty: snowballing has converged\n"); quit(save = "no") }
seeds <- oa_fetch(entity = "works", doi = start, options = list(select = c("id", "doi")))
ids <- sub("https://openalex.org/", "", seeds$id)

# ---- backward (the works the start set cites) and forward (the works that cite the start set)
chunks <- split(ids, ceiling(seq_along(ids) / 50))
back <- do.call(rbind, lapply(chunks, function(x) oa_fetch(entity = "works", cited_by = x)))
fwd  <- do.call(rbind, lapply(chunks, function(x) oa_fetch(entity = "works", cites = x)))
back$direction <- "backward"; fwd$direction <- "forward"
cand <- rbind(back[, intersect(names(back), names(fwd))], fwd[, intersect(names(back), names(fwd))])
cand$doi <- tolower(sub("https://doi.org/", "", cand$doi))
cand <- cand[!duplicated(cand$id) & !(cand$doi %in% seen_doi), ]

# ---- basic criteria of the search (years, language, document type) and the concept blocks on title + abstract
basic <- cand$publication_year >= 2015 & cand$publication_year <= 2024 & cand$language %in% c("en", NA) &
         cand$type %in% c("article", "proceedings-article", "review", "book-chapter")
txt <- tolower(paste(cand$title, cand$abstract))
blockA <- grepl("multi-?agent|agent-based|trading agent|learning agent|cognitive agent", txt)
blockC <- grepl("financial market|stock market|market making|limit order book|algorithmic trading|high-frequency trading|market microstructure|dealer market", txt)
blockBD <- grepl("reinforcement learning|q-learning|actor-critic|bandit|collu|manipulat|spoofing|theory of mind|opponent model|trust|bounded rationality|behaviou?ral finance", txt)
cand$prescreen <- ifelse(!basic, "out: basic criteria", ifelse(blockA & blockC & blockBD, "candidate", "out: concept blocks"))
out <- data.frame(iteration = k, direction = cand$direction, openalex = cand$id, doi = cand$doi, year = cand$publication_year,
                  title = cand$title, source = cand$so, cited_by = cand$cited_by_count, prescreen = cand$prescreen,
                  code = "", decision = "", note = "")
write.csv(out[order(out$prescreen != "candidate", -out$cited_by), ], file.path(dir_sb, sprintf("candidates_%d.csv", k)), row.names = FALSE)
cat(sprintf("iteration %d: %d start documents, %d new works (%d backward, %d forward), %d pass the pre-screening\n",
            k, length(ids), nrow(out), sum(out$direction == "backward"), sum(out$direction == "forward"), sum(out$prescreen == "candidate")))
cat("Screen the candidates on full text, save them as", sprintf("decisions_%d.csv", k), "and run iteration", k + 1, "\n")

# ---- after the decisions: the kept works as a bibliometrix data frame, to merge with the Scopus corpus
f_dec <- file.path(dir_sb, sprintf("decisions_%d.csv", k))
if (file.exists(f_dec)) {
  keep <- read.csv(f_dec, stringsAsFactors = FALSE); keep <- keep$openalex[keep$decision == "keep"]
  if (length(keep)) {
    W <- oa_fetch(entity = "works", identifier = sub("https://openalex.org/", "", keep))
    Moa <- oa2bibliometrix(W)
    saveRDS(Moa, file.path(dir_sb, sprintf("included_%d.rds", k)))
    cat(length(keep), "documents included; merge with  mergeDbSources(M, Moa, remove.duplicated = TRUE)\n")
  } else cat("no document included: the snowballing has converged\n")
}
