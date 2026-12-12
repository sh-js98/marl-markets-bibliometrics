# Step 8 - Data files for the TikZ/pgfplots templates of the paper (paper/tikz/templates/).
# Every figure of the paper is drawn by LaTeX from the files written here; nothing is drawn by R.
# Input : data/processed/M.rds, outputs/exports/*.csv, outputs/tables/*.csv, config/figure_labels.yml
# Output: outputs/pgfplots/<figure>.dat      tab-separated tables (header row, one column per variable)
#         outputs/pgfplots/<figure>_meta.tex axis limits, medians and other scalars, as \pgfkeys values
#
# Template class            figures (paper/tikz/fig_*.tex)                     data written below
# hbar  (ranked bars)       sources, countries (SCP/MCP), keywords             sources, countries, keywords
# twopanel (bars over time) annual production, RPYS                            annual, rpys, rpys_peaks
# quadrant (bubble map)     thematic map, coupling map                          thematic, coupling
# rangedot (intervals)      trend topics                                        trend
# scatterlabel (2-D map)    factorial (MCA) map                                 mca
# flows (alluvial)          thematic evolution, three-field plot                te_*, threefield_*
# network (nodes + arrows)  co-occurrence, co-citation, collaboration, histor.  <net>_nodes, _edges, _labels
# prisma (flow diagram)     PRISMA 2020                                         prisma_meta
source(here::here("scripts/R/_common.R"))
LB  <- yaml::read_yaml(here("config/figure_labels.yml"))
OUT <- here("outputs/pgfplots"); dir.create(OUT, showWarnings = FALSE); unlink(list.files(OUT, full.names = TRUE))
M   <- load_corpus()
REF_YEAR <- 2026                                    # year of the search: age of a document = REF_YEAR - PY + 1
exp_csv <- function(f) read.csv(file.path(dir_exp, f), stringsAsFactors = FALSE, check.names = FALSE)
tab_csv <- function(f) read.csv(file.path(dir_tab, f), stringsAsFactors = FALSE, check.names = FALSE)

# ------------------------------------------------------------------------------------------------ helpers
tex <- function(x) {                                 # make a label safe for LaTeX
  x <- gsub("\\\\", "\\\\textbackslash{}", x)
  x <- gsub("([&%#_$])", "\\\\\\1", x)
  x <- gsub("~", "\\\\textasciitilde{}", x)
  ifelse(nzchar(x), x, "{}")
}
num <- function(x, d = 4) trimws(formatC(round(x, d), format = "fg", digits = 10, drop0trailing = TRUE))
wdat <- function(d, name) {
  d[] <- lapply(d, function(v) if (is.numeric(v)) num(v) else v)
  write.table(d, file.path(OUT, paste0(name, ".dat")), sep = "\t", quote = FALSE, row.names = FALSE, na = "")
  invisible(name)
}
wmeta <- function(.name, ...) { name <- .name
  v <- list(...)
  body <- vapply(names(v), function(k) sprintf("  %s/.initial=%s,", k, if (is.numeric(v[[k]])) num(v[[k]]) else v[[k]]), "")
  writeLines(c(sprintf("%% written by scripts/R/08_pgfplots_data.R"), sprintf("\\pgfkeys{/meta/%s/.cd,", name), body, "}"),
             file.path(OUT, paste0(name, "_meta.tex")))
}
title_case <- function(x) gsub("\\b([a-z])", "\\U\\1", tolower(x), perl = TRUE)
pad <- function(r, f = 0.06) { d <- diff(r); if (d == 0) d <- 1; c(r[1] - f * d, r[2] + f * d) }

