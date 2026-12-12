# Conversion tools: Scopus / Web of Science exports  <->  OpenRefine table  ->  bibliometrix "text" format
#
#   scopus_to_refine(files, out_tsv)   Scopus CSV export(s)   -> TSV, one column per WoS field tag (for OpenRefine)
#   wos_to_refine(files, out_tsv)      WoS plaintext export(s) -> the same TSV layout
#   refine_to_wos(tsv, out_txt)        refined TSV (exported by OpenRefine) -> WoS field-tagged plaintext,
#                                      read by bibliometrix::convert2df(dbsource = "wos", format = "plaintext")
#
# TSV layout: one row per document, one column per WoS tag (PT AU AF TI SO ... UT). Multi-valued fields
# (AU, AF, CR, DE, ID) hold their values separated by "; " -- the separator OpenRefine splits and joins on;
# C1 holds one address per author group, "[Surname, I; Surname, I] address", separated by " | ".
# Only base R + utils are used, so the tools run anywhere bibliometrix runs.

TAGS <- c("PT", "AU", "AF", "TI", "SO", "J9", "JI", "LA", "DT", "DE", "ID", "AB", "C1", "RP", "CR", "NR", "TC",
          "PU", "SN", "BN", "PY", "VL", "IS", "BP", "EP", "AR", "DI", "UT", "ZQ")
MULTI <- c("AU", "AF", "C1", "CR", "DE", "ID")      # written one value per line (AU, AF, C1, CR) or inline (DE, ID)
ONE_PER_LINE <- c("AU", "AF", "C1", "CR")

sq <- function(x) trimws(gsub("[[:space:]]+", " ", x))           # squeeze whitespace, drop tabs and newlines
nz <- function(x) !is.na(x) & nzchar(x)
split_semi <- function(x) if (!nz(x)) character() else sq(strsplit(x, ";", fixed = TRUE)[[1]])

# ---------------------------------------------------------------------------------------------- names
# Scopus "Lussange J." / "Pham H. X." / "Van Den Driessche G."  ->  WoS "Lussange, J" / "Pham, HX"
scopus_author_to_wos <- function(a) {
  a <- sq(a)
  m <- regmatches(a, regexec("^(.*?)\\s+((?:\\p{Lu}[a-z]?\\.?-?\\s?)+)$", a, perl = TRUE))[[1]]
  if (length(m) < 3) return(a)
  paste0(sq(m[2]), ", ", gsub("[^\\p{L}-]", "", m[3], perl = TRUE))
}
# Scopus "Li, Jianming (55720520300)" -> "Li, Jianming"
scopus_fullname_to_wos <- function(a) sq(sub("\\s*\\(\\d+\\)\\s*$", "", a))

