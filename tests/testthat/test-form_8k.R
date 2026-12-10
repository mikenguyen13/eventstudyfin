# A random filing index: one row per item, with the event date on the cover
# page and a filing date zero to four business days later.
random_index <- function(n = 400, n_firms = 8, seed = 1) {
  set.seed(seed)
  report <- as.Date("2015-01-01") + sample(0:(5 * 365), n, replace = TRUE)
  data.frame(
    firm = sample(sprintf("F%02d", seq_len(n_firms)), n, replace = TRUE),
    report_date = report,
    file_date = report + sample(0:6, n, replace = TRUE),
    item = sample(es_8k_items$item, n, replace = TRUE),
    stringsAsFactors = FALSE
  )
}

test_that("es_8k_items codes Form 8-K as in Bochkay et al. (2026)", {
  x <- es_8k_items
  expect_s3_class(x, "tbl_df")
  expect_named(x, c("item", "section", "title", "driver", "initiator"))
  expect_equal(nrow(x), 33L)
  expect_false(anyDuplicated(x$item) > 0)
  expect_true(all(grepl("^[1-9]\\.[0-9]{2}$", x$item)))
  expect_setequal(x$item[x$driver == "Disclosure-driven"], c("2.02", "7.01", "8.01"))
  expect_identical(x$item[x$driver == "Exhibit"], "9.01")
  expect_true(all(x$driver[!x$item %in% c("2.02", "7.01", "8.01", "9.01")] == "Event-driven"))
  expect_true(all(x$initiator %in% c("Firm", "Either", "Outside party", "Varies", "Not applicable")))
  expect_true(all(x$initiator[x$driver == "Disclosure-driven"] == "Varies"))
  expect_false(any(grepl("[^ -~]", unlist(x))))
  expect_identical(x$section[x$item == "6.03"], "Asset-Backed Securities")
})

test_that("es_event_count matches a direct count over the four quarters", {
  f <- random_index()
  out <- es_event_count(f, start = as.Date("2015-01-01"), end = as.Date("2019-12-31"))
  types <- stats::setNames(es_8k_items$driver, es_8k_items$item)
  f$driver <- types[f$item]
  for (i in sample(which(!is.na(out$event_items)), 40)) {
    e <- out$period_end[i]
    # first day of quarter t - 3, counted on the calendar rather than in months
    from <- seq(as.Date(cut(e, "quarter")), by = "-3 months", length.out = 4)[4]
    own <- f$firm == out$firm[i] & f$file_date >= from & f$file_date <= e
    expect_identical(out$event_items[i], sum(own & f$driver == "Event-driven"))
    expect_identical(out$disclosure_items[i], sum(own & f$driver == "Disclosure-driven"))
  }
  # every quarter of each firm from its first to its last item
  first <- tapply(f$file_date, f$firm, min)
  expect_identical(
    as.vector(table(out$firm)),
    as.vector(tapply(f$file_date, f$firm, function(d) {
      length(seq(as.Date(cut(min(d), "quarter")), as.Date(cut(max(d), "quarter")), by = "quarter"))
    }))
  )
  # tapply() drops the Date class, and R < 4.3 needs an origin to convert back
  expect_true(all(out$period_end >= as.Date(cut(as.Date(first[out$firm], origin = "1970-01-01"), "quarter"))))
})

