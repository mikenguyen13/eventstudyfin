# All data-source tests run offline: synthetic files, mocked transports and
# an in-memory SQLite database stand in for DataCore, WRDS, Yahoo and the
# Kenneth French library.

test_that("DataCore files backend feeds a full event study", {
  dir <- datacore_example_files()
  src <- es_source_datacore(datacore_files(dir), event_codes = "DIV", market = "VNINDEX")
  d <- es_data(source = src, estimation_window = c(-120, -11), event_window = c(-5, 10),
               min_estimation = 60, quiet = TRUE)
  expect_equal(d$spec$source$name, "datacore")
  expect_equal(nrow(d$events), 20)
  expect_true(all(c("event_code", "ex_date", "record_date") %in% names(d$events)))
  expect_s3_class(d$events$ex_date, "Date")
  expect_true(all(d$events$ex_date > d$events$event_date))
  # Tet days are not in the trading calendar
  expect_false(any(d$calendar >= as.Date("2023-01-20") & d$calendar <= as.Date("2023-01-26")))
  tt <- es_test(es_fit(d), test = "t", window = c(0, 0))
  expect_lt(tt$p_value, 0.01)   # injected +3% announcement return
})

test_that("DataCore returns use close * adj_ratio (no jump at a split)", {
  raw <- utils::read.csv(file.path(datacore_example_files(), "dataset_historical_price.csv"))
  r <- datacore_returns(raw)
  s1 <- raw[raw$symbol == "S01", ]
  adj <- s1$close_price * s1$adj_ratio
  expect_equal(r$ret[r$firm == "S01"], adj[-1] / adj[-nrow(s1)] - 1, tolerance = 1e-12)
  naive <- s1$close_price[-1] / s1$close_price[-nrow(s1)] - 1
  expect_gt(max(abs(naive)), 0.5)                 # unadjusted prices jump at the split
  expect_lt(max(abs(r$ret[r$firm == "S01"])), 0.1)
})

test_that("DataCore API backend pages, maps fields and sends the documented query", {
  sent <- list()
  pages <- list(
    list(fields = list("symbol", "date", "close_price"), totalPage = 2,
         rows = list(list("AAA", "2024-01-02", 10), list("AAA", "2024-01-03", 11))),
    list(fields = list("symbol", "date", "close_price"), totalPage = 2,
         rows = list(list(symbol = "AAA", date = "2024-01-04", close_price = 12)))
  )
  perform <- function(body) {
    sent[[length(sent) + 1]] <<- body
    pages[[body$page]]
  }
  be <- datacore_api(url = "https://example.invalid", key = "k", perform = perform)
  out <- be("dataset_historical_price", c("symbol", "date", "close_price"),
            list(list(field = "symbol", operator = "EQUAL", conditionValue = "AAA")))
  expect_equal(nrow(out), 3)
  expect_equal(out$close_price, c("10", "11", "12"))
  expect_equal(sent[[1]]$dataSetCode, "dataset_historical_price")
  expect_equal(sent[[1]]$limit, 1000L)
  expect_equal(vapply(sent, `[[`, 1, "page"), c(1, 2))
  expect_error(be("x", paste0("f", 1:21), list()), class = "eventstudyfin_error_source")
  expect_error(datacore_api(page_size = 5000), class = "eventstudyfin_error_input")
})