# ---------------------------------------------------------------------------------------------- references
# Scopus separates references with "; " but also separates the authors inside a reference with "; ".
# Every reference ends with its year in parentheses, so split after "(YYYY)".
split_scopus_refs <- function(x) {
  if (!nz(x)) return(character())
  r <- strsplit(x, "(?<=\\(\\d{4}\\));\\s*", perl = TRUE)[[1]]
  sq(r[nzchar(sq(r))])
}
# "Feng S.; Sun H.; Yan X., Dense reinforcement ..., Nature, 615, pp. 620-627, (2023)"
#   -> "Feng S, 2023, NATURE, V615, P620"   (WoS cited-reference syntax: AUTHOR I, YEAR, SOURCE, V, P, DOI)
scopus_ref_to_wos <- function(r) {
  yr <- regmatches(r, regexpr("\\((\\d{4})\\)\\s*$", r)); yr <- gsub("\\D", "", yr)
  body <- sub(",?\\s*\\(\\d{4}\\)\\s*$", "", r)
  doi <- regmatches(body, regexpr("10\\.\\d{4,9}/[^,; ]+", body)); body <- sub(",?\\s*(DOI:?|doi:?)?\\s*10\\.\\d{4,9}/[^,; ]+", "", body)
  parts <- sq(strsplit(body, ",", fixed = TRUE)[[1]])
  # authors: the leading segment, "Surname I.; Surname I." (no comma inside a Scopus author name)
  first_author <- if (length(parts)) sq(strsplit(parts[1], ";", fixed = TRUE)[[1]][1]) else ""
  m <- regmatches(first_author, regexec("^(.*?)\\s+((?:\\p{Lu}\\.\\s?-?)+)$", first_author, perl = TRUE))[[1]]
  is_author <- length(m) == 3
  au <- if (is_author) paste(toupper(sq(m[2])), gsub("[^\\p{Lu}]", "", m[3], perl = TRUE)) else "[ANONYMOUS]"
  rest <- if (is_author) parts[-1] else parts
  pp <- grep("^pp?\\.?\\s*\\d", rest)
  page <- if (length(pp)) sub("^pp?\\.?\\s*([0-9A-Za-z]+).*", "\\1", rest[pp[1]]) else ""
  nums <- grep("^\\d+[A-Za-z]?$", rest)                           # volume (first) and issue (second)
  vol <- if (length(nums)) rest[nums[1]] else ""
  cut <- min(c(nums, pp, length(rest) + 1))
  src <- if (cut > 2) rest[cut - 1] else if (cut == 2 && length(rest) > 1) rest[1] else ""   # element before volume/pages
  if (!length(nums) && !length(pp) && length(rest) >= 2) src <- rest[length(rest)]
  if (!nzchar(src) && length(rest)) src <- rest[1]                # book, report or preprint: WoS cites it by its title
  out <- c(au, yr, toupper(src))
  if (nzchar(vol)) out <- c(out, paste0("V", vol))
  if (nzchar(page)) out <- c(out, paste0("P", page))
  if (length(doi) && nzchar(doi)) out <- c(out, paste("DOI", doi))
  paste(out[nzchar(out)], collapse = ", ")
}

# ---------------------------------------------------------------------------------------------- addresses
# One address per author: "[Surname, I] Department, University, City, Country"  (internal periods removed,
# because bibliometrix splits C1 at every period)
scopus_c1 <- function(authors_with_aff, affiliations) {
  addr <- unique(split_semi(affiliations))
  if (!length(addr)) return("")
  ent <- split_semi(authors_with_aff)
  who <- lapply(addr, function(ad) {
    hit <- ent[endsWith(ent, ad)]
    nm <- sq(sub(",\\s*$", "", substr(hit, 1, nchar(hit) - nchar(ad))))
    nm <- nm[nzchar(nm) & !grepl(",", nm, fixed = TRUE)]          # the rest must be a name, not a longer address
    unique(vapply(nm, scopus_author_to_wos, "", USE.NAMES = FALSE))
  })
  out <- vapply(seq_along(addr), function(i) {
    a <- gsub("\\.", "", addr[i])
    if (length(who[[i]])) sprintf("[%s] %s", paste(who[[i]], collapse = "; "), a) else a
  }, "")
  paste(out, collapse = " | ")        # " | " separates addresses because the bracketed author list uses "; "
}