# Greedy label placement: each label goes to the first of eight positions around its point that overlaps neither
# a placed label nor a marker and stays inside the plot. Coordinates in pt; w = label widths, h = label height.
place_labels <- function(px, py, rad, w, h = 7, W, H, order = seq_along(px), gap = 1.5) {
  cand <- list(c(1, 0, "west"), c(-1, 0, "east"), c(0, 1, "south"), c(0, -1, "north"),
               c(1, 1, "south west"), c(-1, 1, "south east"), c(1, -1, "north west"), c(-1, -1, "north east"))
  box <- function(i, cx, cy, an) {                    # label rectangle for anchor 'an' at (cx, cy)
    x0 <- switch(an, west = , "south west" = , "north west" = cx, east = , "south east" = , "north east" = cx - w[i], cx - w[i] / 2)
    y0 <- switch(an, south = , "south west" = , "south east" = cy, north = , "north west" = , "north east" = cy - h, cy - h / 2)
    c(x0, y0, x0 + w[i], y0 + h)
  }
  hit <- function(a, b) a[1] < b[3] && b[1] < a[3] && a[2] < b[4] && b[2] < a[4]
  marks <- lapply(seq_along(px), function(j) c(px[j] - rad[j], py[j] - rad[j], px[j] + rad[j], py[j] + rad[j]))
  placed <- list(); res <- data.frame(anchor = rep("west", length(px)), dx = 0, dy = 0)
  for (i in order) {
    best <- NULL; best_cost <- Inf
    for (k in seq_along(cand)) {
      sx <- as.numeric(cand[[k]][1]); sy <- as.numeric(cand[[k]][2]); an <- cand[[k]][3]
      dx <- sx * (rad[i] + gap) * ifelse(sy != 0 & sx != 0, 0.7, 1); dy <- sy * (rad[i] + gap) * ifelse(sy != 0 & sx != 0, 0.7, 1)
      b <- box(i, px[i] + dx, py[i] + dy, an)
      cost <- sum(vapply(placed, hit, TRUE, a = b)) * 10 + sum(vapply(marks[-i], hit, TRUE, a = b)) * 3 +
              (b[1] < 0 || b[3] > W || b[2] < 0 || b[4] > H) * 5 + (k - 1) * 0.01
      if (cost < best_cost) { best_cost <- cost; best <- list(an = an, dx = dx, dy = dy, b = b) }
      if (cost < 1) break
    }
    placed[[length(placed) + 1]] <- best$b; res[i, ] <- list(best$an, best$dx, best$dy)
  }
  res
}
text_w <- function(s, pt = 3.3) nchar(s) * pt + 2         # \scriptsize Times: about 3.3 pt per character

# ------------------------------------------------------------------------------------------------ hbar class
B <- tab_csv("bradford.csv")
short_so <- function(s) {
  s <- sub("^PROCEEDINGS OF THE INTERNATIONAL JOINT CONFERENCE ON AUTONOMOUS AGENTS AND MULTIAGENT SYSTEMS.*", "AAMAS", s)
  s <- sub("^ICAIF (\\d{4}) - .*", "ICAIF \\1", s)
  s <- sub("^LECTURE NOTES IN COMPUTER SCIENCE.*", "Lecture Notes in Computer Science", s)
  s <- sub("^ACM INTERNATIONAL CONFERENCE PROCEEDING SERIES", "ACM Int. Conf. Proceeding Series", s)
  s <- sub(": STATISTICAL MECHANICS AND ITS APPLICATIONS", "", s)
  ifelse(grepl("[a-z]", s) | grepl("^(AAMAS|ICAIF)", s), s, title_case(s))
}
src <- head(B, 12)
wdat(data.frame(rank = seq_len(nrow(src)), label = tex(short_so(src$SO)), docs = src$Freq,
                zone1 = ifelse(src$Zone == "Zone 1", src$Freq, 0)), "sources")

S <- summary(biblioAnalysis(M, sep = ";"), k = 12, pause = FALSE, verbose = FALSE)
co <- S$MostProdCountries; names(co) <- trimws(names(co))
co <- data.frame(label = title_case(trimws(co$Country)), SCP = as.numeric(co$SCP), MCP = as.numeric(co$MCP))
co$label[co$label == "Usa"] <- "USA"
wdat(data.frame(rank = seq_len(nrow(co)), label = tex(co$label), SCP = co$SCP, MCP = co$MCP, total = co$SCP + co$MCP), "countries")

kw <- tableTag(M, "DE", sep = ";", synonyms = syn, remove.terms = rm_terms)
kw <- head(data.frame(term = tolower(names(kw)), n = as.integer(kw)), 15)
wdat(data.frame(rank = seq_len(nrow(kw)), label = tex(kw$term), docs = kw$n), "keywords")

