# All data-source tests run offline: synthetic files, injected S3 functions,
# fake downloads and an in-memory SQLite database replace remote services.

test_that("Vietnam files backend feeds a full event study", {
  src <- es_source_vn(vn_files(vn_example_files()), event_codes = "DIV")
  d <- es_data(source = src, estimation_window = c(-120, -11), event_window = c(-5, 10),
               min_estimation = 60, quiet = TRUE)
  expect_equal(d$spec$source$name, "vn")
  expect_equal(nrow(d$events), 20)
  expect_false(any(d$panel$firm %in% vn_index_symbols()))
  expect_s3_class(d$events$ex_date, "Date")
  expect_true(all(d$events$ex_date > d$events$event_date))
  # Tet days are not in the trading calendar
  expect_false(any(d$calendar >= as.Date("2023-01-20") & d$calendar <= as.Date("2023-01-26")))
  tt <- es_test(es_fit(d), test = "t", window = c(0, 0))
  expect_lt(tt$p_value, 0.01)   # injected +3% announcement return
})

test_that("returns use close * adjustment factor (no jump at a split)", {
  raw <- read_table_file(file.path(vn_example_files(), "prices.csv"))
  r <- vn_returns(raw, vn_columns())
  s1 <- raw[raw$symbol == "S01", ]
  adj <- as.numeric(s1$close_price) * as.numeric(s1$adj_ratio)
  expect_equal(r$ret[r$firm == "S01"], adj[-1] / adj[-nrow(s1)] - 1, tolerance = 1e-12)
  naive <- as.numeric(s1$close_price[-1]) / as.numeric(s1$close_price[-nrow(s1)]) - 1
  expect_gt(max(abs(naive)), 0.4)                  # unadjusted prices halve at the split
  expect_lt(max(abs(r$ret[r$firm == "S01"])), 0.1)
  r2 <- vn_returns(data.frame(symbol = "A", date = c("2024-01-02", "2024-01-03"), close_price = c("10", "0.01")),
                   vn_columns(adj = NULL))
  expect_equal(r2$ret, -0.99)                      # floored at -99%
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
  cl <- vn_columns(close = "close", date_format = "%d/%m/%Y", event_date = "announce",
                   ex_date_format = "%Y-%m-%d", record_date = NULL)
  d <- es_data(source = es_source_vn(be, columns = cl), estimation_window = c(-120, -11),
               min_estimation = 60, quiet = TRUE)
  ref <- es_data(source = es_source_vn(vn_files(dir)), estimation_window = c(-120, -11),
                 min_estimation = 60, quiet = TRUE)
  expect_equal(d$panel$ret, ref$panel$ret)
  expect_equal(d$events$ex_date, ref$events$ex_date)
  expect_true(all(is.na(d$events$record_date)))
  expect_error(es_source_vn(be, market = "NOPE", columns = cl)$fetch(), class = "eventstudyfin_error_source")
})

test_that("S3 backend reads partitioned files through injected functions", {
  dir <- vn_example_files()
  full <- read_table_file(file.path(dir, "prices.csv"))
  parts <- split(full, full$symbol %in% c("S01", "S02"))
  be <- vn_s3("bucket", tables = list(prices = "px/", events = "ev/"),
              list_keys = function(prefix) paste0(prefix, c("p1.csv", "p2.csv", "readme.txt")),
              read_object = function(k) if (grepl("p1", k)) parts[[1]] else parts[[2]])
  out <- be("prices")
  expect_equal(nrow(out), nrow(full))
  expect_setequal(out$symbol, unique(full$symbol))
})

test_that("DataCore backend maps tables to dataset ids and keeps the index", {
  dir <- vn_example_files()
  files <- list(dataset_historical_price = read_table_file(file.path(dir, "prices.csv")),
                dataset_stock_events = read_table_file(file.path(dir, "events.csv")))
  calls <- list()
  collect <- function(id, symbols) {
    calls[[id]] <<- symbols
    x <- tibble::as_tibble(files[[id]])
    if (is.null(symbols)) x else x[x$symbol %in% symbols, ]
  }
  be <- vn_datacore(symbols = c("S01", "S02"), collect = collect)
  d <- es_data(source = es_source_vn(be), estimation_window = c(-120, -11), min_estimation = 60,
               quiet = TRUE)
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
  d <- es_data(events = ev, source = src, estimation_window = c(-120, -11), min_estimation = 60,
               quiet = TRUE)
  expect_equal(d$events$firm, c("S01", "S02"))
  expect_true(all(c("market", "rf", "mktrf") %in% names(d$panel)))
  expect_error(es_source_vn(backend = "x"), class = "eventstudyfin_error_source")
  expect_error(vn_files(file.path(dir, "nope")), class = "eventstudyfin_error_source")
})