test_that("es_event_count lags, sets incomplete windows to NA and keeps panel columns", {
  f <- random_index(seed = 2)
  base <- es_event_count(f, start = as.Date("2015-01-01"), end = as.Date("2019-12-31"))
  lagged <- es_event_count(f, lag = 1, start = as.Date("2015-01-01"), end = as.Date("2019-12-31"))
  key <- paste(base$firm, base$period_end)
  q_prev <- vapply(lagged$period_end, function(e) {
    format(as.Date(cut(e, "quarter")) - 1)
  }, "")
  j <- match(paste(lagged$firm, q_prev), key)
  ok <- !is.na(j)
  expect_true(sum(ok) > 50)
  expect_identical(lagged$event_items[ok], base$event_items[j[ok]])
  expect_identical(lagged$disclosure_items[ok], base$disclosure_items[j[ok]])

  # windows that start before the index are NA, never zero
  early <- base$period_end < as.Date("2015-12-31")
  expect_true(all(is.na(base$event_items[early])))
  expect_false(anyNA(base$event_items[!early]))
  late <- es_event_count(f, start = as.Date("2015-01-01"), end = as.Date("2019-06-30"))
  expect_true(all(is.na(late$event_items[late$period_end > as.Date("2019-06-30")])))

  # a fiscal-quarter panel: twelve months ending 31 May, firm without filings counts zero
  panel <- data.frame(
    firm = c("F01", "F01", "nobody"), period_end = as.Date(c("2018-05-31", "2015-05-31", "2018-05-31")),
    size = c(1, 2, 3)
  )
  p <- es_event_count(f, panel = panel, start = as.Date("2015-01-01"))
  expect_named(p, c("firm", "period_end", "size", "event_items", "disclosure_items"))
  ev <- f$item %in% es_8k_items$item[es_8k_items$driver == "Event-driven"]
  expect_identical(
    p$event_items[1],
    sum(f$firm == "F01" & ev & f$file_date > as.Date("2017-05-31") & f$file_date <= as.Date("2018-05-31"))
  )
  expect_true(is.na(p$event_items[2]))
  expect_identical(p$event_items[3], 0L)
  expect_identical(p$disclosure_items[3], 0L)
})

test_that("es_event_count cleans item codes, removes repeats and takes a custom coding", {
  f <- data.frame(
    cik = c(1, 1, 1, 1, 1, 2),
    filed = as.Date(c("2020-01-10", "2020-01-10", "2020-02-11", "2020-02-11", "2020-03-01", "2020-03-02")),
    code = c("Item 5.02", "5.02", "8.01", "9.01", "4", " 2.02 "),
    acc = c("a1", "a1", "a2", "a2", "a3", "b1")
  )
  expect_warning(
    out <- es_event_count(f, firm = "cik", date = "filed", item = "code", quarters = 1),
    class = "eventstudyfin_warning_unknown_item"
  )
  expect_named(out, c("cik", "period_end", "event_items", "disclosure_items"))
  expect_identical(out$event_items, c(2L, 0L))
  expect_identical(out$disclosure_items, c(1L, 1L))

  # bare column names, numeric codes, and one count per item and filing
  f$num <- c(5.02, 5.02, 8.01, 9.01, NA, 2.02)
  expect_warning(
    dedup <- es_event_count(f, firm = cik, date = filed, item = num, filing = acc, quarters = 1),
    class = "eventstudyfin_warning_unknown_item"
  )
  expect_identical(dedup$event_items, c(1L, 0L))

  recoded <- es_8k_items
  recoded$driver[recoded$item == "8.01"] <- "Event-driven"
  custom <- suppressWarnings(es_event_count(f, firm = "cik", date = "filed", item = "code", quarters = 1, items = recoded))
  expect_identical(custom$event_items, c(3L, 0L))
  expect_identical(custom$disclosure_items, c(0L, 1L))
})

test_that("es_event_count rejects bad input with classed errors", {
  f <- random_index(n = 20)
  expect_error(es_event_count(f, date = "filed"), class = "eventstudyfin_error_missing_column")
  expect_error(es_event_count(f, quarters = 0), class = "eventstudyfin_error_input")
  expect_error(es_event_count(f, panel = data.frame(firm = "F01")), class = "eventstudyfin_error_missing_column")
  dup <- rbind(es_8k_items, es_8k_items[1, ])
  expect_error(es_event_count(f, items = dup), class = "eventstudyfin_error_duplicate")
  f$item <- "99.99"
  expect_error(suppressWarnings(es_event_count(f)), class = "eventstudyfin_error_no_events")
})

test_that("es_confound_screen matches a direct count, by event date or filing date", {
  f <- random_index(n = 600, seed = 3)
  set.seed(4)
  events <- data.frame(
    firm = sample(unique(f$firm), 60, replace = TRUE),
    event_date = as.Date("2015-06-01") + sample(0:1500, 60, replace = TRUE),
    id = 1:60
  )
  ev_items <- es_8k_items$item[es_8k_items$driver == "Event-driven"]
  for (dating in c("event", "filing")) {
    s <- es_confound_screen(events, f, window = c(-2, 3), dating = dating)
    expect_named(s, c("firm", "event_date", "id", "confound_n", "confound_items"))
    d <- if (dating == "event") f$report_date else f$file_date
    for (i in seq_len(nrow(events))) {
      lag <- as.numeric(d - events$event_date[i])
      hit <- f$firm == events$firm[i] & f$item %in% ev_items & lag >= -2 & lag <= 3
      expect_identical(s$confound_n[i], sum(hit))
      expect_identical(
        s$confound_items[i],
        if (any(hit)) paste(sort(unique(f$item[hit])), collapse = ", ") else NA_character_
      )
    }
  }
})

