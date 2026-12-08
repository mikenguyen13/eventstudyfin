test_that("every built-in exchange passes the conformance kit", {
  for (m in es_exchanges()$mic) expect_no_error(es_check_exchange(es_exchange(m), strict = TRUE))
})

test_that("exchanges are found by MIC or acronym, in any case", {
  expect_identical(es_exchange("hose")$mic, "XSTC")
  expect_identical(es_exchange("XSTC"), es_exchange("HOSE"))
  expect_identical(es_exchange(es_exchange("XSTC")), es_exchange("XSTC"))
  expect_identical(es_exchange("hsx")$mic, "XSTC")
  expect_identical(es_exchange("XJPX")$mic, "XTKS") # operating MIC finds the equity segment
  expect_error(es_exchange("NOPE"), "Unknown exchange")
  ex <- es_exchanges(country = "vn")
  expect_true(all(ex$country == "VN"))
  expect_true(all(c("mic", "tz", "settlement", "limit", "yahoo_index") %in% names(ex)))
  expect_output(print(es_exchange("HOSE")), "XSTC")
})

test_that("index names, vendor index symbols and Yahoo suffixes are kept apart", {
  hose <- es_exchange("HOSE")
  expect_identical(hose$index, "VN-Index")
  expect_identical(hose$index_symbols[1], "VNINDEX")
  expect_output(print(hose), "symbols VNINDEX")
  expect_identical(es_exchange("XNYS")$yahoo_suffix, "") # no suffix
  expect_true(is.na(es_exchange("XPHS")$yahoo_suffix)) # unknown
  # without index symbols there is no default market
  out <- es_source_files(es_example_files("VN"), exchange = "XNYS")$fetch()
  expect_null(out$market_data)
})

test_that("KOSDAQ has its own profile and price limit history", {
  kq <- es_exchange("kosdaq")
  expect_identical(kq$mic, "XKOS")
  expect_identical(c(kq$yahoo_index, kq$yahoo_suffix), c("^KQ11", ".KQ"))
  expect_identical(kq[c("tz", "open", "close")], es_exchange("XKRX")[c("tz", "open", "close")])
  d <- as.Date(c("2005-03-25", "2005-03-28", "2015-06-12", "2015-06-15"))
  expect_equal(exchange_limit(kq, d), c(NA, 0.15, 0.15, 0.30))
  # the KOSPI market moved to 15% six years earlier
  expect_equal(exchange_limit(es_exchange("XKRX"), d[1]), 0.15)
  px <- data.frame(firm = c("247540", "005930"), date = as.Date("2004-06-01"), ret = 0.149)
  hits <- es_limit_hits(px, c("247540" = "XKOS", "005930" = "XKRX"))
  expect_identical(hits$limit_up, c(NA, TRUE))
})

test_that("dated rules apply from their start date", {
  ex <- es_exchange_profile(
    mic = "ZZZZ", name = "Test", country = "VN", currency = "VND", tz = "Asia/Ho_Chi_Minh",
    settlement = data.frame(from = as.Date(c("2010-01-01", "2020-01-01")), days = c(3, 2)),
    limit_type = "flat",
    limits = data.frame(from = as.Date(c("2010-01-01", "2015-06-01")), limit = c(0.05, 0.07))
  )
  d <- as.Date(c("2009-12-31", "2014-01-02", "2015-06-01", "2024-01-02"))
  expect_equal(exchange_limit(ex, d), c(NA, 0.05, 0.07, 0.07))
  expect_equal(rule_at(ex$settlement, "days", d), c(NA, 3, 3, 2))
  undated <- data.frame(from = as.Date(NA), days = 2)
  expect_equal(rule_at(undated, "days", d), rep(2, 4))
})

test_that("the conformance kit flags bad codes and uncited rules", {
  bad <- es_exchange_profile(
    mic = "abc", name = "Bad", country = "Vietnam", currency = "dong", tz = "Mars/Base",
    close = "4pm", limit_type = "flat"
  )
  chk <- es_check_exchange(bad)
  expect_s3_class(chk, "es_exchange_check")
  failed <- chk$check[chk$status == "fail"]
  expect_true(all(c(
    "MIC is four letters or digits (ISO 10383)", "country is ISO 3166-1 alpha-2",
    "currency is ISO 4217", "time zone is an IANA name", "open and close are HH:MM",
    "flat limits are dated and between 0 and 1", "identity cites a source"
  ) %in% failed))
  expect_error(es_check_exchange(bad, strict = TRUE), "Exchange profile fails")
})

