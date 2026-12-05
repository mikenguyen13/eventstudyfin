# Offline: in-memory SQLite tables stand in for IBES, Compustat and the
# WRDS link tables.

test_that("IBES announcements link to PERMNOs point in time, with ET times", {
  skip_if_not_installed("RSQLite")
  con <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
  on.exit(DBI::dbDisconnect(con))
  DBI::dbWriteTable(con, "actu", data.frame(
    ticker = c("AAA", "AAA", "AAA", "BBB", "BBB", "CCC"),
    measure = "EPS", pdicity = c("QTR", "QTR", "ANN", "QTR", "QTR", "QTR"),
    pends = c("2022-12-31", "2023-03-31", "2022-12-31", "2023-03-31", "2023-03-31", "2023-03-31"),
    anndats = c("2023-02-01", "2023-05-02", "2023-02-01", "2023-04-20", "2023-04-20", "2023-04-25"),
    anntims = c("16:05:00", "08:30:00", "16:05:00", NA, "07:00:00", "12:00:00"),
    value = c(1.1, 1.2, 4.5, 0.3, 0.3, 0.9)))
  # AAA changed PERMNO on 2023-03-01; CCC's only link is a poor match
  DBI::dbWriteTable(con, "link", data.frame(
    ticker = c("AAA", "AAA", "BBB", "CCC"), permno = c(1L, 2L, 3L, 4L),
    sdate = c("2000-01-01", "2023-03-01", "2000-01-01", "2000-01-01"),
    edate = c("2023-02-28", "2099-12-31", "2099-12-31", "2099-12-31"), score = c(1, 1, 0, 4)))
  ev <- es_events_ibes(con, "2023-01-01", "2023-12-31", actuals_table = "actu", link_table = "link")
  expect_equal(ev$firm, c("1", "3", "2"))
  expect_equal(format(ev$event_date, "%Y-%m-%d %H:%M"), c("2023-02-01 16:05", "2023-04-20 07:00",
                                                          "2023-05-02 08:30"))
  expect_equal(attr(ev$event_date, "tzone"), "America/New_York")
  # the duplicate BBB row without a time loses to the one with a time
  expect_true(all(ev$time_known))
  expect_equal(ev$eps, c(1.1, 0.3, 1.2))
  expect_equal(nrow(es_events_ibes(con, "2023-01-01", "2023-12-31", actuals_table = "actu",
                                   link_table = "link", max_score = 4)), 4)
  ann <- es_events_ibes(con, "2023-01-01", "2023-12-31", period = "annual", actuals_table = "actu",
                        link_table = "link")
  expect_equal(ann$eps, 4.5)
  expect_equal(es_events_ibes(con, "2023-01-01", "2023-12-31", permno = 2, actuals_table = "actu",
                              link_table = "link")$firm, "2")
  expect_error(es_events_ibes(con, "2024-01-01", "2024-12-31", actuals_table = "actu", link_table = "link"),
               class = "eventstudyfin_error_no_events")
  expect_error(es_events_ibes(con, "2023-12-31", "2023-01-01"), "`from` on or before `to`")
  expect_error(es_events_ibes(con, "2023-01-01", "2023-12-31", permno = "AAPL"), "integer PERMNOs")
})

test_that("after-close IBES announcements move to the next trading day in es_data", {
  sim <- es_simulate(n_events = 2, seed = 1, pre_days = 150, post_days = 20)
  ev <- data.frame(firm = sim$events$firm,
                   event_date = as.POSIXct(paste(sim$events$event_date, c("16:05", "08:30")),
                                           tz = "America/New_York"))
  d <- es_data(sim$returns, ev, market = "mkt", estimation_window = c(-120, -11), after_close = "16:00",
               quiet = TRUE)
  days <- sort(unique(sim$returns$date))
  expect_equal(d$events$event_date, c(days[match(sim$events$event_date[1], days) + 1],
                                      sim$events$event_date[2]))
})

test_that("Compustat report dates link through the CCM table", {
  skip_if_not_installed("RSQLite")
  con <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
  on.exit(DBI::dbDisconnect(con))
  DBI::dbWriteTable(con, "fundq", data.frame(
    gvkey = c("001", "001", "002", "003"), datadate = c("2022-12-31", "2023-03-31", "2023-03-31", "2023-03-31"),
    fyearq = c(2022, 2023, 2023, 2023), fqtr = c(4, 1, 1, 1),
    rdq = c("2023-02-01", "2023-05-02", "2023-04-20", "2023-04-21"),
    indfmt = c("INDL", "INDL", "INDL", "FS"), datafmt = "STD", popsrc = "D", consol = "C"))
  DBI::dbWriteTable(con, "ccm", data.frame(
    gvkey = c("001", "002", "002", "003"), lpermno = c(1L, 3L, 9L, 4L),
    linktype = c("LC", "LU", "NR", "LC"), linkprim = c("P", "P", "P", "C"),
    linkdt = c("2000-01-01", "2000-01-01", "2000-01-01", "2000-01-01"),
    linkenddt = c(NA, "2023-04-19", NA, NA)))
  ev <- es_events_compustat(con, "2023-01-01", "2023-12-31", fundq_table = "fundq", link_table = "ccm")
  # gvkey 002's only valid link ended before its report date; 003 is a financial-services row
  expect_equal(ev$firm, c("1", "1"))
  expect_equal(ev$event_date, as.Date(c("2023-02-01", "2023-05-02")))
  expect_equal(ev$fiscal_quarter, c(4L, 1L))
  expect_s3_class(ev$period_end, "Date")
})

test_that("announcement times parse from text, seconds or hms", {
  expect_equal(seconds_of_day(c("16:05:00", "8:30", " 07:00:15", "", NA)),
               c(57900L, 30600L, 25215L, NA, NA))
  expect_equal(seconds_of_day(c(57900, NA)), c(57900L, NA))
  expect_equal(seconds_of_day(as.difftime(c(16.5, 9), units = "hours")), c(59400L, 32400L))
})
