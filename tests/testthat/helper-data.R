# Small, fast datasets shared by the tests.
small_sim <- function(n = 12, seed = 1, ...) {
  es_simulate(n_events = n, seed = seed, pre_days = 140, post_days = 25, ...)
}

small_data <- function(n = 12, seed = 1, ..., sim_args = list()) {
  sim <- do.call(small_sim, c(list(n = n, seed = seed), sim_args))
  es_data(sim$returns, sim$events, market = "mkt", rf = "rf",
          factors = c(smb = "smb", hml = "hml", rmw = "rmw", cma = "cma", umd = "umd"),
          estimation_window = c(-130, -11), event_window = c(-5, 10),
          min_estimation = 60, quiet = TRUE, ...)
}

# Independent re-implementation of the per-event market-model regression
# with base R lm(), used as the reference for hand computations.
hand_market_model <- function(d, event_id) {
  p <- d$panel[d$panel$event_id == event_id, ]
  est <- p[p$window == "estimation" & !is.na(p$ret), ]
  evt <- p[p$window == "event", ]
  m <- lm(ret ~ market, data = est)
  pr <- predict(m, newdata = evt, se.fit = TRUE)
  list(model = m, est = est, evt = evt, ar = evt$ret - pr$fit,
       sigma = summary(m)$sigma, se_fit = pr$se.fit, n = nrow(est),
       X0 = cbind(1, evt$market), XtX_inv = solve(crossprod(cbind(1, est$market))))
}

# Monte Carlo size studies take minutes; opt in with
# EVENTSTUDYFIN_SLOW_TESTS=true (one CI job sets it).
skip_if_not_slow <- function() {
  skip_on_cran()
  skip_if_not(isTRUE(as.logical(Sys.getenv("EVENTSTUDYFIN_SLOW_TESTS"))),
              "slow Monte Carlo study; set EVENTSTUDYFIN_SLOW_TESTS=true")
}
