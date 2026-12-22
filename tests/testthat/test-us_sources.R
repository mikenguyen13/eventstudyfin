# Offline: fake downloads and an in-memory SQLite database replace the
# Kenneth French library, WRDS and Yahoo Finance.

test_that("es_french_factors converts percent, dates and merges datasets", {
  fake <- function(name) {
    data <- if (grepl("Mom", name)) {
      data.frame(date = c(20240102, 20240103), Mom = c(0.5, -0.2))
    } else {
      data.frame(
        date = c(20240102, 20240103), `Mkt-RF` = c(1.2, -0.4), SMB = c(0.1, 0.2),
        HML = c(-0.3, 0.0), RF = c(0.02, 0.02), check.names = FALSE
      )
    }
    list(subsets = tibble::tibble(name = "main", data = list(data)))
  }
  ff <- es_french_factors(c("ff3_daily", "mom_daily"), download = fake)
  expect_equal(ff$date, as.Date(c("2024-01-02", "2024-01-03")))
  expect_equal(ff$mktrf, c(0.012, -0.004))
  expect_equal(ff$umd, c(0.005, -0.002))
  expect_equal(ff$market, ff$mktrf + ff$rf)
  monthly <- function(name) {
    list(subsets = tibble::tibble(name = "m", data = list(
      data.frame(date = c(202401, 202402), `Mkt-RF` = 1, RF = 0.1, check.names = FALSE)
    )))
  }
  expect_equal(
    es_french_factors("ff3_monthly", download = monthly)$date,
    as.Date(c("2024-01-31", "2024-02-29"))
  )
  expect_error(es_french_factors("ff7"), class = "eventstudyfin_error_input")
})

test_that("CRSP source works over DBI, merges delisting returns and filters the sample", {
  skip_if_not_installed("RSQLite")
  sim <- es_simulate(n_events = 4, seed = 2, pre_days = 140, post_days = 20)
  con <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
  on.exit(DBI::dbDisconnect(con))
  permno <- c(F001 = 10001L, F002 = 10002L, F003 = 10003L, F004 = 10004L)
  dsf <- data.frame(
    permno = permno[sim$returns$firm], date = format(sim$returns$date),
    ret = sim$returns$ret
  )
  last <- max(sim$returns$date[sim$returns$firm == "F004"])
  dsf$ret[dsf$permno == 10004L & dsf$date == format(last)] <- NA
  DBI::dbWriteTable(con, "dsf", dsf)
  DBI::dbWriteTable(con, "dsi", unique(data.frame(date = format(sim$returns$date), vwretd = sim$returns$mkt)))
  DBI::dbWriteTable(con, "dsedelist", data.frame(permno = 10004L, dlstdt = format(last), dlret = -0.3))
  # 10005 is an ETF (share code 73); 10003 moved from NASDAQ to OTC (exchange 4) a year before its event
  ev_date <- c(sim$events$event_date, sim$events$event_date[1])
  DBI::dbWriteTable(con, "dsenames", data.frame(
    permno = c(permno, 10003L, 10005L), shrcd = c(10, 11, 11, 10, 11, 73),
    exchcd = c(1, 3, 3, 2, 4, 1),
    namedt = c(rep("1990-01-01", 4), format(ev_date[3] - 365), "1990-01-01"),
    nameendt = c(
      "2099-12-31", "2099-12-31", format(ev_date[3] - 366), "2099-12-31", "2099-12-31",
      "2099-12-31"
    )
  ))
  src <- es_source_crsp(con,
    stock_table = "dsf", index_table = "dsi", delist_table = "dsedelist",
    names_table = "dsenames"
  )
  ev <- data.frame(firm = c(permno, 10005L), event_date = ev_date)
  expect_message(
    d <- es_data(
      events = ev, source = src, estimation_window = c(-130, -11),
      min_estimation = 60, quiet = TRUE
    ),
    "2 of 5 events dropped (not US common stock on NYSE/AMEX/NASDAQ",
    fixed = TRUE
  )
  expect_equal(sort(d$events$firm), c("10001", "10002", "10004"))
  expect_error(suppressMessages(src$fetch(events = ev[3, ])), "No event passes",
    class = "eventstudyfin_error_source"
  )
  all <- es_source_crsp(con,
    stock_table = "dsf", index_table = "dsi", delist_table = "dsedelist",
    common_stock = FALSE, exchanges = NULL
  )
  res <- all$fetch(events = ev[1:4, ])
  expect_equal(res$returns$ret[res$returns$firm == "10004" & res$returns$date == last], -0.3)
  expect_equal(nrow(res$events), 4)
  expect_error(src$fetch(events = data.frame(firm = "AAPL", event_date = Sys.Date())),
    class = "eventstudyfin_error_source"
  )
  expect_error(es_source_crsp(con, exchanges = "LSE"), class = "eventstudyfin_error_input")
})

