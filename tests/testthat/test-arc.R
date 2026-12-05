# Three firms on two indices, 4-decimal prices so text round trips are exact.
arc_fixture <- function() {
  days <- seq(as.Date("2020-01-01"), by = "day", length.out = 420)
  days <- days[as.POSIXlt(days)$wday %in% 1:5]
  set.seed(11)
  walk <- function(id) {
    data.frame(id = id, date = days, price = round(50 * cumprod(1 + stats::rnorm(length(days), 0, 0.01)), 4))
  }
  prices <- do.call(rbind, lapply(c("A", "B", "C"), walk))
  names(prices)[1] <- "firm"
  mkt <- do.call(rbind, lapply(c("M1", "M2"), walk))
  names(mkt)[1] <- "market_id"
  events <- data.frame(firm = c("A", "B", "C"), event_date = days[c(200, 220, 250)],
                       market_id = c("M1", "M1", "M2"))
  list(prices = prices, mkt = mkt, events = events, days = days)
}

simple_ret <- function(p) c(NA, p[-1] / p[-length(p)] - 1)

test_that("write then read round-trips events, windows and returns", {
  fx <- arc_fixture()
  dir <- withr::local_tempdir()
  paths <- es_write_arc(dir, fx$events, fx$prices, fx$mkt,
                        event_window = c(-5, 5), estimation_window = c(-130, -11))
  expect_equal(basename(paths), c("01_RequestFile.csv", "02_FirmData.csv", "03_MarketData.csv"))
  req <- readLines(paths[["request"]])
  expect_equal(req[1], paste0("1;A;M1;", format(fx$days[200], "%d.%m.%Y"), ";all;-5;5;-11;120"))
  expect_equal(readBin(paths[["request"]], "raw", 200)[nchar(req[1]) + 1:2], charToRaw("\r\n"))
  expect_match(readLines(paths[["firm_data"]], n = 1), "^A;[0-9]{2}\\.[0-9]{2}\\.2020;[0-9.]+$")

  arc <- es_read_arc(dir)
  ev <- arc$events
  expect_equal(ev$event_id, c("1", "2", "3"))
  expect_equal(ev$firm, fx$events$firm)
  expect_equal(ev$event_date, fx$events$event_date)
  expect_equal(ev$market_id, c("M1", "M1", "M2"))
  expect_equal(ev$group, rep("all", 3))
  expect_equal(unique(ev[c("event_start", "event_end", "estimation_start", "estimation_end")]),
               tibble::tibble(event_start = -5L, event_end = 5L, estimation_start = -130L,
                              estimation_end = -11L))
  expect_equal(arc$event_window, c(-5L, 5L))
  expect_equal(arc$estimation_window, c(-130L, -11L))

  # returns from prices, per id and date, and each firm joined to its own index
  a <- fx$prices[fx$prices$firm == "A", ]
  expect_equal(arc$returns$ret[arc$returns$firm == "A"], simple_ret(a$price))
  m2 <- fx$mkt[fx$mkt$market_id == "M2", ]
  expect_equal(arc$returns$market[arc$returns$firm == "C"], simple_ret(m2$price))
  expect_equal(arc$market_data$M1, simple_ret(fx$mkt$price[fx$mkt$market_id == "M1"]))

  # several indices: each is a role and every event uses its own
  expect_null(arc$market)
  expect_equal(arc$factors, c(M1 = "M1", M2 = "M2"))
  expect_equal(arc$market_by, "market_id")
  d <- do.call(es_data, c(arc, quiet = TRUE))
  expect_equal(sum(d$events$status == "ok"), 3)
  p3 <- d$panel[d$panel$event_id == "3", ]
  expect_equal(p3$market, arc$market_data$M2[match(p3$date, arc$market_data$date)])
  p1 <- d$panel[d$panel$event_id == "1", ]
  expect_equal(p1$market, arc$market_data$M1[match(p1$date, arc$market_data$date)])
  expect_s3_class(es_fit(d, quiet = TRUE), "es_fit")
})