test_that("es_french_factors converts percent, dates and merges datasets", {
  fake <- function(name) {
    data <- if (grepl("Mom", name)) {
      data.frame(date = c(20240102, 20240103), Mom = c(0.5, -0.2))
    } else {
      data.frame(date = c(20240102, 20240103), `Mkt-RF` = c(1.2, -0.4), SMB = c(0.1, 0.2),
                 HML = c(-0.3, 0.0), RF = c(0.02, 0.02), check.names = FALSE)
    }
    list(subsets = tibble::tibble(name = "main", data = list(data)))
  }
  ff <- es_french_factors(c("ff3_daily", "mom_daily"), download = fake)
  expect_equal(ff$date, as.Date(c("2024-01-02", "2024-01-03")))
  expect_equal(ff$mktrf, c(0.012, -0.004))
  expect_equal(ff$umd, c(0.005, -0.002))
  expect_equal(ff$market, ff$mktrf + ff$rf)
  monthly <- function(name) list(subsets = tibble::tibble(name = "m", data = list(
    data.frame(date = c(202401, 202402), `Mkt-RF` = 1, RF = 0.1, check.names = FALSE))))
  expect_equal(es_french_factors("ff3_monthly", download = monthly)$date,
               as.Date(c("2024-01-31", "2024-02-29")))
  expect_error(es_french_factors("ff7"), class = "eventstudyfin_error_input")
})

test_that("CRSP source works over DBI and merges delisting returns", {
  skip_if_not_installed("RSQLite")
  sim <- es_simulate(n_events = 4, seed = 2, pre_days = 140, post_days = 20)
  con <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
  on.exit(DBI::dbDisconnect(con))
  permno <- c(F001 = 10001L, F002 = 10002L, F003 = 10003L, F004 = 10004L)
  dsf <- data.frame(permno = permno[sim$returns$firm], date = format(sim$returns$date),
                    ret = sim$returns$ret)
  last <- max(sim$returns$date[sim$returns$firm == "F004"])
  dsf$ret[dsf$permno == 10004L & dsf$date == format(last)] <- NA
  DBI::dbWriteTable(con, "dsf", dsf)
  DBI::dbWriteTable(con, "dsi", unique(data.frame(date = format(sim$returns$date), vwretd = sim$returns$mkt)))
  DBI::dbWriteTable(con, "dsedelist", data.frame(permno = 10004L, dlstdt = format(last), dlret = -0.3))
  src <- es_source_crsp(con, stock_table = "dsf", index_table = "dsi", delist_table = "dsedelist")
  ev <- data.frame(firm = permno, event_date = sim$events$event_date)
  d <- es_data(events = ev, source = src, estimation_window = c(-130, -11), min_estimation = 60,
               quiet = TRUE)
  expect_equal(sort(d$events$firm), as.character(permno))
  res <- src$fetch(events = ev)
  expect_equal(res$returns$ret[res$returns$firm == "10004" & res$returns$date == last], -0.3)
  expect_error(src$fetch(events = data.frame(firm = "AAPL", event_date = Sys.Date())),
               class = "eventstudyfin_error_source")
})

test_that("Yahoo source computes adjusted-close returns with a market index", {
  days <- seq(as.Date("2022-01-03"), by = "day", length.out = 400)
  get <- function(symbol, from, to) {
    set.seed(nchar(symbol))
    data.frame(date = days, adjusted = 100 * cumprod(1 + rnorm(length(days), 0, 0.01)))
  }
  src <- es_source_yahoo(get = get)
  ev <- data.frame(firm = c("AAA", "BBBB"), event_date = days[c(300, 320)])
  res <- src$fetch(events = ev)
  a <- get("AAA")$adjusted
  expect_equal(res$returns$ret[res$returns$firm == "AAA"], a[-1] / a[-length(a)] - 1)
  expect_equal(nrow(res$market_data), length(days) - 1)
  d <- es_data(events = ev, source = src, estimation_window = c(-200, -11), quiet = TRUE)
  expect_equal(nrow(d$events), 2)
})
