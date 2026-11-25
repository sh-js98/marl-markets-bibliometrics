# Shared by every page: knitr::kable tables read from the pipeline outputs (paths from the repository root).
library(knitr)
options(knitr.kable.NA = "")
tab <- function(f) read.csv(file.path("outputs/tables", f), check.names = FALSE, stringsAsFactors = FALSE)
ex  <- function(f) read.csv(file.path("outputs/exports", f), check.names = FALSE, stringsAsFactors = FALSE)
# tidy upper-case Scopus strings for display
clean_title <- function(x) { x <- gsub("<[uU]\\+2013>", "-", x); x <- tolower(x); paste0(toupper(substr(x, 1, 1)), substr(x, 2, nchar(x))) }
country_name <- function(x) { x <- tools::toTitleCase(tolower(x)); x[x == "Usa"] <- "USA"; x[x == "Korea"] <- "South Korea"; x }
fmt <- function(x) format(x, big.mark = ",", trim = TRUE)
mi  <- local({ m <- tab("main_info.csv"); setNames(trimws(m$Results), trimws(m$Description)) })
pc  <- local({ p <- tab("prisma_counts.csv"); setNames(p$n, p$item) })
