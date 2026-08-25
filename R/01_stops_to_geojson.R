# Convert GTFS stops.txt into an RFC 7946-compatible point GeoJSON file.

if (!exists("project_root", mode = "function")) {
  args <- commandArgs(trailingOnly = FALSE)
  script_path <- sub("^--file=", "", grep("^--file=", args, value = TRUE)[[1L]])
  source(file.path(dirname(normalizePath(script_path)), "utils.R"))
}
root <- project_root()

convert_stops <- function(
    input = file.path(root, "data-raw", "stops.txt"),
    output = file.path(root, "data", "stops.geojson")) {
  check_packages(c("readr", "sf"))
  assert_file(input)

  stops <- readr::read_csv(
    input,
    col_types = readr::cols(
      .default = readr::col_character(),
      stop_lat = readr::col_double(),
      stop_lon = readr::col_double()
    ),
    na = c("", "NA"),
    show_col_types = FALSE,
    progress = FALSE
  )

  invalid <- is.na(stops$stop_lat) |
    is.na(stops$stop_lon) |
    stops$stop_lat < -90 |
    stops$stop_lat > 90 |
    stops$stop_lon < -180 |
    stops$stop_lon > 180

  if (any(invalid)) {
    stop(
      sum(invalid),
      " stop record(s) have missing or invalid coordinates.",
      call. = FALSE
    )
  }

  stops_sf <- sf::st_as_sf(
    stops,
    coords = c("stop_lon", "stop_lat"),
    crs = 4326,
    remove = FALSE
  )

  dir.create(dirname(output), recursive = TRUE, showWarnings = FALSE)
  sf::st_write(
    stops_sf,
    output,
    driver = "GeoJSON",
    delete_dsn = TRUE,
    quiet = TRUE,
    layer_options = "COORDINATE_PRECISION=6"
  )

  message("Wrote ", nrow(stops_sf), " stop features to ", output)
  invisible(stops_sf)
}

if (sys.nframe() == 0L) {
  convert_stops()
}
