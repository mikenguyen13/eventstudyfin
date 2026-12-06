# Offline: synthetic files and injected S3 and DataCore functions replace
# remote services.

test_that("Vietnam files backend feeds a full event study", {
  src <- es_source_vn(vn_files(vn_example_files()), event_codes = "DIV")
  d <- es_data(
    source = src, estimation_window = c(-120, -11), event_window = c(-5, 10),
    min_estimation = 60, quiet = TRUE
  )
  expect_equal(d$spec$source$name, "vn")
  expect_equal(nrow(d$events), 20)
  expect_false(any(d$panel$firm %in% vn_index_symbols()))
  expect_s3_class(d$events$ex_date, "Date")
  expect_true(all(d$events$ex_date > d$events$event_date))
  # Tet days are not in the trading calendar
  expect_false(any(d$calendar >= as.Date("2023-01-20") & d$calendar <= as.Date("2023-01-26")))
  tt <- es_test(es_fit(d), test = "t", window = c(0, 0))
  expect_lt(tt$p_value, 0.01) # injected +3% announcement return
})

test_that("returns use close * adjustment factor (no jump at a split)", {
  raw <- read_table_file(file.path(vn_example_files(), "prices.csv"))
  r <- vn_returns(raw, vn_columns())
  s1 <- raw[raw$symbol == "S01", ]
  adj <- as.numeric(s1$close_price) * as.numeric(s1$adj_ratio)
  expect_equal(r$ret[r$firm == "S01"], adj[-1] / adj[-nrow(s1)] - 1, tolerance = 1e-12)
  naive <- as.numeric(s1$close_price[-1]) / as.numeric(s1$close_price[-nrow(s1)]) - 1
  expect_gt(max(abs(naive)), 0.4) # unadjusted prices halve at the split
  expect_lt(max(abs(r$ret[r$firm == "S01"])), 0.1)
  r2 <- vn_returns(
    data.frame(symbol = "A", date = c("2024-01-02", "2024-01-03"), close_price = c("10", "0.01")),
    vn_columns(adj = NULL)
  )
  expect_equal(r2$ret, -0.99) # floored at -99%
})

test_that("column mapping and date formats are configurable", {
  dir <- vn_example_files()
  p <- read_table_file(file.path(dir, "prices.csv"))
  e <- read_table_file(file.path(dir, "events.csv"))
  names(p)[names(p) == "close_price"] <- "close"
  p$date <- format(as.Date(p$date), "%d/%m/%Y")
  names(e)[names(e) == "date"] <- "announce"
  e$date_exr <- format(as.Date(e$date_exr, "%d/%m/%Y"), "%Y-%m-%d")
  be <- function(table) if (table == "prices") p else e
  cl <- vn_columns(
    close = "close", date_format = "%d/%m/%Y", event_date = "announce",
    ex_date_format = "%Y-%m-%d", record_date = NULL
  )
  d <- es_data(
    source = es_source_vn(be, columns = cl), estimation_window = c(-120, -11),
    min_estimation = 60, quiet = TRUE
  )
  ref <- es_data(
    source = es_source_vn(vn_files(dir)), estimation_window = c(-120, -11),
    min_estimation = 60, quiet = TRUE
  )
  expect_equal(d$panel$ret, ref$panel$ret)
  expect_equal(d$events$ex_date, ref$events$ex_date)
  expect_true(all(is.na(d$events$record_date)))
  expect_error(es_source_vn(be, market = "NOPE", columns = cl)$fetch(), class = "eventstudyfin_error_source")
})

test_that("S3 backend reads partitioned files through injected functions", {
  dir <- vn_example_files()
  full <- read_table_file(file.path(dir, "prices.csv"))
  parts <- split(full, full$symbol %in% c("S01", "S02"))
  be <- vn_s3("bucket",
    tables = list(prices = "px/", events = "ev/"),
    list_keys = function(prefix) paste0(prefix, c("p1.csv", "p2.csv", "readme.txt")),
    read_object = function(k) if (grepl("p1", k)) parts[[1]] else parts[[2]]
  )
  out <- be("prices")
  expect_equal(nrow(out), nrow(full))
  expect_setequal(out$symbol, unique(full$symbol))
})