test_that("registered exchanges are found and can replace built-ins", {
  bvc <- es_exchange_profile(
    mic = "XBOG", name = "Bolsa de Valores de Colombia", country = "CO", currency = "COP",
    tz = "America/Bogota", acronym = "BVC",
    sources = c(identity = "https://www.iso20022.org/market-identifier-codes")
  )
  withr::defer(es_unregister("XBOG", what = "exchange"))
  es_register_exchange(bvc)
  expect_identical(es_exchange("bvc")$mic, "XBOG")
  expect_true("XBOG" %in% es_exchanges()$mic)
  expect_error(es_register_exchange(bvc), "already exists")
  expect_error(es_register_exchange(list()), "es_exchange")
  hose <- es_exchange("XSTC")
  hose$close <- "15:00"
  withr::defer(es_unregister("XSTC", what = "exchange"))
  expect_error(es_register_exchange(hose), "already exists")
  es_register_exchange(hose, overwrite = TRUE)
  expect_identical(es_exchange("HOSE")$close, "15:00")
})

test_that("Yahoo source drops holidays it pads with a stale close and no volume", {
  days <- as.Date("2015-12-14") + 0:3
  index <- c(100, 101, 100, 102) # Yahoo repeats an older index value on the holiday
  get <- function(symbol, from, to) {
    px <- if (startsWith(symbol, "^")) index else c(10, 11, 11, 12)
    data.frame(date = days, adjusted = px, volume = if (startsWith(symbol, "^")) 0 else c(5, 5, 0, 5))
  }
  ev <- data.frame(firm = c("SBK", "FSR"), event_date = as.Date("2015-12-15"))
  res <- es_source_yahoo(get = get, exchange = "XJSE")$fetch(events = ev)
  expect_equal(res$market_data$date, days[c(2, 4)])
  expect_equal(res$market_data$market, c(0.01, 102 / 101 - 1))
  expect_equal(unique(res$returns$date), days[c(2, 4)])
  # one stock alone cannot tell a holiday from a day without trades
  one <- es_source_yahoo(get = get, exchange = "XJSE")$fetch(events = ev[1, ])
  expect_equal(one$market_data$date, days[-1])
})

test_that("Yahoo source uses the exchange's index and ticker suffix", {
  calls <- character()
  get <- function(symbol, from, to) {
    calls <<- c(calls, symbol)
    days <- seq(as.Date(from), as.Date(to), by = "day")
    data.frame(date = days, adjusted = 100 * cumprod(1 + rep(0.001, length(days))))
  }
  ex <- es_exchange_profile(
    mic = "XTST", name = "Test", country = "JP", currency = "JPY", tz = "Asia/Tokyo",
    yahoo_index = "^TST", yahoo_suffix = ".T",
    sources = c(identity = "https://example.org", yahoo = "https://example.org")
  )
  ev <- data.frame(firm = c("7203", "6758.T"), event_date = as.Date("2024-05-08"))
  res <- es_source_yahoo(get = get, exchange = ex, buffer_days = 30)$fetch(events = ev)
  expect_setequal(calls, c("7203.T", "6758.T", "^TST"))
  expect_setequal(unique(res$returns$firm), c("7203", "6758.T"))
  calls <- character()
  kr <- data.frame(firm = c("005930", "247540.KQ", "BT.A"), event_date = as.Date("2024-12-04"))
  es_source_yahoo(get = get, exchange = "XKRX", buffer_days = 30)$fetch(events = kr)
  expect_setequal(calls, c("005930.KS", "247540.KQ", "BT-A.KS", "^KS11"))
  calls <- character()
  es_source_yahoo(get = get, exchange = "XKOS", buffer_days = 30)$fetch(events = kr)
  expect_setequal(calls, c("005930.KQ", "247540.KQ", "BT-A.KQ", "^KQ11"))
  calls <- character()
  uk <- data.frame(firm = c("BP.", "BT.A", "VOD.L"), event_date = as.Date("2016-06-24"))
  es_source_yahoo(get = get, exchange = "XLON", buffer_days = 30)$fetch(events = uk)
  expect_setequal(calls, c("BP.L", "BT-A.L", "VOD.L", "^FTSE"))
  calls <- character()
  es_source_yahoo(get = get, buffer_days = 30)$fetch(events = ev[1, ])
  expect_setequal(calls, c("7203", "^GSPC"))
})