test_that("a single index is the market role and runs the pipeline", {
  fx <- arc_fixture()
  dir <- withr::local_tempdir()
  ev <- fx$events[1:2, ]
  es_write_arc(dir, ev, fx$prices, fx$mkt, event_window = c(-3, 3),
               estimation_window = c(-120, -4), date_format = "iso")
  expect_match(readLines(file.path(dir, "01_RequestFile.csv"))[1], ";2020-")
  arc <- es_read_arc(dir)
  expect_equal(arc$market, "M1")
  expect_null(arc$factors)
  expect_null(arc$market_by)
  expect_equal(names(arc$market_data), c("date", "M1"))
  # files of other firms and indices are not written
  expect_false(any(grepl("^C;", readLines(file.path(dir, "02_FirmData.csv")))))
  expect_false(any(grepl("^M2;", readLines(file.path(dir, "03_MarketData.csv")))))
  d <- do.call(es_data, c(arc, quiet = TRUE))
  expect_equal(d$spec$event_window, c(-3L, 3L))
  expect_equal(d$panel$market, arc$market_data$M1[match(d$panel$date, arc$market_data$date)])
  expect_s3_class(es_test(es_fit(d), test = "t", window = c(-1, 1)), "tbl_df")
})

test_that("a firm paired with two indices gets each index per event", {
  fx <- arc_fixture()
  ev <- data.frame(firm = "A", event_date = fx$days[c(200, 300)], market_id = c("M1", "M2"))
  dir <- withr::local_tempdir()
  es_write_arc(dir, ev, fx$prices, fx$mkt, event_window = c(-3, 3), estimation_window = c(-120, -4))
  arc <- es_read_arc(dir)
  expect_true(all(is.na(arc$returns$market)))
  d <- do.call(es_data, c(arc, quiet = TRUE))
  p2 <- d$panel[d$panel$event_id == "2", ]
  expect_equal(p2$market, arc$market_data$M2[match(p2$date, arc$market_data$date)])
})

test_that("hand-written files: header, BOM, decimal comma and both date formats", {
  dir <- withr::local_tempdir()
  # 10 trading days; the event is the 7th
  d <- format(seq(as.Date("2021-03-01"), by = "day", length.out = 10), "%d.%m.%Y")
  px <- c(10, 11, 12.1, 12.1, 13, 12, 12.5, 13, 14, 14.5)
  mk <- c(100, 101, 100, 102, 103, 101, 104, 105, 104, 106)
  bom <- rawToChar(as.raw(c(0xef, 0xbb, 0xbf)))
  writeBin(charToRaw(paste0(bom, "Event ID;Firm;Market;Event Date;Group;Start;End;Est End;Est Length\r\n",
                            "7;X;IDX;2021-03-07;up;-1;1;-2;3;\r\n")),
           file.path(dir, "01_RequestFile.csv"))
  # rows out of order, ISO and DD.MM.YYYY dates mixed, decimal comma
  iso <- format(as.Date(d, "%d.%m.%Y"))
  firm <- c(sprintf("X;%s;%s", rev(d[-1]), sub(".", ",", rev(px[-1]), fixed = TRUE)),
            sprintf("X;%s;%s", iso[1], px[1]))
  writeLines(firm, file.path(dir, "02_FirmData.csv"))
  writeLines(sprintf("IDX;%s;%s", d, mk), file.path(dir, "03_MarketData.csv"))

  arc <- es_read_arc(dir, return_type = "log")
  expect_equal(arc$events$event_id, "7")
  expect_equal(arc$events$group, "up")
  expect_equal(arc$events$event_date, as.Date("2021-03-07"))
  expect_equal(arc$returns$date, as.Date(iso))
  expect_equal(arc$returns$ret, c(NA, 0.1, 0.1, 0, 13 / 12.1 - 1, 12 / 13 - 1, 12.5 / 12 - 1,
                                  13 / 12.5 - 1, 14 / 13 - 1, 14.5 / 14 - 1))
  expect_equal(arc$returns$market, simple_ret(mk))
  expect_equal(arc$estimation_window, c(-4L, -2L))
  expect_equal(arc$event_window, c(-1L, 1L))
  # simple returns are kept; es_data() turns them into log(P_t / P_t-1)
  expect_equal(arc$return_type, "log")
  dd <- do.call(es_data, c(arc, min_estimation = 3, quiet = TRUE))
  p <- dd$panel
  expect_equal(p$ret, log(px / c(NA, px[-10]))[match(p$date, as.Date(iso))])
  expect_equal(p$market, log(mk / c(NA, mk[-10]))[match(p$date, as.Date(iso))])
})