# ------------------------------------------------------------------------------------------------ twopanel class
ap <- aggregate(TC ~ PY, data = data.frame(PY = M$PY, TC = as.numeric(M$TC)), FUN = function(x) c(n = length(x), mean = mean(x)))
ap <- data.frame(year = ap$PY, docs = ap$TC[, "n"], meanTC = ap$TC[, "mean"])
ap$meanTCperYear <- ap$meanTC / (REF_YEAR - ap$year + 1)
wdat(ap, "annual")
wmeta("annual", yminB = 0, ymaxA = max(ap$docs) * 1.15, ymaxB = max(ap$meanTCperYear) * 1.15, xmin = min(ap$year) - 0.6, xmax = max(ap$year) + 0.6)

R <- exp_csv("rpys.csv"); R <- R[R$Year >= P$rpys$timespan[[1]] + 10 & R$Year <= P$rpys$plot_until, ]
wdat(R[, c("Year", "Citations", "diffMedian5")], "rpys")
pk <- data.frame(Year = as.integer(names(LB$rpys_peaks)), label = unlist(LB$rpys_peaks))
pk$base <- R$diffMedian5[match(pk$Year, R$Year)] + 2
ytop <- max(R$diffMedian5) * 1.08
pk$ylab <- ifelse(seq_len(nrow(pk)) %% 2 == 1, ytop * 0.78, ytop * 1.06)         # alternate two label rows
pk$ylab <- pmax(pk$ylab, pk$base + 4)
wdat(data.frame(Year = pk$Year, ylab = pk$ylab, label = tex(pk$label)), "rpys_peaks")
seg <- unlist(lapply(seq_len(nrow(pk)), function(i) c(sprintf("%d\t%s", pk$Year[i], num(pk$base[i])), sprintf("%d\t%s", pk$Year[i], num(pk$ylab[i])), "")))
writeLines(c("x\ty", seg), file.path(OUT, "rpys_peaklines.dat"))
wmeta("rpys", xmin = min(R$Year) - 0.5, xmax = max(R$Year) + 0.5, ymaxA = max(R$Citations) * 1.12,
      yminB = min(R$diffMedian5) * 1.15, ymaxB = max(pk$ylab) * 1.18)

# ------------------------------------------------------------------------------------------------ quadrant class
quadrant <- function(d, name, W = 205, H = 175, k = 1.6) {
  xr <- pad(range(d$x), 0.12); yr <- pad(range(d$y), 0.14)
  rad <- sqrt(d$size) * k
  px <- (d$x - xr[1]) / diff(xr) * W; py <- (d$y - yr[1]) / diff(yr) * H
  pl <- place_labels(px, py, rad, text_w(d$label), 7, W, H, order = order(-d$size))
  wdat(data.frame(x = d$x, y = d$y, size = d$size, ci = d$ci, label = tex(d$label), pl), name)
  wmeta(name, xmin = xr[1], xmax = xr[2], ymin = yr[1], ymax = yr[2], xmed = median(d$x), ymed = median(d$y), k = k)
}
TMc <- exp_csv("thematic_clusters.csv")
quadrant(data.frame(x = TMc$centrality, y = TMc$density, size = TMc$freq, ci = seq_len(nrow(TMc)) - 1, label = TMc$name), "thematic")
CMc <- exp_csv("coupling_clusters.csv")
fr <- unlist(LB$coupling_fronts)[as.character(CMc$group)]
quadrant(data.frame(x = CMc$centrality, y = CMc$impact, size = CMc$freq, ci = CMc$group - 1, label = ifelse(is.na(fr), paste0("C", CMc$group), fr)),
         "coupling", k = 1.4)

# ------------------------------------------------------------------------------------------------ rangedot class
TT <- exp_csv("trend_topics.csv")
wdat(data.frame(row = seq_len(nrow(TT)) - 1, label = tex(TT$item), freq = TT$freq, q1 = TT$year_q1, med = TT$year_med, q3 = TT$year_q3,
                errm = TT$year_med - TT$year_q1, errp = TT$year_q3 - TT$year_med), "trend")
