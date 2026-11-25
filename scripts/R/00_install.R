# Step 0 - Install the R packages at the versions recorded in renv.lock.
# Run once from the repository root:  Rscript scripts/R/00_install.R
# (Positron / RStudio: open marl-markets-bibliometrics.Rproj and run this file.)
if (!requireNamespace("renv", quietly = TRUE)) install.packages("renv", repos = "https://cloud.r-project.org")
renv::restore(lockfile = "renv.lock", prompt = FALSE)
# Without renv, the minimum set is:
# install.packages(c("bibliometrix", "here", "yaml", "igraph", "ggplot2", "maps", "systemfonts", "knitr", "rmarkdown"))
