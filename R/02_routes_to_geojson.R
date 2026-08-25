# Join GTFS routes, trips, and shapes into route-variant line geometries.

if (!exists("project_root", mode = "function")) {
  args <- commandArgs(trailingOnly = FALSE)
  script_path <- sub("^--file=", "", grep("^--file=", args, value = TRUE)[[1L]])
  source(file.path(dirname(normalizePath(script_path)), "utils.R"))
}
root <- project_root()

convert_routes <- function(
    routes_input = file.path(root, "data-raw", "routes.txt"),
    trips_input = file.path(root, "data-raw", "trips.txt"),
    shapes_input = file.path(root, "data-raw", "shapes.txt"),
    output = file.path(root, "data", "routes.geojson")) {
  check_packages(c("readr", "sf"))
  lapply(c(routes_input, trips_input, shapes_input), assert_file)

  routes <- readr::read_csv(
    routes_input,
    col_types = readr::cols(.default = readr::col_character()),
    na = c("", "NA"),
    show_col_types = FALSE,
    progress = FALSE
  )
  trips <- readr::read_csv(
    trips_input,
    col_types = readr::cols(.default = readr::col_character()),
    na = c("", "NA"),
    show_col_types = FALSE,
    progress = FALSE
  )
  shapes <- readr::read_csv(
    shapes_input,
    col_types = readr::cols(
      .default = readr::col_skip(),
      shape_id = readr::col_character(),
      shape_pt_lat = readr::col_double(),
      shape_pt_lon = readr::col_double(),
      shape_pt_sequence = readr::col_integer()
    ),
    show_col_types = FALSE,
    progress = FALSE
  )

  required_route_cols <- c("route_id")
  required_trip_cols <- c("route_id", "trip_id", "direction_id", "shape_id")
  if (!all(required_route_cols %in% names(routes))) {
    stop("routes.txt is missing route_id.", call. = FALSE)
  }
  if (!all(required_trip_cols %in% names(trips))) {
    stop(
      "trips.txt must contain route_id, trip_id, direction_id, and shape_id.",
      call. = FALSE
    )
  }

  invalid <- is.na(shapes$shape_id) |
    is.na(shapes$shape_pt_sequence) |
    is.na(shapes$shape_pt_lat) |
    is.na(shapes$shape_pt_lon) |
    shapes$shape_pt_lat < -90 |
    shapes$shape_pt_lat > 90 |
    shapes$shape_pt_lon < -180 |
    shapes$shape_pt_lon > 180

  if (any(invalid)) {
    stop(
      sum(invalid),
      " shape point(s) have missing or invalid identifiers, sequence, or coordinates.",
      call. = FALSE
    )
  }

  shapes <- shapes[order(shapes$shape_id, shapes$shape_pt_sequence), ]
  point_groups <- split(seq_len(nrow(shapes)), shapes$shape_id)
  too_short <- names(point_groups)[lengths(point_groups) < 2L]
  if (length(too_short) > 0L) {
    stop(
      "Every shape needs at least two points. Invalid shape_id(s): ",
      paste(utils::head(too_short, 10L), collapse = ", "),
      call. = FALSE
    )
  }

  shape_geometry <- lapply(point_groups, function(index) {
    coordinates <- as.matrix(
      shapes[index, c("shape_pt_lon", "shape_pt_lat")]
    )
    sf::st_linestring(coordinates, dim = "XY")
  })
  shapes_sf <- sf::st_sf(
    shape_id = names(point_groups),
    geometry = sf::st_sfc(shape_geometry, crs = 4326)
  )

  trip_routes <- merge(
    trips,
    routes,
    by = "route_id",
    all.x = TRUE,
    sort = FALSE
  )
  route_lines <- merge(
    shapes_sf,
    trip_routes,
    by = "shape_id",
    all.y = TRUE,
    sort = FALSE
  )

  missing_geometry <- sf::st_is_empty(route_lines) |
    is.na(sf::st_dimension(route_lines))
  if (any(missing_geometry)) {
    stop(
      sum(missing_geometry),
      " trip record(s) could not be matched to a shape geometry.",
      call. = FALSE
    )
  }

  route_lines <- route_lines[order(
    route_lines$route_id,
    route_lines$direction_id,
    route_lines$trip_id
  ), ]

  dir.create(dirname(output), recursive = TRUE, showWarnings = FALSE)
  sf::st_write(
    route_lines,
    output,
    driver = "GeoJSON",
    delete_dsn = TRUE,
    quiet = TRUE,
    layer_options = "COORDINATE_PRECISION=6"
  )

  message("Wrote ", nrow(route_lines), " route features to ", output)
  invisible(route_lines)
}

if (sys.nframe() == 0L) {
  convert_routes()
}