wmeta("trend", count = nrow(TT), xmin = min(TT$year_q1) - 0.7, xmax = max(TT$year_q3) + 0.7)

# ------------------------------------------------------------------------------------------------ scatterlabel class
MC <- exp_csv("mca_terms.csv"); W <- 215; H <- 170
xr <- pad(range(MC$Dim1), 0.1); yr <- pad(range(MC$Dim2), 0.1)
pl <- place_labels((MC$Dim1 - xr[1]) / diff(xr) * W, (MC$Dim2 - yr[1]) / diff(yr) * H, rep(2.2, nrow(MC)), text_w(MC$term), 7, W, H)
wdat(data.frame(x = MC$Dim1, y = MC$Dim2, ci = MC$clust - 1, label = tex(MC$term), pl), "mca")
wmeta("mca", xmin = xr[1], xmax = xr[2], ymin = yr[1], ymax = yr[2], nclust = length(unique(MC$clust)))

# ------------------------------------------------------------------------------------------------ flows class
# Nodes: x (left edge), y (top), h, label, ci, side (label left or right). Links: x0, y0 (top at source), h0,
# x1, y1 (top at target), h1, ci. Vertical axis points down (y = 0 at the top), widths in the unit of the template.
write_flows <- function(nodes, links, name, colw) {
  wdat(transform(nodes, label = tex(label)), paste0(name, "_nodes"))
  wdat(links, paste0(name, "_links"))
  wmeta(name, colw = colw, ncols = length(unique(nodes$x)))
}
column_geom <- function(ids, size, gap = 0.012) {
  h <- size / sum(size) * (1 - gap * (length(ids) - 1))
  data.frame(id = ids, y = c(0, cumsum(h + gap))[seq_along(ids)], h = h)
}
# thematic evolution
TN <- exp_csv("te_nodes.csv"); TE <- exp_csv("te_edges.csv"); TE <- TE[TE$lineage_strength >= 0.10, ]
periods <- unique(TN$group); X <- seq(0, by = 3.2, length.out = length(periods))
theme_ci <- setNames(seq_along(unique(TN$name)) - 1, unique(TN$name))
G <- do.call(rbind, lapply(seq_along(periods), function(p) {
  g <- TN[TN$group == periods[p], ]; g <- g[order(theme_ci[g$name]), ]
  cbind(column_geom(g$id, g$sum, gap = 0.06), x = X[p], label = g$name, ci = theme_ci[g$name], period = periods[p])
}))
outsum <- tapply(TE$lineage_strength, TE$from, sum); insum <- tapply(TE$lineage_strength, TE$to, sum)
TE$ya <- G$y[match(TE$from, G$id)]; TE$yb <- G$y[match(TE$to, G$id)]
TE <- TE[order(TE$from, TE$yb), ]
offo <- setNames(rep(0, nrow(G)), G$id); offi <- offo
inorder <- TE[order(TE$to, TE$ya), c("from", "to")]; inpos <- list()
for (i in seq_len(nrow(inorder))) { t <- as.character(inorder$to[i]); f <- as.character(inorder$from[i])
  e <- TE[TE$from == inorder$from[i] & TE$to == inorder$to[i], ]
  hb <- G$h[G$id == inorder$to[i]] * e$lineage_strength / insum[t] * 0.95
  inpos[[paste(f, t)]] <- offi[t]; offi[t] <- offi[t] + hb }
lk <- do.call(rbind, lapply(seq_len(nrow(TE)), function(i) {
  e <- TE[i, ]; f <- as.character(e$from); t <- as.character(e$to)
  ha <- G$h[G$id == e$from] * e$lineage_strength / outsum[f] * 0.95; hb <- G$h[G$id == e$to] * e$lineage_strength / insum[t] * 0.95
  r <- data.frame(x0 = G$x[G$id == e$from], y0 = e$ya + offo[f], h0 = ha, x1 = G$x[G$id == e$to], y1 = e$yb + inpos[[paste(f, t)]], h1 = hb,
                  ci = G$ci[G$id == e$from], value = e$lineage_strength)
  offo[f] <<- offo[f] + ha; r }))
