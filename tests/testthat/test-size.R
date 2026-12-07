# Size and power beyond the daily CAR tests covered by es_brown_warner():
# BHARs, cross-sectional regressions, group splits, volume, volatility,
# bootstrap, money values, calendar-time portfolios and the overlap actions
# of es_data(). Each replication draws a fresh sample with no effect (size)
# or a known effect (power).

size_sample <- function(seed, n = 40, ...) {
  sim <- es_simulate(
    n_events = n, seed = seed, pre_days = 140, post_days = 30,
    volume = TRUE, ...
  )
  sim$events$mcap <- exp(sim$events$size)
  d <- es_data(sim$returns, sim$events,
    market = "mkt", rf = "rf",
    factors = c(smb = "smb", hml = "hml"), volume = "turnover",
    estimation_window = c(-130, -11), event_window = c(-10, 25), quiet = TRUE
  )
  list(d = d, f = es_fit(d, quiet = TRUE))
}

# p-values of every procedure on one sample, named "<area>:<procedure>"
size_pvalues <- function(s) {
  d <- s$d
  f <- s$f
  tag <- function(area, x, nm) stats::setNames(x, paste0(area, ":", nm))
  car <- es_test(f, window = c(0, 10))
  bhar <- es_test(f, window = c(0, 20), measure = "bhar")
  bhar_m <- es_test(f, window = c(0, 20), measure = "bhar", benchmark = "market")
  cs <- vapply(c("HC1", "HC3", "classical"), function(se) {
    es_cross_section(f, car ~ size, window = c(-1, 1), se = se)$coef$p_value[2]
  }, 0)
  cs["wls"] <- es_cross_section(f, car ~ size, window = c(-1, 1), weights = "wls")$coef$p_value[2]
  cs["portfolio"] <- es_cross_section(f, car ~ size, window = c(-1, 1), portfolio = TRUE)$coef$p_value[2]
  sp <- es_split(f, by = "size", groups = 2, window = c(-1, 1))$difference
  vol <- es_test(es_volume(d), window = c(0, 0))
  vol_m <- es_test(es_volume(d, model = "market"), window = c(0, 2), test = c("t", "bmp", "grank"))
  boot <- vapply(c("t", "percentile", "skew_adj"), function(m) {
    es_bootstrap(f, window = c(0, 10), method = m, n_boot = 99, seed = 1)$result$p_value
  }, 0)
  boot["bhar_skew_adj"] <- es_bootstrap(f,
    window = c(0, 20), measure = "bhar", method = "skew_adj",
    n_boot = 99, seed = 1
  )$result$p_value
  val <- es_value(f, window = c(0, 1), mcap = "mcap", quiet = TRUE)$summary
  ct <- c(
    ff3 = es_calendar_time(d, window = c(1, 20), model = "ff3")$coef$p_value[1],
    market_hac = es_calendar_time(d, window = c(1, 20), model = "market", se = "HAC")$coef$p_value[1]
  )
  c(
    tag("car", car$p_value, car$test),
    tag("bhar", bhar$p_value, bhar$test),
    tag("bhar_market", bhar_m$p_value, bhar_m$test),
    tag("cross_section", cs, names(cs)),
    tag("split", unlist(sp[c("t_p_value", "w_p_value", "kw_p_value")]), c("t", "wilcoxon", "kruskal")),
    tag("volatility", es_volatility(f, window = c(0, 5))$summary$p_value, "u"),
    tag("volume", vol$p_value, vol$test),
    tag("volume_market", vol_m$p_value, vol_m$test),
    tag("bootstrap", boot, names(boot)),
    # an interval that excludes zero counts as a rejection
    tag("value", c(
      2 * pt(-abs(val$total / val$total_se), val$n_clusters - 1),
      as.numeric(val$total_low <= 0 & val$total_high >= 0)
    ), c("total", "interval")),
    tag("calendar_time", ct, names(ct))
  )
}

test_that("BHAR, cross-section, split, volume, volatility, bootstrap, value and calendar-time tests keep their size", {
  skip_if_not_slow()
  p <- do.call(rbind, lapply(1:100, function(i) size_pvalues(size_sample(2000 + i))))
  rate <- colMeans(p < 0.05)
  # 100 replications: a 5% rate has a Monte Carlo sd of 2.2%
  expect_equal(names(rate)[rate > 0.12], character())
  # KP divides by the estimation-window residual correlation, which overstates
  # the correlation of events on different dates (es_diagnose() flags this)
  ok <- rate[names(rate) != "volume:kp"]
  expect_gt(mean(ok), 0.03)
  area <- tapply(ok, sub(":.*", "", names(ok)), mean)
  expect_equal(names(area)[area < 0.01], character())
})

