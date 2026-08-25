# Main entry point: rebuild every derived spatial dataset.

args <- commandArgs(trailingOnly = FALSE)
file_arg <- grep("^--file=", args, value = TRUE)
if (length(file_arg) == 0L) {
  stop("Run this script with Rscript.", call. = FALSE)
}
root <- dirname(dirname(normalizePath(
  sub("^--file=", "", file_arg[[1L]]),
  mustWork = TRUE
)))

source(file.path(root, "R", "utils.R"))
source(file.path(root, "R", "01_stops_to_geojson.R"))
source(file.path(root, "R", "02_routes_to_geojson.R"))

convert_stops()
convert_routes()