write_flows(data.frame(x = G$x, y = G$y, h = G$h, label = G$label, ci = G$ci, side = "right"), lk, "te", 0.28)
wdat(data.frame(x = X, label = periods, n = vapply(periods, function(p) sum(M$PY >= as.integer(substr(p, 1, 4)) & M$PY <= as.integer(substr(p, 6, 9))), 0L)), "te_periods")

# three-field plot: cited references -> authors -> author keywords
cr_key <- function(r) { m <- regmatches(r, regexec("^([^,]+), (\\d{4})", r))[[1]]; if (length(m) == 3) paste(title_case(sub("\\s+\\S+$", "", m[2])), m[3]) else NA_character_ }
synmap <- setNames(th$canonical, toupper(th$variant))
docs <- lapply(seq_len(nrow(M)), function(i) {
  au <- trimws(strsplit(M$AU[i], ";")[[1]]); cr <- unique(na.omit(vapply(trimws(strsplit(M$CR[i], ";")[[1]]), cr_key, "")))
  de <- unique(toupper(trimws(strsplit(ifelse(is.na(M$DE[i]), "", M$DE[i]), ";")[[1]]))); de <- de[nzchar(de)]
  de <- toupper(ifelse(de %in% names(synmap), synmap[de], de)); list(au = au[nzchar(au)], cr = cr, de = setdiff(de, toupper(rm_terms)))
})
top <- function(v, n) names(sort(table(v), decreasing = TRUE))[seq_len(n)]
tCR <- top(unlist(lapply(docs, `[[`, "cr")), 10); tAU <- top(unlist(lapply(docs, `[[`, "au")), 12)
au_name <- function(a) { p <- strsplit(a, " ")[[1]]; paste(title_case(paste(head(p, -1), collapse = " ")), tail(p, 1)) }; tDE <- top(unlist(lapply(docs, `[[`, "de")), 10)
f1 <- f2 <- list()
for (d in docs) for (a in intersect(d$au, tAU)) {
  for (c in intersect(d$cr, tCR)) f1[[paste(c, a, sep = "|")]] <- (if (is.null(f1[[paste(c, a, sep = "|")]])) 0 else f1[[paste(c, a, sep = "|")]]) + 1
  for (k in intersect(d$de, tDE)) f2[[paste(a, k, sep = "|")]] <- (if (is.null(f2[[paste(a, k, sep = "|")]])) 0 else f2[[paste(a, k, sep = "|")]]) + 1
}
fl <- function(f) { s <- do.call(rbind, strsplit(names(f), "|", fixed = TRUE)); data.frame(a = s[, 1], b = s[, 2], v = unlist(f)) }
F1 <- fl(f1); F2 <- fl(f2); Xc <- c(0, 3.4, 6.8)
tot <- function(items, fin, fout) vapply(items, function(i) max(sum(fin$v[fin$b == i]), sum(fout$v[fout$a == i])), 0)
none <- data.frame(a = character(), b = character(), v = numeric())
g1 <- column_geom(tCR, tot(tCR, none, F1)); g2 <- column_geom(tAU, tot(tAU, F1, F2)); g3 <- column_geom(tDE, tot(tDE, F2, none))
for (g in list("g1", "g2", "g3")) { z <- get(g); z$t <- switch(g, g1 = tot(tCR, none, F1), g2 = tot(tAU, F1, F2), g3 = tot(tDE, F2, none)); assign(g, z) }
au_ci <- setNames((seq_along(tAU) - 1) %% 10, tAU)
links3 <- function(F, gA, gB, xA, xB, cfun) {
  F <- F[order(gA$y[match(F$a, gA$id)], gB$y[match(F$b, gB$id)]), ]; oa <- setNames(rep(0, nrow(gA)), gA$id); ob <- setNames(rep(0, nrow(gB)), gB$id)
  do.call(rbind, lapply(seq_len(nrow(F)), function(i) {
    a <- F$a[i]; b <- F$b[i]; ia <- match(a, gA$id); ib <- match(b, gB$id)
    ha <- gA$h[ia] * F$v[i] / gA$t[ia]; hb <- gB$h[ib] * F$v[i] / gB$t[ib]
    r <- data.frame(x0 = xA, y0 = gA$y[ia] + oa[a], h0 = ha, x1 = xB, y1 = gB$y[ib] + ob[b], h1 = hb, ci = cfun(a, b), value = F$v[i])
    oa[a] <<- oa[a] + ha; ob[b] <<- ob[b] + hb; r }))
}
L3 <- rbind(links3(F1, g1, g2, Xc[1], Xc[2], function(a, b) au_ci[b]), links3(F2, g2, g3, Xc[2], Xc[3], function(a, b) au_ci[a]))
N3 <- rbind(data.frame(x = Xc[1], y = g1$y, h = g1$h, label = g1$id, ci = 10, side = "left"),
            data.frame(x = Xc[2], y = g2$y, h = g2$h, label = vapply(g2$id, au_name, ""), ci = au_ci[g2$id], side = "right"),
            data.frame(x = Xc[3], y = g3$y, h = g3$h, label = tolower(g3$id), ci = 10, side = "right"))
