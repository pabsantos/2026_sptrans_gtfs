# Shared helpers for the GTFS conversion scripts.

project_root <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  file_arg <- grep("^--file=", args, value = TRUE)

  if (length(file_arg) == 0L) {
    return(normalizePath(".", mustWork = TRUE))
  }

  script_path <- sub("^--file=", "", file_arg[[1L]])
  dirname(dirname(normalizePath(script_path, mustWork = TRUE)))
}

check_packages <- function(packages) {
  missing <- packages[
    !vapply(packages, requireNamespace, logical(1), quietly = TRUE)
  ]

  if (length(missing) > 0L) {
    stop(
      "Install the missing R package(s) before continuing: ",
      paste(missing, collapse = ", "),
      call. = FALSE
    )
  }
}

assert_file <- function(path) {
  if (!file.exists(path)) {
    stop("Required input file not found: ", path, call. = FALSE)
  }
}