# ---------------------------------------------------------------------------------------------- local references
# Web of Science writes a cited reference to an indexed item in one canonical form, "AU, PY, J9, V, P, DOI".
# Scopus references are free text, so a reference to a document of our own corpus is recognised the way
# bibliometrix recognises it for Scopus data (first-author surname + year + title inside the reference, or,
# for a reference that has no title, surname + year + first page) and is
# rewritten in that canonical form. Without this step the WoS-text import finds no local citations at all.
j9_of <- function(so) toupper(sq(gsub("[.,]", " ", so)))
canonical_ref <- function(d) {
  fa <- toupper(gsub(",", "", sub(";.*", "", d$AU)))
  parts <- c(fa, d$PY, d$J9, if (nzchar(d$VL)) paste0("V", d$VL), if (nzchar(d$BP)) paste0("P", d$BP),
             if (nzchar(d$DI)) paste("DOI", toupper(d$DI)))
  paste(parts, collapse = ", ")
}
canonical_local_refs <- function(out) {
  norm <- function(x) sq(gsub("[^A-Z0-9 ]", " ", toupper(x)))
  key <- function(x) toupper(gsub("[^\\p{L}0-9]", "", x, perl = TRUE))
  sur <- key(sub(",.*", "", sub(";.*", "", out$AU)))
  ti <- norm(out$TI); canon <- vapply(seq_len(nrow(out)), function(i) canonical_ref(out[i, ]), "")
  n_local <- 0L
  for (i in seq_len(nrow(out))) {
    raw <- strsplit(out$RAW[i], "\u001f", fixed = TRUE)[[1]]
    cr <- split_semi(out$CR[i])
    if (!length(raw) || length(cr) != length(raw)) next
    rn <- norm(raw); rau <- key(sub("[ ,].*", "", trimws(raw)))
    ry <- sub(".*\\((\\d{4})\\).*", "\\1", raw)
    rp <- ifelse(grepl("pp?\\.\\s*\\d", raw), sub(".*pp?\\.\\s*(\\d+).*", "\\1", raw), "")
    for (k in seq_along(raw)) {
      hit <- which(sur == rau[k] & out$PY == ry[k] & nchar(ti) > 0 & seq_len(nrow(out)) != i)
      by_title <- hit[vapply(ti[hit], function(t) grepl(t, rn[k], fixed = TRUE), TRUE)]
      # a reference without the title (it happens in Scopus) is matched as WoS does: author, year and first page
      hit <- if (length(by_title)) by_title else if (nzchar(rp[k])) hit[out$BP[hit] == rp[k]] else integer()
      if (length(hit) == 1) { cr[k] <- canon[hit]; n_local <- n_local + 1L }
    }
    out$CR[i] <- paste(cr, collapse = "; ")
  }
  message("canonical local references written: ", n_local)
  out
}

# ---------------------------------------------------------------------------------------------- Scopus -> TSV
scopus_to_refine <- function(files, out_tsv, sets = NULL) {
  rows <- list()
  for (i in seq_along(files)) {
    d <- utils::read.csv(files[i], check.names = FALSE, stringsAsFactors = FALSE, encoding = "UTF-8",
                         fileEncoding = "UTF-8-BOM", na.strings = character())
    set <- if (is.null(sets)) basename(files[i]) else sets[i]
    for (j in seq_len(nrow(d))) {
      r <- d[j, ]
      refs <- vapply(split_scopus_refs(r[["References"]]), scopus_ref_to_wos, "", USE.NAMES = FALSE)
      dt <- r[["Document Type"]]
      rows[[length(rows) + 1]] <- data.frame(
        PT = if (dt %in% c("Conference paper", "Conference review")) "S" else "J",
        AU = paste(vapply(split_semi(r[["Authors"]]), scopus_author_to_wos, "", USE.NAMES = FALSE), collapse = "; "),
        AF = paste(vapply(split_semi(r[["Author full names"]]), scopus_fullname_to_wos, "", USE.NAMES = FALSE), collapse = "; "),
        TI = sq(r[["Title"]]), SO = sq(r[["Source title"]]), J9 = j9_of(r[["Source title"]]), JI = sq(r[["Abbreviated Source Title"]]),
        LA = sq(r[["Language of Original Document"]]), DT = sq(dt),
        DE = paste(split_semi(r[["Author Keywords"]]), collapse = "; "),
        ID = paste(split_semi(r[["Index Keywords"]]), collapse = "; "),
        AB = sq(r[["Abstract"]]), C1 = scopus_c1(r[["Authors with affiliations"]], r[["Affiliations"]]),
        RP = gsub("\\.", "", sq(r[["Correspondence Address"]])),
        CR = paste(refs, collapse = "; "), NR = length(refs), TC = sq(r[["Cited by"]]),
        PU = sq(r[["Publisher"]]), SN = sq(r[["ISSN"]]), BN = sq(r[["ISBN"]]), PY = sq(r[["Year"]]),
        VL = sq(r[["Volume"]]), IS = sq(r[["Issue"]]), BP = sq(r[["Page start"]]), EP = sq(r[["Page end"]]),
        AR = sq(r[["Art. No."]]), DI = sq(r[["DOI"]]), UT = sq(r[["EID"]]), ZQ = set,
        RAW = paste(split_scopus_refs(r[["References"]]), collapse = "\u001f"),
        stringsAsFactors = FALSE)
    }
  }
  out <- do.call(rbind, rows)
  # the same document found by several queries: keep one row, remember all query sets in ZQ
  zq <- tapply(out$ZQ, out$UT, function(z) paste(sort(unique(z)), collapse = "+"))
  out <- out[!duplicated(out$UT), ]; out$ZQ <- unname(zq[out$UT])
  out <- out[!duplicated(toupper(out$TI)), ]                  # same title under two Scopus IDs
  out <- canonical_local_refs(out); out$RAW <- NULL
  utils::write.table(out, out_tsv, sep = "\t", quote = FALSE, row.names = FALSE, fileEncoding = "UTF-8", na = "")
  invisible(out)
}