test_that("DataCore backend maps tables to dataset ids and keeps the index", {
  dir <- vn_example_files()
  files <- list(
    dataset_historical_price = read_table_file(file.path(dir, "prices.csv")),
    dataset_stock_events = read_table_file(file.path(dir, "events.csv"))
  )
  calls <- list()
  collect <- function(id, symbols) {
    calls[[id]] <<- symbols
    x <- tibble::as_tibble(files[[id]])
    if (is.null(symbols)) x else x[x$symbol %in% symbols, ]
  }
  be <- vn_datacore(symbols = c("S01", "S02"), collect = collect)
  d <- es_data(
    source = es_source_vn(be), estimation_window = c(-120, -11), min_estimation = 60,
    quiet = TRUE
  )
  expect_setequal(d$events$firm, c("S01", "S02"))
  expect_true("VNINDEX" %in% calls$dataset_historical_price)
  expect_false("VNINDEX" %in% calls$dataset_stock_events)
  empty <- vn_datacore(collect = function(id, symbols) data.frame())
  expect_error(empty("prices"), class = "eventstudyfin_error_source")
})

test_that("missing DataCore key gives an actionable error", {
  skip_if_not_installed("datacore")
  withr::local_envvar(DATACORE_API_KEY = "")
  err <- expect_error(vn_datacore(), class = "eventstudyfin_error_source")
  expect_match(conditionMessage(err), "DATACORE_API_KEY")
})

test_that("missing S3 credentials give an actionable error without echoing secrets", {
  skip_if_not_installed("aws.s3")
  withr::local_envvar(AWS_ACCESS_KEY_ID = "", AWS_SECRET_ACCESS_KEY = "secret-value")
  err <- expect_error(vn_s3("bucket"), class = "eventstudyfin_error_source")
  expect_match(conditionMessage(err), "AWS_ACCESS_KEY_ID")
  expect_false(grepl("secret-value", conditionMessage(err)))
})

test_that("user-supplied events and factor tables pass through", {
  dir <- vn_example_files()
  ev <- data.frame(firm = c("S01", "S02"), event_date = as.Date(c("2023-05-02", "2023-06-01")))
  rets <- vn_returns(read_table_file(file.path(dir, "prices.csv")), vn_columns())
  fac <- data.frame(date = unique(rets$date), rf = 0.0001)
  src <- es_source_vn(vn_files(dir), factors = fac)
  d <- es_data(
    events = ev, source = src, estimation_window = c(-120, -11), min_estimation = 60,
    quiet = TRUE
  )
  expect_equal(d$events$firm, c("S01", "S02"))
  expect_true(all(c("market", "rf", "mktrf") %in% names(d$panel)))
  expect_error(es_source_vn(backend = "x"), class = "eventstudyfin_error_source")
  expect_error(vn_files(file.path(dir, "nope")), class = "eventstudyfin_error_source")
})

test_that("price-limit hits are flagged per exchange", {
  p <- data.frame(
    firm = c("A", "A", "B", "B", "C"), date = as.Date("2024-01-02") + c(0, 1, 0, 1, 0),
    ret = c(0.068, -0.07, 0.068, 0.0999, 0.2)
  )
  h <- vn_limit_hits(p, c(A = "HOSE", B = "hnx"))
  expect_equal(h$limit_up, c(TRUE, FALSE, FALSE, TRUE, NA))
  expect_equal(h$limit_down, c(FALSE, TRUE, FALSE, FALSE, NA))
  expect_equal(vn_limit_hits(p, "UPCOM")$limit_up, c(FALSE, FALSE, FALSE, FALSE, TRUE))
  expect_equal(vn_limit_hits(p, "HOSE", tolerance = 0)$limit_up, c(FALSE, FALSE, FALSE, TRUE, TRUE))
  expect_error(vn_limit_hits(p, c(A = "LSE")), "No price limit for exchange")
  expect_error(vn_limit_hits(p, c("HOSE", "HNX")), "named by firm")
  be <- vn_files(vn_example_files())
  hits <- vn_limit_hits(vn_prices(be), "HOSE")
  expect_gt(sum(hits$limit_up), 0)
})

test_that("XLSX tables are read as text", {
  skip_if_not_installed("writexl")
  skip_if_not_installed("readxl")
  f <- withr::local_tempfile(fileext = ".xlsx")
  writexl::write_xlsx(data.frame(ticker = "S01", close = 10.5), f)
  expect_equal(read_table_file(f), data.frame(ticker = "S01", close = "10.5"))
})