test_that("DataCore API backend parses the real response layout", {
  # shape of a real response: rows under data$dataDetail as positional string
  # arrays, numbers as strings (some in scientific notation), null = missing
  resp <- list(dataSetCode = "dataset_stock_events", data = list(
    fields = list("symbol", "date", "event_code", "date_exr"),
    dataDetail = list(list("FPT", "2023-08-16", "DIV", "24/08/2023"),
                      list("FPT", "2023-08-09", "AIS", NULL)),
    num = 2, totalPage = 1, currentPage = 1, cursor = "MTEyNDE="))
  be <- datacore_api(url = "u", key = "k", perform = function(body) resp)
  ev <- be("dataset_stock_events", c("symbol", "date", "event_code", "date_exr"), list())
  expect_equal(ev$date_exr, c("24/08/2023", NA))
  # the adapter asks for more fields than this fake response carries
  be_full <- function(dataset, fields, conditions) {
    x <- be(dataset, intersect(fields, unlist(resp$data$fields)), conditions)
    x[setdiff(fields, names(x))] <- NA
    x
  }
  out <- datacore_events(be_full, "DIV", NULL, NULL, NULL)
  expect_equal(out$ex_date, as.Date(c("2023-08-24", NA)))
  expect_equal(out$event_date, as.Date(c("2023-08-16", "2023-08-09")))
  px <- list(data = list(fields = list("symbol", "date", "close_price", "adj_ratio"),
                         dataDetail = list(list("FPT", "2010-01-04", "82.5", "1.41938E1"),
                                           list("FPT", "2010-01-05", "85.0", "1.41938E1")),
                         totalPage = 1))
  bp <- datacore_api(url = "u", key = "k", perform = function(body) px)
  r <- datacore_returns(bp("dataset_historical_price", c("symbol", "date", "close_price", "adj_ratio"), list()))
  expect_equal(r$ret, 85 / 82.5 - 1, tolerance = 1e-12)
})

test_that("missing credentials give an actionable error and are never echoed", {
  withr::local_envvar(DATACORE_API_URL = "", DATACORE_API_KEY = "")
  skip_if_not_installed("httr2")
  be <- datacore_api()
  err <- expect_error(be("dataset_stock_events", "symbol", list()),
                      class = "eventstudyfin_error_source")
  expect_match(conditionMessage(err), "DATACORE_API_KEY")
  withr::local_envvar(MINIO_ENDPOINT = "", MINIO_ACCESS_KEY = "", MINIO_SECRET_KEY = "secret-value",
                      MINIO_BUCKET = "")
  skip_if_not_installed("aws.s3")
  err2 <- expect_error(datacore_s3(), class = "eventstudyfin_error_source")
  expect_false(grepl("secret-value", conditionMessage(err2)))
})

test_that("DataCore S3 backend reads partitioned files through injected functions", {
  dir <- datacore_example_files()
  full <- dc_read_file(file.path(dir, "dataset_historical_price.csv"))
  parts <- split(full, full$symbol %in% c("S01", "S02"))
  be <- datacore_s3(bucket = "b", keys = list(dataset_historical_price = "historycal_price/"),
                    list_keys = function(prefix) paste0(prefix, c("p1.csv", "p2.csv", "readme.txt")),
                    read_object = function(k) if (grepl("p1", k)) parts[[1]] else parts[[2]])
  out <- be("dataset_historical_price", c("symbol", "date", "close_price"),
            list(list(field = "symbol", operator = "EQUAL", conditionValue = "S02"),
                 list(field = "date", operator = "GREATER_THAN_EQUAL", conditionValue = "2023-01-01")))
  expect_true(all(out$symbol == "S02" & out$date >= "2023-01-01"))
  expect_equal(nrow(out), sum(full$symbol == "S02" & full$date >= "2023-01-01"))
})

test_that("user-supplied events and factor tables pass through the DataCore source", {
  dir <- datacore_example_files()
  ev <- data.frame(firm = c("S01", "S02"), event_date = as.Date(c("2023-05-02", "2023-06-01")))
  rets <- datacore_returns(dc_read_file(file.path(dir, "dataset_historical_price.csv")))
  fac <- data.frame(date = unique(rets$date), rf = 0.0001)
  src <- es_source_datacore(datacore_files(dir), market = "VNINDEX", factors = fac)
  d <- es_data(events = ev, source = src, estimation_window = c(-120, -11), min_estimation = 60,
               quiet = TRUE)
  expect_equal(d$events$firm, c("S01", "S02"))
  expect_true(all(c("market", "rf", "mktrf") %in% names(d$panel)))
  expect_error(es_source_datacore(backend = "api"), class = "eventstudyfin_error_source")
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
