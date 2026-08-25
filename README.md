# SPTrans GTFS spatial data

This repository contains an SPTrans GTFS Schedule feed and reproducible R scripts that convert its stops and route shapes to GeoJSON. Raw source files live in `data-raw/`; generated spatial files live in `data/`.

## Repository layout

```text
.
├── data-raw/              # Original GTFS text files
├── data/                  # Generated GeoJSON files
├── R/                     # Conversion scripts
└── README.md
```

## Generated data

All geometries use longitude/latitude coordinates in WGS 84 (`EPSG:4326`). GeoJSON coordinates are written with six decimal places.

| File | Geometry | Features | Description |
| --- | --- | ---: | --- |
| `data/stops.geojson` | Point | 22,205 | One feature per GTFS stop. Properties are `stop_id`, `stop_name`, `stop_desc`, `stop_lat`, and `stop_lon`. |
| `data/routes.geojson` | LineString | 2,270 | One feature per GTFS trip/shape, with trip and route properties joined from `trips.txt` and `routes.txt`. This preserves separate directional route variants. |

`routes.geojson` represents 1,324 unique `route_id` values. The source contains 1,359 route records, but 35 are not referenced by any trip and therefore have no shape from which to construct line geometry. Every one of the 2,270 trips in this feed has a matching shape.

Route properties are `shape_id`, `route_id`, `service_id`, `trip_id`, `trip_headsign`, `direction_id`, `agency_id`, `route_short_name`, `route_long_name`, `route_type`, `route_color`, and `route_text_color`.

## Raw GTFS data

The files in `data-raw/` are retained unchanged from the source feed. Counts below exclude each file's header row.

| File | Records | Contents |
| --- | ---: | --- |
| `agency.txt` | 1 | Transit agency name, website, language, and time zone. |
| `calendar.txt` | 6 | Weekly service patterns and their date range. |
| `fare_attributes.txt` | 6 | Fare prices, currency, payment, and transfer rules. |
| `fare_rules.txt` | 5,420 | Associations between fares and routes. |
| `frequencies.txt` | 40,356 | Headway-based service periods for trips. |
| `routes.txt` | 1,359 | Route identifiers, names, modes, and display colors. |
| `shapes.txt` | 1,140,376 | Ordered longitude/latitude vertices for 2,270 shapes. |
| `stop_times.txt` | 99,065 | Stop sequence and scheduled time information for trips. |
| `stops.txt` | 22,205 | Stop identifiers, names, and coordinates. |
| `trips.txt` | 2,270 | Route, service, direction, and shape associations for trips. |

The service calendars in this feed cover 1 October 2023 through 1 March 2027. Times use the agency time zone, `America/Sao_Paulo`.

## R scripts

| Script | Purpose |
| --- | --- |
| `R/utils.R` | Locates the project root, checks package dependencies, and validates required input paths. |
| `R/01_stops_to_geojson.R` | Validates stop coordinates, converts stops to `sf` points, and writes `data/stops.geojson`. |
| `R/02_routes_to_geojson.R` | Sorts shape vertices by sequence, constructs one line per shape, joins trip and route attributes, validates geometry matches, and writes `data/routes.geojson`. |
| `R/main.R` | Main entry point; runs both conversions in order. |

The route conversion intentionally writes a feature for every trip/shape instead of selecting one geometry per `route_id`. In this feed each route and direction uses one shape, so this retains both directions and all one-direction services without making an arbitrary choice.

## Rebuild the GeoJSON files

R 4.x and the `readr` and `sf` packages are required. Install the packages if needed:

```r
install.packages(c("readr", "sf"))
```

From the repository root, rebuild both outputs with:

```sh
Rscript R/main.R
```

To rebuild only one dataset:

```sh
Rscript R/01_stops_to_geojson.R
Rscript R/02_routes_to_geojson.R
```

Each script validates required inputs and coordinates before replacing its corresponding GeoJSON output. The scripts resolve paths relative to their own location, so they may also be invoked from outside the repository root.
