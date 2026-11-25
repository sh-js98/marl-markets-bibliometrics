# Step 7 - Countries' collaboration world map (redrawn with ggplot2 from the bibliometrix country matrix).
# Input : outputs/exports/country_docs.csv, country_matrix.csv   Output: outputs/figures/fig_worldmap.pdf
source(here::here("scripts/R/_common.R"))
suppressPackageStartupMessages({ library(ggplot2); library(maps) })
d  <- read.csv(file.path(dir_exp, "country_docs.csv"))
Mx <- as.matrix(read.csv(file.path(dir_exp, "country_matrix.csv"), row.names = 1, check.names = FALSE))
fix <- function(x) { x <- tools::toTitleCase(tolower(x)); x[x == "Usa"] <- "USA"; x[x == "United Kingdom"] <- "UK"
                     x[x == "Korea"] <- "South Korea"; x[x == "Russian Federation"] <- "Russia"; x }
d$region <- fix(d$country); rownames(Mx) <- colnames(Mx) <- fix(rownames(Mx))
w <- map_data("world"); w <- w[w$region != "Antarctica", ]
# link end points: capital cities (country centroids fall in the Arctic for some countries)
data(world.cities, package = "maps")
cap <- world.cities[world.cities$capital == 1, ]
cent <- data.frame(region = cap$country.etc, long = cap$long, lat = cap$lat); cent <- cent[!duplicated(cent$region), ]
cent <- rbind(cent, data.frame(region = c("Hong Kong", "South Korea"), long = c(114.2, 127.0), lat = c(22.3, 37.6)))
e <- which(upper.tri(Mx) & Mx > 0, arr.ind = TRUE)
E <- data.frame(a = rownames(Mx)[e[, 1]], b = colnames(Mx)[e[, 2]], w = Mx[e])
E <- merge(merge(E, cent, by.x = "a", by.y = "region"), cent, by.x = "b", by.y = "region", suffixes = c(".a", ".b"))
w$docs <- d$docs[match(w$region, d$region)]
fam <- if ("TeX Gyre Termes" %in% systemfonts::system_fonts()$family) "TeX Gyre Termes" else "serif"
p <- ggplot() + geom_polygon(data = w, aes(long, lat, group = group, fill = docs), colour = "white", linewidth = 0.08) +
  scale_fill_gradientn(colours = c("#cde2fb", "#86b6ef", "#3987e5", "#1c5cab", "#0d366b"), na.value = "#ebebe8",
                       name = "Documents", breaks = c(1, 10, 20, 30)) +
  geom_curve(data = E, aes(x = long.a, y = lat.a, xend = long.b, yend = lat.b), colour = "#eb6834", linewidth = 0.45, alpha = 0.8, curvature = 0.18) +
  coord_quickmap(xlim = c(-150, 160), ylim = c(-50, 75)) + theme_void(base_family = fam, base_size = 8) +
  theme(legend.position = c(0.09, 0.3), legend.key.height = unit(7, "pt"), legend.key.width = unit(6, "pt"))
# R's pdf() device (Times) instead of cairo_pdf: its output is reproducible once the
# creation and modification dates are fixed (cairo embeds run-dependent bytes).
f_pdf <- file.path(dir_fig, "fig_worldmap.pdf")
ggsave(f_pdf, p + theme(text = element_text(family = "Times")), width = 3.5, height = 2.0, device = pdf)
r <- readBin(f_pdf, "raw", file.size(f_pdf))
for (key in c("/CreationDate (D:", "/ModDate (D:")) for (pos in grepRaw(key, r, fixed = TRUE, all = TRUE)) {
  start <- pos + nchar(key); r[start:(start + 13)] <- charToRaw("20261125000000")
}
writeBin(r, f_pdf)
ggsave(file.path(dir_fig, "fig_worldmap.png"), p, width = 7, height = 4, dpi = 200, bg = "white")
cat("countries:", nrow(d), " links drawn:", nrow(E), "\n")
