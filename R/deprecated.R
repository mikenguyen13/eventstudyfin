#' Deprecated Vietnam-specific data functions
#'
#' @description
#' `r lifecycle::badge("deprecated")`
#'
#' These functions were deprecated in eventstudyfin 1.0.0 in favour of
#' country-neutral equivalents that work for any exchange:
#'
#' * `es_source_vn()` -> [es_source_tables()] (or [es_source_files()],
#'   [es_source_s3()], [es_source_datacore()] with `exchange = "HOSE"`)
#' * `vn_files()`, `vn_s3()`, `vn_datacore()` -> [es_source_files()],
#'   [es_source_s3()], [es_source_datacore()]
#' * `vn_prices()` -> [es_prices()]
#' * `vn_columns()` -> [es_columns()]
#' * `vn_index_symbols()` -> `es_exchange("HOSE")$index_symbols` and
#'   [es_exchanges()]
#' * `vn_example_files()` -> [es_example_files()]
#' * `vn_limit_hits()` -> [es_limit_hits()]
#'
#' The old backends (`vn_files()` and friends) still return a function of a
#' table name, which [es_source_tables()] accepts as `read`.
#'
#' @param backend A function of a table name, e.g. from `vn_files()`.
#' @param event_codes,market,factors,columns,buffer_days See
#'   [es_source_tables()].
#' @param dir,bucket,tables,list_keys,read_object,start,end,symbols,collect
#'   See [es_source_files()].
#' @param indices Keep index symbols?
#' @param prices,exchange,limits,tolerance See [es_limit_hits()].
#' @param ... Passed to the replacement.
#' @return As the replacement.
#' @keywords internal
#' @name vn_deprecated
NULL

vn_index_set <- c("VNINDEX", "HNXINDEX", "VN30")

#' @rdname vn_deprecated
#' @export
es_source_vn <- function(backend, event_codes = NULL, market = "VNINDEX", factors = NULL,
                         columns = es_columns(), buffer_days = 420L) {
  lifecycle::deprecate_warn("1.0.0", "es_source_vn()", "es_source_tables()")
  es_source_tables(backend,
    columns = columns, event_codes = event_codes, market = market,
    index_symbols = vn_index_set, factors = factors, buffer_days = buffer_days,
    name = "vn", label = "Vietnam daily prices and events"
  )
}

#' @rdname vn_deprecated
#' @export
vn_files <- function(dir, tables = list(prices = "prices", events = "events")) {
  lifecycle::deprecate_warn("1.0.0", "vn_files()", "es_source_files()")
  files_reader(dir, tables)
}

#' @rdname vn_deprecated
#' @export
vn_s3 <- function(bucket, tables = list(prices = "prices/", events = "events/"),
                  list_keys = NULL, read_object = NULL) {
  lifecycle::deprecate_warn("1.0.0", "vn_s3()", "es_source_s3()")
  s3_reader(bucket, tables, list_keys, read_object)
}

#' @rdname vn_deprecated
#' @export
vn_datacore <- function(tables = list(prices = "dataset_historical_price", events = "dataset_stock_events"),
                        start = NULL, end = NULL, symbols = NULL, collect = NULL) {
  lifecycle::deprecate_warn("1.0.0", "vn_datacore()", "es_source_datacore()")
  datacore_reader(tables, start, end, symbols, collect, vn_index_set)
}

#' @rdname vn_deprecated
#' @export
vn_prices <- function(backend, columns = es_columns(), indices = FALSE) {
  lifecycle::deprecate_warn("1.0.0", "vn_prices()", "es_prices()")
  es_prices(es_source_tables(backend, columns = columns, index_symbols = vn_index_set), indices = indices)
}

#' @rdname vn_deprecated
#' @export
vn_columns <- function(...) {
  lifecycle::deprecate_warn("1.0.0", "vn_columns()", "es_columns()")
  es_columns(...)
}

#' @rdname vn_deprecated
#' @export
vn_index_symbols <- function() {
  lifecycle::deprecate_warn("1.0.0", "vn_index_symbols()", I("es_exchange(\"HOSE\")$index_symbols"))
  vn_index_set
}

#' @rdname vn_deprecated
#' @export
vn_example_files <- function(...) {
  lifecycle::deprecate_warn("1.0.0", "vn_example_files()", "es_example_files()")
  es_example_files("VN", ...)
}

#' @rdname vn_deprecated
#' @export
vn_limit_hits <- function(prices, exchange, limits = c(HOSE = 0.07, HNX = 0.10, UPCOM = 0.15),
                          tolerance = 0.005) {
  lifecycle::deprecate_warn("1.0.0", "vn_limit_hits()", "es_limit_hits()")
  es_limit_hits(prices, exchange, limits = limits, tolerance = tolerance)
}