test_that("CRSP monthly files merge the delisting return in its month", {
  skip_if_not_installed("RSQLite")
  con <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
  on.exit(DBI::dbDisconnect(con))
  ends <- c("2020-04-30", "2020-05-29", "2020-06-30")
  DBI::dbWriteTable(con, "msf", data.frame(permno = 7L, date = ends, ret = c(0.01, 0.02, NA)))
  DBI::dbWriteTable(con, "msi", data.frame(date = ends, vwretd = 0.01, ewretd = 0.02))
  DBI::dbWriteTable(con, "msedelist", data.frame(permno = 7L, dlstdt = "2020-06-15", dlret = -0.5))
  src <- es_source_crsp(con,
    stock_table = "msf", index_table = "msi", delist_table = "msedelist",
    frequency = "monthly", market = "ewretd", common_stock = FALSE, exchanges = NULL
  )
  res <- src$fetch(events = data.frame(firm = 7, event_date = as.Date("2020-05-29")))
  expect_equal(res$returns$ret, c(0.01, 0.02, -0.5))
  expect_equal(res$market_data$market, rep(0.02, 3))
})

test_that("CRSP CIZ format reads v2 tables, CIZ filters and a factor market", {
  skip_if_not_installed("RSQLite")
  con <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
  on.exit(DBI::dbDisconnect(con))
  days <- format(as.Date("2021-01-04") + 0:9)
  DBI::dbWriteTable(con, "dsf_v2", data.frame(
    permno = rep(c(1L, 2L), each = 10), dlycaldt = days,
    dlyret = seq(-0.02, 0.02, length.out = 20)
  ))
  DBI::dbWriteTable(con, "info", data.frame(
    permno = 1:2, secinfostartdt = "2000-01-01", secinfoenddt = "2099-12-31", sharetype = "NS",
    securitytype = "EQTY", securitysubtype = "COM", usincflg = c("Y", "N"), issuertype = "CORP",
    primaryexch = "Q"
  ))
  ff <- data.frame(date = as.Date(days), mktrf = 0.001, rf = 0.0001, market = 0.0011)
  expect_error(es_source_crsp(con, format = "ciz"), "no market index", class = "eventstudyfin_error_source")
  src <- es_source_crsp(con, format = "ciz", stock_table = "dsf_v2", names_table = "info", factors = ff)
  ev <- data.frame(firm = 1:2, event_date = as.Date("2021-01-08"))
  expect_message(res <- src$fetch(events = ev), "1 of 2 events dropped")
  expect_equal(res$events$firm, "1")
  expect_equal(res$returns$ret, seq(-0.02, 0.02, length.out = 20)[1:10])
  expect_equal(res$market_data$market, rep(0.0011, 10))
  expect_named(res$market_data, c("date", "mktrf", "rf", "market"))
  nyse_only <- es_source_crsp(con,
    format = "ciz", stock_table = "dsf_v2", names_table = "info",
    factors = ff, common_stock = FALSE, exchanges = "NYSE"
  )
  expect_error(suppressMessages(nyse_only$fetch(events = ev)), "No event passes")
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
  # the synthetic dates include weekends, which the calendar check flags
  d <- suppressWarnings(es_data(events = ev, source = src, estimation_window = c(-200, -11), quiet = TRUE),
    classes = "eventstudyfin_warning_calendar"
  )
  expect_equal(nrow(d$events), 2)
  # an empty holiday row is skipped: the next return spans the gap
  gap <- es_source_yahoo(get = function(symbol, from, to) {
    data.frame(date = as.Date("2024-01-01") + 0:3, adjusted = c(100, NA, 110, 99))
  })
  r <- gap$fetch(events = data.frame(firm = "AAA", event_date = as.Date("2024-01-03")))$returns
  expect_equal(r$date, as.Date(c("2024-01-03", "2024-01-04")))
  expect_equal(r$ret, c(0.1, -0.1))
})

