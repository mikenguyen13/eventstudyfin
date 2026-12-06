demo_source <- function(name = "demo", market_data = TRUE) {
  es_source(name, fetch = function(events = NULL, firms = NULL, ...) {
    r <- sim_returns[c("firm", "date", "ret")]
    ev <- if (is.null(events)) sim_events else events
    if (!is.null(firms)) {
      r <- r[r$firm %in% firms, ]
      ev <- ev[ev$firm %in% firms, ]
    }
    md <- data.frame(
      date = sim_factors$date, market = sim_factors$mkt, rf = sim_factors$rf,
      smb = sim_factors$smb, hml = sim_factors$hml
    )
    if (market_data) {
      list(returns = r, events = ev, market_data = md)
    } else {
      list(returns = merge(r, md, by = "date"), events = ev)
    }
  }, label = "Demo adapter", version = "1.2.3")
}

test_that("contract is documented and versioned", {
  ct <- es_contract()
  expect_s3_class(ct, "tbl_df")
  expect_true(all(c("returns", "events", "market_data") %in% ct$table))
  expect_match(es_contract_version(), "^[0-9]+\\.[0-9]+\\.[0-9]+$")
})

test_that("es_validate accepts contract tables and rejects bad ones", {
  expect_silent(es_validate(sim_returns, "returns"))
  expect_silent(es_validate(sim_events, "events"))
  expect_error(es_validate(sim_returns[c("firm", "ret")], "returns"),
    class = "eventstudyfin_error_missing_column"
  )
  bad <- sim_returns[1:5, c("firm", "date", "ret")]
  bad$ret <- bad$ret * 100 + 5
  expect_error(es_validate(bad, "returns"), class = "eventstudyfin_error_return_scale")
  md <- data.frame(date = rep(sim_factors$date[1], 2), market = c(0.01, 0.02))
  expect_error(es_validate(md, "market_data"), class = "eventstudyfin_error_duplicate")
  ev <- sim_events
  ev$event_id <- "same"
  expect_error(es_validate(ev, "events"), class = "eventstudyfin_error_duplicate")
})

test_that("a source adapter feeds es_data with canonical roles", {
  src <- demo_source()
  d <- es_data(source = src, quiet = TRUE)
  direct <- es_data(sim_returns, sim_events,
    market = "mkt", rf = "rf",
    factors = c(smb = "smb", hml = "hml"), quiet = TRUE
  )
  expect_equal(d$panel, direct$panel)
  expect_equal(d$spec$source$name, "demo")
  expect_equal(d$spec$source$version, "1.2.3")
  f <- es_fit(d, "ff3")
  expect_equal(nrow(f$params), 40)
  # source_args and events are forwarded to fetch()
  d2 <- es_data(source = src, source_args = list(firms = c("F001", "F002")), quiet = TRUE)
  expect_equal(nrow(d2$events), 2)
  d3 <- es_data(events = sim_events[1:3, ], source = src, quiet = TRUE)
  expect_equal(nrow(d3$events), 3)
  # roles carried on the returns rows when there is no market_data
  d4 <- es_data(source = demo_source(market_data = FALSE), quiet = TRUE)
  expect_true(all(c("market", "rf", "smb", "hml", "mktrf") %in% names(d4$panel)))
})