test_that("es_confound_screen dates by event, falls back to filing dates and skips the focal filing", {
  f <- data.frame(
    firm = c("A", "A", "A", "B", "B"),
    report_date = as.Date(c("2021-03-01", "2021-03-01", NA, "2021-03-05", "2021-03-02")),
    file_date = as.Date(c("2021-03-05", "2021-03-05", "2021-03-03", "2021-03-05", "2021-03-02")),
    item = c("5.02", "9.01", "1.01", "2.02", "1.01"),
    acc = c("a1", "a1", "a2", "b1", "b2")
  )
  events <- data.frame(firm = c("A", "B", "C", "A"), event_date = as.Date(c("2021-03-02", "2021-03-02", "2021-03-02", NA)), acc = c("a2", "b2", "c1", "a9"))

  # the 1.01 of firm A has no event date and is placed at its filing date
  expect_message(s <- es_confound_screen(events, f), "Dated 1 item without")
  expect_identical(s$confound_n, c(2L, 1L, 0L, NA))
  expect_identical(s$confound_items, c("1.01, 5.02", "1.01", NA, NA))
  expect_silent(es_confound_screen(events, f, quiet = TRUE))

  # by filing date the 5.02 departure, filed three days later, drops out
  s_file <- es_confound_screen(events, f, dating = "filing")
  expect_identical(s_file$confound_n, c(1L, 1L, 0L, NA))
  expect_identical(s_file$confound_items[1], "1.01")

  # the focal event's own filing is not a confound
  s_own <- es_confound_screen(events, f, window = c(-1, 3), filing = "acc", quiet = TRUE)
  expect_identical(s_own$confound_n, c(1L, 0L, 0L, NA))

  # disclosure-driven items on request
  s_all <- es_confound_screen(events, f, window = c(0, 3), drivers = c("Event-driven", "Disclosure-driven"), quiet = TRUE)
  expect_identical(s_all$confound_items[2], "1.01, 2.02")
})

test_that("es_confound_screen counts trading days on a calendar", {
  cal <- seq(as.Date("2021-03-01"), as.Date("2021-03-31"), by = "day")
  cal <- cal[!format(cal, "%u") %in% c("6", "7")]
  f <- data.frame(
    firm = "A", report_date = as.Date(c("2021-03-06", "2021-03-10", "2021-03-03")),
    file_date = as.Date(c("2021-03-08", "2021-03-10", "2021-03-03")), item = c("1.01", "2.06", "5.02")
  )
  ev <- data.frame(firm = "A", event_date = as.Date("2021-03-05"))
  # calendar days: Saturday 6 and Wednesday 3 are within two days, Wednesday 10 is not
  expect_identical(es_confound_screen(ev, f, window = c(-2, 2))$confound_items, "1.01, 5.02")
  # trading days: Saturday moves to Monday 8 (day +1), Wednesday 10 is day +3
  s <- es_confound_screen(ev, f, window = c(-2, 2), calendar = cal)
  expect_identical(s$confound_items, "1.01, 5.02")
  expect_identical(es_confound_screen(ev, f, window = c(0, 3), calendar = cal)$confound_n, 2L)
})

test_that("es_confound_screen rejects bad input with classed errors", {
  f <- random_index(n = 20)
  ev <- data.frame(firm = "F01", event_date = as.Date("2016-01-01"))
  expect_error(es_confound_screen(ev, f[c("firm", "file_date", "item")]), class = "eventstudyfin_error_missing_column")
  expect_s3_class(es_confound_screen(ev, f[c("firm", "file_date", "item")], dating = "filing"), "tbl_df")
  expect_error(es_confound_screen(ev, f, window = c(2, -2)), class = "eventstudyfin_error_window")
  expect_error(es_confound_screen(ev, f, dating = "both"), class = "eventstudyfin_error_input")
  expect_error(es_confound_screen(ev, f, filing = "acc"), class = "eventstudyfin_error_missing_column")
})