test_that("size holds under fat tails and event-induced variance", {
  skip_if_not_slow()
  stress <- function(seed, ...) {
    p <- do.call(rbind, lapply(1:50, function(i) size_pvalues(size_sample(seed + i, ...))))
    colMeans(p < 0.05)
  }
  # 50 replications: a 5% rate has a Monte Carlo sd of 3.1%
  tails <- stress(6000, dist = "t", t_df = 3)
  # a squared, skewed statistic: see es_volatility()
  expect_equal(setdiff(names(tails)[tails > 0.16], "volatility:u"), character())
  ev <- stress(7000, event_variance = 2, abnormal_window = c(0, 20))
  # Patell and Sefcik-Thompson take variance from the estimation window
  # (Boehmer et al. 1991); the volatility test should reject here
  expect_equal(
    setdiff(names(ev)[ev > 0.16], c("car:patell", "cross_section:portfolio", "volatility:u")),
    character()
  )
  expect_gt(ev[["volatility:u"]], 0.8)
})

test_that("the same procedures detect an effect", {
  skip_if_not_slow()
  p <- do.call(rbind, lapply(1:20, function(i) {
    # +8% return spread over days 0..20 and +0.5 log turnover on each of them
    s <- size_sample(3000 + i,
      abnormal = 0.08, abnormal_window = c(0, 20),
      abnormal_volume = 0.5
    )
    size_pvalues(s)
  }))
  rate <- colMeans(p < 0.05)
  hit <- rate[grepl("^(car|bhar|bhar_market|volume|volume_market|bootstrap|calendar_time):", names(rate))]
  expect_equal(names(hit)[hit < 0.5], character())
})

test_that("cross-sectional slopes and group differences detect a real determinant", {
  skip_if_not_slow()
  p <- do.call(rbind, lapply(1:20, function(i) {
    z <- withr::with_seed(4000 + i, stats::rnorm(40))
    s <- size_sample(4000 + i, abnormal = 0.03 * z, abnormal_window = c(-1, 1))
    ev <- s$f$events
    ev$size <- z[match(ev$firm, sprintf("F%03d", 1:40))]
    s$f$events <- ev
    cs <- vapply(c("HC1", "HC3", "classical"), function(se) {
      es_cross_section(s$f, car ~ size, window = c(-1, 1), se = se)$coef$p_value[2]
    }, 0)
    sp <- es_split(s$f, by = "size", groups = 2, window = c(-1, 1))$difference
    c(cs,
      wls = es_cross_section(s$f, car ~ size, window = c(-1, 1), weights = "wls")$coef$p_value[2],
      portfolio = es_cross_section(s$f, car ~ size, window = c(-1, 1), portfolio = TRUE)$coef$p_value[2],
      unlist(sp[c("t_p_value", "w_p_value", "kw_p_value")])
    )
  }))
  rate <- colMeans(p < 0.05)
  expect_equal(names(rate)[rate < 0.7], character())
})

test_that("masking keeps nominal size and beats dropping on power", {
  skip_if_not_slow()
  base <- list(
    n_events = 60, events_per_firm = 4, test = c("t", "bmp"),
    estimation_window = c(-250, -11), event_window = c(-5, 5), event_variance = 3
  )
  size <- do.call(es_exclusion_sim, c(base, list(n_sims = 120, abnormal = 0, seed = 31)))$summary
  # 120 replications: a 5% rate has a Monte Carlo sd of 2%
  expect_true(all(size$rejection_rate[size$overlap == "mask"] <= 0.11))
  pw <- do.call(es_exclusion_sim, c(base, list(n_sims = 40, abnormal = 0.01, seed = 32)))$summary
  expect_equal(unique(pw$n_events[pw$overlap == "mask"]), 60)
  get <- function(o, v) pw[[v]][pw$overlap == o]
  expect_true(all(get("mask", "rmse") < 0.75 * get("drop", "rmse")))
  expect_true(all(get("mask", "rejection_rate") > get("drop", "rejection_rate")))
})