test_that("source registry and source errors", {
  on.exit(es_unregister("demo_reg", "source"))
  es_register_source(demo_source("demo_reg"))
  expect_true("demo_reg" %in% es_list_sources()$name)
  expect_equal(nrow(es_data(source = "demo_reg", quiet = TRUE)$events), 40)
  expect_error(es_register_source(demo_source("demo_reg")), class = "eventstudyfin_error_registry")
  expect_error(es_data(source = "nope"), class = "eventstudyfin_error_source")
  expect_error(es_data(sim_returns, source = demo_source()), class = "eventstudyfin_error_input")
  broken <- es_source("broken", fetch = function(events = NULL, ...) stop("connection refused"))
  err <- expect_error(es_data(source = broken), class = "eventstudyfin_error_source")
  expect_match(conditionMessage(err), "connection refused")
  shape <- es_source("shape", fetch = function(events = NULL, ...) sim_returns)
  expect_error(es_data(source = shape), class = "eventstudyfin_error_source")
  bad_tbl <- es_source("badtbl", fetch = function(events = NULL, ...) {
    list(returns = sim_returns[c("firm", "ret")], events = sim_events)
  })
  expect_error(es_data(source = bad_tbl), class = "eventstudyfin_error_missing_column")
  expect_error(es_source("old", fetch = function(...) NULL, contract = "0.9.0"),
    class = "eventstudyfin_error_source"
  )
  expect_output(print(demo_source()), "Demo adapter")
})

test_that("class predicates, validators and subclassing", {
  d <- es_data(sim_returns, sim_events, market = "mkt", quiet = TRUE)
  f <- es_fit(d)
  expect_true(is_es_data(d))
  expect_true(is_es_fit(f))
  expect_false(is_es_fit(d))
  expect_true(is_es_model(f$model))
  expect_true(is_es_test_method(es_test_bmp()))
  expect_true(is_es_source(demo_source()))
  expect_true(is_event_study(event_study(sim_returns, sim_events, market = "mkt", quiet = TRUE)))
  expect_silent(validate_es_data(d))
  expect_silent(validate_es_fit(f))
  broken <- f
  broken$ar$sar <- NULL
  expect_error(validate_es_fit(broken), class = "eventstudyfin_error_class")
  broken2 <- f
  broken2$cov <- NULL
  expect_error(validate_es_fit(broken2), class = "eventstudyfin_error_class")
  expect_error(validate_es_data(f), class = "eventstudyfin_error_class")
  sub <- f
  class(sub) <- c("my_fit", class(sub))
  expect_equal(es_test(sub, "bmp"), es_test(f, "bmp"))
  expect_equal(es_aar(sub), es_aar(f))
})

test_that("es_check_source passes a good adapter and pinpoints failures", {
  good <- es_source("good", fetch = function(events = NULL, ...) {
    list(
      returns = sim_returns[c("firm", "date", "ret")],
      events = if (is.null(events)) sim_events else events,
      market_data = data.frame(date = sim_factors$date, market = sim_factors$mkt)
    )
  })
  ok <- es_check_source(good)
  expect_s3_class(ok, "es_source_check")
  expect_true(all(ok$status == "pass"))
  expect_no_error(es_check_source(good, events = sim_events[1:5, ], strict = TRUE))

  bad <- es_source("bad", fetch = function(events = NULL, ...) {
    r <- as.data.frame(sim_returns[c("firm", "date", "ret")])
    r$firm <- factor(r$firm)
    ev <- as.data.frame(sim_events)
    ev$firm[1] <- "ZZZ"
    list(returns = r, events = ev)
  })
  res <- es_check_source(bad)
  expect_equal(
    res$check[res$status == "fail"],
    c("ids are character and dates are Date", "every event firm has returns")
  )

  down <- es_source("down", fetch = function(events = NULL, ...) stop("no connection"))
  res <- es_check_source(down)
  expect_equal(res$status[2], "fail")
  expect_true(all(res$status[-(1:2)] == "skip"))
  expect_error(es_check_source(down, strict = TRUE), class = "eventstudyfin_error_source")
})

test_that("es_check_source prints one line per check", {
  down <- es_source("down", fetch = function(events = NULL, ...) stop("no connection"))
  res <- es_check_source(down)
  out <- capture.output(print(res))
  expect_match(out[1], sprintf("1 passed, 1 failed, %d skipped", nrow(res) - 2), fixed = TRUE)
  expect_match(out[3], "[FAIL] fetch() runs: no connection", fixed = TRUE)
  expect_true(all(startsWith(trimws(out[-(1:3)]), "[skip]")))
})