test_that("data frames are read by position, with Date columns", {
  fx <- arc_fixture()
  req <- data.frame(id = 1:2, f = c("A", "B"), m = "M1",
                    d = c("15.07.2020", "2020-07-15"), g = "x",
                    s = -2, e = 2, ee = -3, l = 100)
  arc <- es_read_arc(req, fx$prices, fx$mkt)
  expect_equal(arc$events$event_date, as.Date(c("2020-07-15", "2020-07-15")))
  expect_equal(arc$events$estimation_start, c(-102L, -102L))
  expect_equal(arc$returns$date[1:3], fx$days[1:3])
})

test_that("windows that differ across events stay per event", {
  fx <- arc_fixture()
  ev <- fx$events
  ev$event_start <- c(-2, -2, -5)
  ev$event_end <- c(2, 2, 5)
  ev$estimation_start <- -120
  ev$estimation_end <- c(-3, -3, -6)
  dir <- withr::local_tempdir()
  es_write_arc(dir, ev, fx$prices, fx$mkt)
  arc <- es_read_arc(dir)
  expect_equal(arc$event_window, c("event_start", "event_end"))
  expect_equal(arc$estimation_window, c("estimation_start", "estimation_end"))
  expect_equal(arc$events$event_end, c(2L, 2L, 5L))
  # es_data() fits each event on its own windows
  d <- do.call(es_data, c(arc, quiet = TRUE))
  expect_true(d$spec$per_event)
  evt <- d$panel[d$panel$window == "event", ]
  expect_equal(as.vector(tapply(evt$event_time, evt$event_id, max)[d$events$event_id]), c(2L, 2L, 5L))
  est <- d$panel[d$panel$window == "estimation", ]
  expect_equal(as.vector(tapply(est$event_time, est$event_id, max)[d$events$event_id]), c(-3L, -3L, -6L))
})

test_that("factor columns of the market file become roles", {
  fx <- arc_fixture()
  dir <- withr::local_tempdir()
  es_write_arc(dir, fx$events[1:2, ], fx$prices, fx$mkt, event_window = c(-3, 3),
               estimation_window = c(-120, -4))
  f <- file.path(dir, "03_MarketData.csv")
  writeLines(paste0(readLines(f), ";0.0001;0.002;-0.001"), f)
  arc <- es_read_arc(dir)
  expect_equal(arc$rf, "rf")
  expect_equal(arc$factors, c(smb = "smb", hml = "hml"))
  expect_equal(unique(arc$market_data$hml), -0.001)
  d <- do.call(es_data, c(arc, quiet = TRUE))
  expect_true(all(c("rf", "smb", "hml", "mktrf") %in% names(d$panel)))
})

test_that("unknown ids, bad dates and duplicates are clear errors", {
  fx <- arc_fixture()
  req <- data.frame(id = 1:2, f = c("A", "Z"), m = "M1", d = "15.07.2020", g = "x",
                    s = -2, e = 2, ee = -3, l = 100)
  expect_error(es_read_arc(req, fx$prices, fx$mkt), "Firm id `Z`", class = "eventstudyfin_error_unknown_id")
  req$f <- "A"
  req$m <- c("M1", "M9")
  expect_error(es_read_arc(req, fx$prices, fx$mkt), "Market id `M9`",
               class = "eventstudyfin_error_unknown_id")
  req$m <- "M1"
  req$d <- c("15.07.2020", "31.02.2020")
  expect_error(es_read_arc(req, fx$prices, fx$mkt), "31.02.2020",
               class = "eventstudyfin_error_column_type")
  req$d <- c("15.07.2020", "07/15/2020")
  expect_error(es_read_arc(req, fx$prices, fx$mkt), "DD.MM.YYYY or YYYY-MM-DD")
  req$d <- "15.07.2020"
  req$id <- c(5, 5)
  expect_error(es_read_arc(req, fx$prices, fx$mkt), "Duplicated event ids.*`5`",
               class = "eventstudyfin_error_duplicate")
  req$id <- 1:2
  req$ee <- c(-3, -1)
  expect_error(es_read_arc(req, fx$prices, fx$mkt), "does not end before the event window.*`2`",
               class = "eventstudyfin_error_window")
  req$ee <- -3
  req$s <- c("-2", "x")
  expect_error(es_read_arc(req, fx$prices, fx$mkt), "whole number", class = "eventstudyfin_error_column_type")
  req$s <- -2
  expect_error(es_read_arc(req[1:8], fx$prices, fx$mkt), "has 8 columns", class = "eventstudyfin_error_input")
  expect_error(es_read_arc(req, rbind(fx$prices, fx$prices[1, ]), fx$mkt), "duplicated id-date",
               class = "eventstudyfin_error_duplicate")
  bad <- fx$prices
  bad$price[5] <- -1
  expect_error(es_read_arc(req, bad, fx$mkt), "zero or below")
  bad$price <- as.character(fx$prices$price)
  bad$price[5] <- "n/a"
  expect_error(es_read_arc(req, bad, fx$mkt), "not numbers, e.g. `n/a`")
  bad$price[5] <- "NULL"
  expect_true(is.na(es_read_arc(req, bad, fx$mkt)$returns$ret[5]))

  dir <- withr::local_tempdir()
  writeLines(c("1,A,M1,15.07.2020,x,-2,2,-3,100"), file.path(dir, "01_RequestFile.csv"))
  file.copy(file.path(dir, "01_RequestFile.csv"), file.path(dir, c("02_FirmData.csv", "03_MarketData.csv")))
  expect_error(es_read_arc(dir), "semicolon-separated", class = "eventstudyfin_error_input")
  expect_error(es_read_arc(file.path(dir, "nope.csv"), "a", "b"), "existing file")
  expect_error(es_read_arc(dir, fx$prices), "not used")
})

