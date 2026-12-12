# Minimal OpenRefine client (HTTP API of OpenRefine 3.x) used to run the cleaning without clicking.
# Every call here is something the GUI does too, so the operation history it builds can be replayed by hand:
# open the project in OpenRefine, Undo / Redo -> Apply..., paste openrefine/operations.json.
#
#   or_up()                         is an OpenRefine server listening? (default http://127.0.0.1:3333)
#   or_create(tsv, name)            new project from a TSV file, all cells kept as text   -> project id
#   or_apply(pid, ops)              apply a list of operations (parsed operations.json)
#   or_clusters(pid, col, ...)      the clusters the "Cluster and edit" dialog would show
#   or_history(pid)                 the project's operation history, in the format of Undo / Redo -> Extract...
#   or_export(pid, out, "tsv")      export the rows (what File -> Export -> Tab-separated value does)
#   or_delete(pid)

OR_URL <- Sys.getenv("OPENREFINE_URL", "http://127.0.0.1:3333")
ENGINE <- list(facets = list(), mode = "row-based")

or_up <- function() {
  ok <- tryCatch(httr::status_code(httr::GET(paste0(OR_URL, "/command/core/get-version"), httr::timeout(3))) == 200,
                 error = function(e) FALSE)
  isTRUE(ok)
}
js <- function(r) jsonlite::fromJSON(httr::content(r, as = "text", encoding = "UTF-8"), simplifyVector = FALSE)
or_token <- function() js(httr::GET(paste0(OR_URL, "/command/core/get-csrf-token")))$token
or_post <- function(cmd, query = list(), body = list(), encode = "form") {
  r <- httr::POST(paste0(OR_URL, "/command/core/", cmd), query = c(query, list(csrf_token = or_token())),
                  body = body, encode = encode)
  httr::stop_for_status(r, paste("OpenRefine", cmd))
  r
}
or_create <- function(tsv, name) {
  opts <- list(encoding = "UTF-8", separator = "\t", ignoreLines = -1, headerLines = 1, skipDataLines = 0,
               limit = -1, storeBlankRows = TRUE, guessCellValueTypes = FALSE, processQuotes = FALSE,
               storeBlankCellsAsNulls = TRUE, includeFileSources = FALSE, projectName = name)
  r <- httr::POST(paste0(OR_URL, "/command/core/create-project-from-upload"),
                  query = list(csrf_token = or_token()),
                  body = list(`project-file` = httr::upload_file(tsv, type = "text/tab-separated-values"),
                              `project-name` = name, format = "text/line-based/*sv",
                              options = jsonlite::toJSON(opts, auto_unbox = TRUE)),
                  encode = "multipart", httr::config(followlocation = 0L))
  loc <- httr::headers(r)$location
  if (is.null(loc)) stop("OpenRefine did not create the project (HTTP ", httr::status_code(r), ")")
  sub(".*project=([0-9]+).*", "\\1", loc)
}
or_apply <- function(pid, ops) {
  r <- or_post("apply-operations", list(project = pid),
               list(operations = jsonlite::toJSON(ops, auto_unbox = TRUE, null = "null", digits = NA)))
  res <- js(r)
  if (!identical(res$code, "ok") && !identical(res$code, "pending")) stop("apply-operations: ", jsonlite::toJSON(res, auto_unbox = TRUE))
  # operations run asynchronously; wait until the project has no pending process
  repeat {
    p <- js(httr::GET(paste0(OR_URL, "/command/core/get-processes"), query = list(project = pid)))
    if (!length(p$processes)) break
    Sys.sleep(0.2)
  }
  invisible(res)
}
or_clusters <- function(pid, col, type = "binning", fun = "fingerprint", params = list()) {
  cl <- list(type = type, `function` = fun, column = col, params = if (length(params)) params else structure(list(), names = character()))
  r <- or_post("compute-clusters", list(project = pid),
               list(engine = jsonlite::toJSON(ENGINE, auto_unbox = TRUE),
                    clusterer = jsonlite::toJSON(cl, auto_unbox = TRUE)))
  x <- js(r)
  if (!is.null(x$clusters)) x <- x$clusters
  lapply(x, function(k) data.frame(v = vapply(k, `[[`, "", "v"), c = vapply(k, function(e) as.integer(e$c), 0L)))
}
or_history <- function(pid) {
  h <- js(httr::GET(paste0(OR_URL, "/command/core/get-operations"), query = list(project = pid)))
  lapply(h$entries, `[[`, "operation")
}
or_export <- function(pid, out, format = "tsv") {
  r <- httr::POST(paste0(OR_URL, "/command/core/export-rows/", basename(out)),
                  query = list(csrf_token = or_token()), body = list(project = pid, format = format, engine = jsonlite::toJSON(ENGINE, auto_unbox = TRUE)),
                  encode = "form")
  httr::stop_for_status(r, "OpenRefine export")
  writeBin(httr::content(r, as = "raw"), out)
  invisible(out)
}
or_delete <- function(pid) invisible(or_post("delete-project", list(), list(project = pid)))

# ------------------------------------------------------------------------------- operation builders (GUI JSON)
op_split <- function(col, sep, key = "PT") list(op = "core/multivalued-cell-split", columnName = col, keyColumnName = key,
  mode = "separator", separator = sep, regex = FALSE, description = sprintf("Split multi-valued cells in column %s", col))
op_join <- function(col, sep, key = "PT") list(op = "core/multivalued-cell-join", columnName = col, keyColumnName = key,
  separator = sep, description = sprintf("Join multi-valued cells in column %s", col))
op_transform <- function(col, grel, what) list(op = "core/text-transform", engineConfig = ENGINE, columnName = col,
  expression = paste0("grel:", grel), onError = "keep-original", `repeat` = FALSE, repeatCount = 10,
  description = sprintf("Text transform on cells in column %s (%s)", col, what))
op_mass_edit <- function(col, edits, what) list(op = "core/mass-edit", engineConfig = ENGINE, columnName = col,
  expression = "value",
  edits = lapply(edits, function(e) list(from = as.list(e$from), fromBlank = FALSE, fromError = FALSE, to = e$to)),
  description = sprintf("Mass edit cells in column %s (%s)", col, what))
