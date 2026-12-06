test_that("es_match_controls ranks by distance, honours exact cells and LBT size bands", {
  firms <- unique(sim_returns$firm)
  set.seed(7)
  chars <- data.frame(
    firm = firms, size = exp(rnorm(length(firms), 6)), btm = runif(length(firms)),
    industry = rep(c("a", "b"), length.out = length(firms))
  )
  d <- es_data(sim_returns, sim_events[1:10, ], market = "mkt", event_window = c(-10, 20), quiet = TRUE)
  m <- es_match_controls(d, chars, vars = c("size", "btm"), exact = "industry", n = 3)
  ev <- d$events
  ind <- chars$industry[match(m$firm, chars$firm)]
  expect_equal(ind, chars$industry[match(ev$firm[match(m$event_id, ev$event_id)], chars$firm)])
  expect_false(any(m$firm == ev$firm[match(m$event_id, ev$event_id)]))
  expect_true(all(tapply(m$distance, m$event_id, function(x) !is.unsorted(x))))
  l <- es_match_controls(d, chars, vars = c("size", "btm"), n = 5, method = "lbt")
  me <- chars$size[match(ev$firm[match(l$event_id, ev$event_id)], chars$firm)]
  ratio <- chars$size[match(l$firm, chars$firm)] / me
  expect_true(all(ratio >= 0.7 & ratio <= 1.3))
  # point in time: a later observation is ignored
  later <- transform(chars, date = as.Date("2030-01-01"), size = 1)
  pit <- es_match_controls(d, rbind(transform(chars, date = as.Date("2015-01-01")), later),
    vars = c("size", "btm"), n = 3
  )
  expect_equal(pit$firm, es_match_controls(d, chars, vars = c("size", "btm"), n = 3)$firm)
  # the shape es_model_control(controls = ) expects
  expect_true(all(c("event_id", "firm") %in% names(m)))
})

test_that("pseudo-portfolio bootstrap: hand-computed BHAR, p-value and reproducibility", {
  firms <- unique(sim_returns$firm)
  set.seed(7)
  chars <- data.frame(
    firm = firms, size = exp(rnorm(length(firms), 6)), btm = runif(length(firms)),
    industry = rep(c("a", "b"), length.out = length(firms))
  )
  d <- es_data(sim_returns, sim_events[1:10, ], market = "mkt", event_window = c(-10, 20), quiet = TRUE)
  pool <- es_match_controls(d, chars, vars = "size", n = 5)
  ps <- es_pseudo_portfolio(d, pool, window = c(0, 20), n_sims = 199, seed = 3)
  expect_identical(ps, es_pseudo_portfolio(d, pool, window = c(0, 20), n_sims = 199, seed = 3))
  b <- es_bhar(es_fit(d, quiet = TRUE), window = c(0, 20), benchmark = "market")
  expect_equal(ps$estimate, mean(b$bhar))
  expect_equal(ps$adjusted, ps$estimate - mean(ps$draws))
  expect_true(ps$p_value > 0 && ps$p_value <= 1)
  expect_true(all(c("term", "estimate", "p.value") %in% names(tidy(ps))))
  expect_s3_class(autoplot(ps), "ggplot")
})

test_that("es_event_time aligns intraday bars to event time", {
  t0 <- as.POSIXct("2024-03-01 09:30", tz = "UTC")
  set.seed(2)
  bars <- data.frame(
    firm = rep(c("A", "B"), each = 300), time = rep(t0 + 60 * (0:299), 2),
    ret = rnorm(600, 0, 1e-3), mkt = rep(rnorm(300, 0, 1e-3), 2)
  )
  ev <- data.frame(firm = c("A", "B"), event_time = t0 + 60 * c(250, 260) + 30)
  al <- es_event_time(bars, ev, window = c(-200, 30))
  zero <- al[al$event_time == 0, ]
  expect_equal(zero$time, t0 + 60 * c(251, 261))
  expect_equal(range(al$event_time), c(-200, 30))
  dd <- es_data(al,
    event_time = "event_time", event_id = "event_id", market = "mkt",
    estimation_window = c(-200, -21), event_window = c(-20, 30), quiet = TRUE
  )
  expect_equal(nrow(es_fit(dd, quiet = TRUE)$params), 2)
})

test_that("es_match_controls skips events it cannot match, with a warning", {
  d <- es_data(sim_returns, sim_events[1:4, ], market = "mkt", quiet = TRUE)
  ev <- d$events
  firms <- unique(sim_returns$firm)
  chars <- data.frame(firm = firms, size = 100 + seq_along(firms), btm = 0.5, industry = "x")
  chars <- chars[chars$firm != ev$firm[1], ] # no characteristics
  chars$industry[chars$firm == ev$firm[2]] <- "solo" # alone in its cell
  expect_warning(
    m <- es_match_controls(d, chars, vars = "size", exact = "industry", n = 2),
    class = "eventstudyfin_warning_no_match"
  )
  expect_setequal(m$event_id, ev$event_id[3:4])
  # LBT keeps candidates within 30% of the event firm's size
  chars$size[chars$firm == ev$firm[3]] <- 1e6
  expect_warning(
    l <- es_match_controls(d, chars, vars = c("size", "btm"), exact = "industry", method = "lbt"),
    class = "eventstudyfin_warning_no_match"
  )
  expect_setequal(l$event_id, ev$event_id[4])
  expect_error(
    es_match_controls(d, chars[chars$firm == ev$firm[2], ], vars = "size"),
    class = "eventstudyfin_error_no_events"
  )
})

test_that("pseudo-portfolio results print and glance", {
  firms <- unique(sim_returns$firm)
  chars <- data.frame(firm = firms, size = seq_along(firms))
  d <- es_data(sim_returns, sim_events[1:10, ], market = "mkt", event_window = c(-10, 20), quiet = TRUE)
  ps <- es_pseudo_portfolio(d, es_match_controls(d, chars, vars = "size", n = 5),
    window = c(0, 20), n_sims = 199, seed = 1
  )
  expect_output(print(ps), "Ikenberry pseudo-portfolio bootstrap, BHAR(0,20), 10 events, 199 draws", fixed = TRUE)
  expect_equal(glance(ps)[c("nobs", "n_sims", "median_pool")], tibble::tibble(nobs = 10L, n_sims = 199L, median_pool = 5))
})

test_that("es_event_time keeps given ids and leaves out events it cannot place", {
  t0 <- as.POSIXct("2024-03-01 09:30", tz = "UTC")
  bars <- data.frame(firm = "A", time = t0 + 60 * (0:99), ret = 0)
  ev <- data.frame(
    firm = c("A", "C", "A"), event_time = t0 + 60 * c(50, 10, 500),
    id = c("a_mid", "c_unknown", "a_after_close")
  )
  al <- es_event_time(bars, ev, window = c(-5, 5), event_id = "id")
  expect_equal(unique(al$event_id), "a_mid")
  expect_equal(nrow(al), 11)
  expect_error(es_event_time(bars, ev[c(1, 1), ], window = c(-5, 5), event_id = "id"), class = "eventstudyfin_error_duplicate")
})