write_flows(N3, L3, "threefield", 0.22)

# ------------------------------------------------------------------------------------------------ network class
# nodes: x, y in [0, 1]; size (pt); ci; edges: x, y, u, v (arrow from (x, y) by (u, v)), shortened at both ends
write_network <- function(nodes, edges, name, n_labels = Inf, W = 470, H = 215, label_fun = identity, directed = FALSE,
                          size_range = c(1.6, 5)) {
  nx <- (nodes$x - min(nodes$x)) / max(diff(range(nodes$x)), 1e-9); ny <- (nodes$y - min(nodes$y)) / max(diff(range(nodes$y)), 1e-9)
  s <- sqrt(nodes$deg); size <- size_range[1] + (s - min(s)) / max(diff(range(s)), 1e-9) * diff(size_range)
  wdat(data.frame(x = nx, y = ny, size = size, ci = nodes$ci), paste0(name, "_nodes"))
  a <- match(edges$from, nodes$id); b <- match(edges$to, nodes$id); ok <- !is.na(a) & !is.na(b) & a != b
  a <- a[ok]; b <- b[ok]
  dxp <- (nx[b] - nx[a]) * W; dyp <- (ny[b] - ny[a]) * H; len <- pmax(sqrt(dxp^2 + dyp^2), 1e-9)
  sa <- if (directed) (size[a] + 1) / len else 0; sb <- if (directed) (size[b] + 1.5) / len else 0
  wdat(data.frame(x = nx[a] + (nx[b] - nx[a]) * sa, y = ny[a] + (ny[b] - ny[a]) * sa,
                  u = (nx[b] - nx[a]) * (1 - sa - sb), v = (ny[b] - ny[a]) * (1 - sa - sb), w = edges$w[ok]), paste0(name, "_edges"))
  keep <- head(order(-nodes$deg), min(n_labels, nrow(nodes)))
  lab <- label_fun(nodes$name[keep])
  pl <- place_labels(nx[keep] * W, ny[keep] * H, size[keep], text_w(lab, 3.0), 6.5, W, H, order = seq_along(keep))
  wdat(data.frame(x = nx[keep], y = ny[keep], label = tex(lab), pl), paste0(name, "_labels"))
  if (name != "hist") wmeta(name, W = W, H = H, ncomm = length(unique(nodes$ci)), nodes = nrow(nodes), edges = sum(ok))
}
net_in <- function(n) { V <- exp_csv(paste0(n, "_nodes.csv")); E <- exp_csv(paste0(n, "_edges.csv")); V$ci <- (V$community - 1) %% 10; list(V = V, E = E) }
z <- net_in("cooc");           write_network(z$V, z$E, "cooc", n_labels = 32)
ref_lab <- function(s) { m <- regmatches(s, regexec("^(.*?) ([a-z]+) (\\d{4})(-\\d+)?$", s)); vapply(seq_along(s), function(i) {
  x <- m[[i]]; if (length(x) >= 4) paste(title_case(x[2]), x[4]) else s[i] }, "") }
z <- net_in("cocit_refs");     write_network(z$V, z$E, "cocit_refs", n_labels = 30, label_fun = ref_lab)
au_lab <- function(s) { p <- strsplit(s, " "); vapply(p, function(x) paste(title_case(paste(head(x, -1), collapse = " ")), toupper(tail(x, 1))), "") }
z <- net_in("collab_authors"); write_network(z$V, z$E, "collab_authors", n_labels = 47, label_fun = au_lab, size_range = c(1.4, 3.6))

