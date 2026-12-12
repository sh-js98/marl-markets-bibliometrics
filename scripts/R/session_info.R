# Record the software versions of a run (part of the reproducible material of the paper).
# Output: outputs/session_info.txt
source(here::here("scripts/R/_common.R"))
or_version <- tryCatch({ source(here("scripts/R/lib/openrefine.R")); if (or_up()) js(httr::GET(paste0(OR_URL, "/command/core/get-version")))$full_version else "not running" },
                       error = function(e) "not running")
out <- c(sprintf("bibliometrix %s", packageVersion("bibliometrix")), sprintf("OpenRefine %s", or_version), "",
         capture.output(sessionInfo()))
writeLines(out, here("outputs/session_info.txt")); cat(head(out, 4), sep = "\n")