# ---------------------------------------------------------------------------------------------- WoS -> TSV
read_wos_plaintext <- function(file) {
  L <- readLines(file, encoding = "UTF-8", warn = FALSE); L <- sub("^﻿", "", L)
  recs <- list(); cur <- list(); tag <- NULL
  for (ln in L) {
    if (!nzchar(trimws(ln))) next
    t2 <- substr(ln, 1, 2); val <- substr(ln, 4, nchar(ln))
    if (t2 %in% c("FN", "VR", "EF")) next
    if (t2 == "ER") { recs[[length(recs) + 1]] <- cur; cur <- list(); tag <- NULL; next }
    if (t2 == "  ") { cur[[tag]] <- c(cur[[tag]], sq(val)); next }
    tag <- t2; cur[[tag]] <- c(cur[[tag]], sq(val))
  }
  if (length(cur)) recs[[length(recs) + 1]] <- cur
  recs
}
wos_to_refine <- function(files, out_tsv) {
  recs <- unlist(lapply(files, read_wos_plaintext), recursive = FALSE)
  out <- do.call(rbind, lapply(recs, function(r) {
    v <- vapply(TAGS, function(t) {
      x <- r[[t]]; if (is.null(x)) return("")
      if (t == "C1") paste(sub("\\.$", "", x), collapse = " | ") else
      if (t %in% ONE_PER_LINE) paste(x, collapse = "; ") else sq(paste(x, collapse = " "))
    }, "")
    as.data.frame(as.list(v), stringsAsFactors = FALSE)
  }))
  utils::write.table(out, out_tsv, sep = "\t", quote = FALSE, row.names = FALSE, fileEncoding = "UTF-8", na = "")
  invisible(out)
}

# ---------------------------------------------------------------------------------------------- TSV -> WoS text
read_refine_tsv <- function(tsv) {
  d <- utils::read.delim(tsv, sep = "\t", quote = "", check.names = FALSE, stringsAsFactors = FALSE,
                         colClasses = "character", na.strings = character(), encoding = "UTF-8")
  missing <- setdiff(c("PT", "AU", "TI", "SO", "PY"), names(d))
  if (length(missing)) stop("refined table lacks required columns: ", paste(missing, collapse = ", "))
  d
}
refine_to_wos <- function(tsv, out_txt) {
  d <- read_refine_tsv(tsv)
  con <- file(out_txt, open = "w", encoding = "UTF-8"); on.exit(close(con))
  writeLines(c("FN Clarivate Analytics Web of Science", "VR 1.0"), con)
  for (i in seq_len(nrow(d))) {
    out <- character()
    for (t in intersect(c("PT", setdiff(TAGS, "PT"), setdiff(names(d), TAGS)), names(d))) {
      x <- sq(d[i, t]); if (!nzchar(x)) next
      if (t %in% ONE_PER_LINE) {
        v <- if (t == "C1") trimws(strsplit(x, "|", fixed = TRUE)[[1]]) else split_semi(x)
        if (t == "C1") v <- paste0(sub("\\.$", "", v[nzchar(v)]), ".")   # one address per line, ending with "."
        out <- c(out, paste(t, v[1]), if (length(v) > 1) paste0("   ", v[-1]))
      } else {
        out <- c(out, paste(t, x))                               # DE, ID inline, "; "-separated
      }
    }
    writeLines(c(out, "ER", ""), con)
  }
  writeLines("EF", con)
  invisible(out_txt)
}