# historiograph: documents cited at least twice inside the corpus and all the documents that cite them
Hd <- exp_csv("hist_data.csv"); Hl <- exp_csv("hist_links.csv"); Hl <- Hl[Hl$citing != Hl$cited, ]
keep <- Hd$Paper[Hd$LCS >= 2]
Hl <- Hl[Hl$cited %in% keep, ]
ids <- sort(unique(c(keep, Hl$citing, Hl$cited)))
g <- igraph::graph_from_data_frame(Hl[, c("citing", "cited")], vertices = data.frame(name = ids))
yr <- Hd$Year[match(ids, Hd$Paper)]
jit <- (vapply(ids, function(s) sum(utf8ToInt(s)) %% 50, 0) / 50 - 0.5) * 0.5
set.seed(P$seed)                                    # x fixed at the publication year; the layout only chooses y
lay <- igraph::layout_with_fr(igraph::as.undirected(g), minx = yr + jit, maxx = yr + jit, niter = 3000)
sets <- M$SETS[match(sub(" DOI.*$", "", ids), M$SR)]; sets[is.na(sets)] <- "Q0"
set_ci <- c(Q0 = 0, Q1 = 1, Q2 = 2, "Q0+Q1" = 3, "Q0+Q2" = 5, "Q1+Q2" = 4)[sets]
lcs <- Hd$LCS[match(ids, Hd$Paper)]
hl <- function(s) { m <- regmatches(s, regexec("^([^ ,]+)[^,]*, (\\d{4})", s)); vapply(m, function(x) paste(title_case(x[2]), x[3]), "") }
write_network(data.frame(id = ids, name = ids, x = yr + jit, y = lay[, 2], deg = lcs, ci = set_ci),
              data.frame(from = Hl$citing, to = Hl$cited, w = 1), "hist", label_fun = hl,
              directed = TRUE, size_range = c(1.8, 4.6))
# year ticks in the normalised x coordinate of the historiograph
yrs <- range(yr); yt <- seq(yrs[1], yrs[2]); xr <- range(yr + jit)
wmeta("hist", W = 470, H = 215, xticks = sprintf("{%s}", paste(num((yt - xr[1]) / diff(xr)), collapse = ",")), xticklabels = sprintf("{%s}", paste(yt, collapse = ",")),
      xmin = (yrs[1] - 0.5 - xr[1]) / diff(xr), xmax = (yrs[2] + 0.5 - xr[1]) / diff(xr))
used <- sort(unique(sets)); wdat(data.frame(ci = set_ci[used], label = tex(ifelse(used %in% names(LB$query_sets), unlist(LB$query_sets)[used], used))), "hist_sets")

# ------------------------------------------------------------------------------------------------ prisma class
pc <- tab_csv("prisma_counts.csv"); cs <- tab_csv("corpus_sets.csv")
g <- function(k) pc$n[startsWith(pc$item, k)][1]
wmeta("prisma", qzero = g("Records identified, Scopus Q0"), qone = g("Records identified, Scopus Q1"), qtwo = g("Records identified, Scopus Q2"),
      total = g("Records identified, Scopus total"), wos = g("Records identified, Web"), dup = g("Duplicate records removed"),
      screened = g("Records screened"), eone = g("Records excluded: E1"), etwo = g("Records excluded: E2"), ethree = g("Records excluded: E3"),
      excluded = g("Records excluded: E1") + g("Records excluded: E2") + g("Records excluded: E3"), retained = g("Records retained"),
      dupimport = g("Duplicates removed at import"), included = g("Documents included"),
      onlyQzero = cs$documents[cs$sets == "Q0"], onlyQone = cs$documents[cs$sets == "Q1"], onlyQtwo = cs$documents[cs$sets == "Q2"],
      two = sum(cs$documents[grepl("+", cs$sets, fixed = TRUE)]))

cat("pgfplots data written:", length(list.files(OUT)), "files in", OUT, "\n")