test_that("es_write_arc checks ids, windows and existing files", {
  fx <- arc_fixture()
  dir <- withr::local_tempdir()
  ev <- fx$events
  ev$event_id <- c("a", "b", "c")
  expect_error(es_write_arc(dir, ev, fx$prices, fx$mkt), "whole-number event ids")
  ev$event_id <- c(10, 20, 30)
  ev$firm[1] <- "Z"
  expect_error(es_write_arc(dir, ev, fx$prices, fx$mkt), "Firm id `Z`", class = "eventstudyfin_error_unknown_id")
  ev$firm[1] <- "A"
  expect_error(es_write_arc(dir, ev[-3], fx$prices, fx$mkt), "holds 2 indices",
               class = "eventstudyfin_error_missing_column")
  expect_warning(es_write_arc(dir, ev, fx$prices, fx$mkt, event_window = c(-60, 5),
                              estimation_window = c(-200, -61)),
                 "EST will skip 3 events", class = "eventstudyfin_warning")
  expect_error(es_write_arc(dir, ev, fx$prices, fx$mkt), "already exist")
  expect_error(es_write_arc(dir, ev, fx$prices, fx$mkt, overwrite = TRUE,
                            event_window = c(-5, 5), estimation_window = c(-100, -5)),
               "does not end before", class = "eventstudyfin_error_window")
  es_write_arc(dir, ev, fx$prices, fx$mkt, overwrite = TRUE)
  arc <- es_read_arc(dir)
  expect_equal(arc$events$event_id, c("10", "20", "30"))
  # es_data() defaults when no windows are given
  expect_equal(arc$event_window, c(-10L, 10L))
  expect_equal(arc$estimation_window, c(-250L, -11L))
  # missing prices are left out
  px <- fx$prices
  px$price[3] <- NA
  es_write_arc(dir, ev, px, fx$mkt, overwrite = TRUE)
  expect_equal(length(readLines(file.path(dir, "02_FirmData.csv"))), nrow(px) - 1)
  # one index without an id column is named after the events, else "market"
  es_write_arc(dir, ev[1:2, c("firm", "event_date")], px, fx$mkt[fx$mkt$market_id == "M1", -1],
               overwrite = TRUE)
  expect_equal(es_read_arc(dir)$market, "market")
})

test_that("non-ASCII ids are written in Latin-1 and read back", {
  fx <- arc_fixture()
  dir <- withr::local_tempdir()
  ev <- fx$events[1, ]
  ev$firm <- "Müller"
  px <- fx$prices[fx$prices$firm == "A", ]
  px$firm <- "Müller"
  es_write_arc(dir, ev, px, fx$mkt, event_window = c(-3, 3), estimation_window = c(-100, -4))
  raw <- readBin(file.path(dir, "01_RequestFile.csv"), "raw", 100)
  expect_true(as.raw(0xfc) %in% raw)
  arc <- es_read_arc(dir)
  expect_equal(arc$events$firm, "Müller")
  expect_equal(unique(arc$returns$firm), "Müller")
})