test_that("the market index can come from another source than the stocks", {
  days <- as.Date("2024-01-01") + 0:5
  calls <- character()
  get <- function(symbol, from, to) {
    calls <<- c(calls, symbol)
    data.frame(date = days, adjusted = 100 + 0:5)
  }
  ev <- data.frame(firm = c("AAA", "BBB"), event_date = days[3])
  levels <- data.frame(date = as.character(rev(days)), close = rev(c(50, 51, NA, 52, 53, 54)))
  res <- es_source_prices(get, market = levels)$fetch(events = ev)
  expect_setequal(calls, c("AAA", "BBB"))
  expect_equal(res$market_data$date, days[c(2, 4:6)])
  expect_equal(res$market_data$market, c(51, 52, 53, 54) / c(50, 51, 52, 53) - 1)
  expect_equal(res$returns$ret[res$returns$firm == "AAA"], (101:105) / (100:104) - 1)
  # a function gets the date range the events need
  asked <- NULL
  from_fun <- es_source_prices(get, market = function(from, to) {
    asked <<- c(from, to)
    levels
  }, buffer_days = 2, symbol = function(s) paste0(s, ".X"))
  calls <- character()
  expect_equal(from_fun$fetch(events = ev)$market_data, res$market_data[1:3, ])
  expect_equal(asked, days[3] + c(-2, 2))
  expect_setequal(calls, c("AAA.X", "BBB.X"))
  # Yahoo stocks with an index from elsewhere, and exchanges Yahoo has no index for
  calls <- character()
  pl <- es_source_yahoo(get = get, exchange = "XWAR", market = levels)$fetch(events = ev)
  expect_setequal(calls, c("AAA.WA", "BBB.WA"))
  expect_equal(pl$market_data, res$market_data)
  expect_error(es_source_yahoo(get = get, exchange = "XWAR"), "Yahoo has no index for XWAR")
  expect_error(es_source_prices(get, market = 1), "index symbol")
  expect_error(es_source_prices("x", market = "^X"), "function")
  bad <- es_source_prices(get, market = data.frame(day = days, level = 1))
  expect_error(bad$fetch(events = ev), "need a `date` column")
})

test_that("downloads are cached on request only", {
  calls <- 0
  fake <- function(name) {
    calls <<- calls + 1
    list(subsets = tibble::tibble(name = "main", data = list(
      data.frame(date = 20240102, `Mkt-RF` = 1, RF = 0.1, check.names = FALSE)
    )))
  }
  dir <- withr::local_tempdir()
  a <- es_french_factors("ff3_daily", download = fake, cache = dir)
  b <- es_french_factors("ff3_daily", download = fake, cache = dir)
  expect_equal(calls, 1)
  expect_identical(a, b)
  es_french_factors("ff3_daily", download = fake, cache = dir, refresh = TRUE)
  expect_equal(calls, 2)
  es_french_factors("ff3_daily", download = fake)
  expect_equal(calls, 3)
  expect_length(list.files(dir), 1)
  expect_error(es_french_factors("ff3_daily", download = fake, cache = 1), "folder path")
  get <- function(symbol, from, to) {
    calls <<- calls + 1
    data.frame(date = as.Date("2024-01-01") + 0:2, adjusted = c(100, 101, 99))
  }
  src <- es_source_yahoo(get = get, cache = dir)
  ev <- data.frame(firm = "AAA", event_date = as.Date("2024-01-02"))
  expect_equal(src$fetch(events = ev), src$fetch(events = ev))
  expect_equal(calls, 5) # AAA and the index, once each
  expect_match(es_cache_dir(), "eventstudyfin")
})
