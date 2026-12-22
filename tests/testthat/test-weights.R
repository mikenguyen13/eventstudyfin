# User weights in es_test() and es_cross_section(), checked against lm(),
# sandwich and hand computations.

# 15 firms with 3 events each on 15 shared dates, and a market-cap column.
weighted_fit <- function() {
  s <- small_sim(n = 45, seed = 11, events_per_firm = 3)
  s$events$event_date <- s$events$event_date[rep(1:15, 3)]
  s$events$mcap <- exp(stats::qnorm(seq(0.02, 0.98, length.out = 45)))[c(seq(1, 45, 2), seq(2, 44, 2))]
  d <- es_data(s$returns, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  es_fit(d, quiet = TRUE)
}

car_with_dates <- function(f, w = c(-1, 1)) {
  car <- es_car(f, w)
  car$date <- f$events$trading_date[match(car$event_id, f$events$event_id)]
  car
}

test_that("weighted t and cluster tests match WLS with sandwich HC1 and CR1", {
  skip_if_not_installed("sandwich")
  f <- weighted_fit()
  car <- car_with_dates(f)
  r <- es_test(f, test = c("t", "cluster"), window = c(-1, 1), weights = "mcap")
  m <- lm(car ~ 1, data = car, weights = mcap)
  expect_equal(r$estimate, rep(unname(coef(m)), 2), tolerance = 1e-12)
  expect_equal(r$statistic[1], unname(coef(m) / sqrt(sandwich::vcovHC(m, type = "HC1")[1, 1])), tolerance = 1e-10)
  expect_equal(r$df[1], nrow(car) - 1)
  vcl <- sandwich::vcovCL(m, cluster = ~date, type = "HC1")
  expect_equal(r$statistic[2], unname(coef(m) / sqrt(vcl[1, 1])), tolerance = 1e-10)
  expect_equal(r$df[2], length(unique(car$date)) - 1)
  expect_equal(r$n, rep(nrow(car), 2))
  expect_equal(r$weights, rep("mcap", 2))
  # median and share positive stay unweighted
  expect_equal(r$median[1], stats::median(car$car))
})

test_that("weighted crude test uses the weighted portfolio's estimation-window residual", {
  f <- weighted_fit()
  car <- es_car(f, c(-2, 1))
  r <- es_test(f, test = "crude", window = c(-2, 1), weights = "mcap")
  w <- car$mcap / sum(car$mcap)
  est <- f$ar[f$ar$window == "estimation" & !is.na(f$ar$ar), ]
  wi <- w[match(est$event_id, car$event_id)]
  p <- tapply(wi * est$ar, est$event_time, sum) / tapply(wi, est$event_time, sum)
  expect_equal(r$estimate, sum(w * car$car), tolerance = 1e-12)
  expect_equal(r$statistic, sum(w * car$car) / (2 * sd(p)), tolerance = 1e-10)
  expect_equal(r$df, length(p) - 1)
})

test_that("per_firm counts each firm once within the test sample", {
  skip_if_not_installed("sandwich")
  f <- weighted_fit()
  car <- car_with_dates(f)
  expect_gt(max(table(car$firm)), 1)
  r <- es_test(f, test = c("t", "cluster"), window = c(-1, 1), weights = "per_firm")
  expect_equal(r$estimate[1], mean(tapply(car$car, car$firm, mean)), tolerance = 1e-12)
  wf <- 1 / as.vector(table(car$firm)[car$firm])
  m <- lm(car ~ 1, data = car, weights = wf)
  expect_equal(r$statistic[1], unname(coef(m) / sqrt(sandwich::vcovHC(m, type = "HC1")[1, 1])), tolerance = 1e-10)
  # trimming changes the firms' counts, and the weights follow
  tr <- es_test(f, test = "t", window = c(-1, 1), weights = "per_firm", trim = 0.1)
  q <- quantile(car$car, c(0.1, 0.9))
  ref <- car[car$car >= q[1] & car$car <= q[2], ]
  expect_true(any(table(ref$firm) < table(car$firm)[names(table(ref$firm))]))
  expect_equal(tr$n, nrow(ref))
  expect_equal(tr$estimate, mean(tapply(ref$car, ref$firm, mean)), tolerance = 1e-12)
  expect_false(isTRUE(all.equal(tr$estimate, r$estimate[1])))
})

test_that("equal weights reproduce the unweighted tests", {
  f <- weighted_fit()
  f$events$one <- 2
  for (tn in c("t", "crude", "cluster")) {
    expect_equal(
      es_test(f, test = tn, window = c(-1, 1), weights = "one")$statistic,
      es_test(f, test = tn, window = c(-1, 1))$statistic,
      tolerance = 1e-12
    )
  }
  # one event per firm: per_firm is equal weighting
  g <- es_fit(small_data(n = 20), quiet = TRUE)
  expect_equal(
    es_test(g, test = "t", window = c(0, 0), weights = "per_firm")$statistic,
    es_test(g, test = "t", window = c(0, 0))$statistic,
    tolerance = 1e-12
  )
})

test_that("defaults are unchanged and weights default to the t test", {
  f <- weighted_fit()
  d <- es_test(f, window = c(-1, 1))
  expect_false("weights" %in% names(d))
  expect_equal(d$test, es_default_tests("car"))
  wt <- es_test(f, window = c(-1, 1), weights = "mcap")
  expect_equal(wt$test, "t")
  expect_equal(es_test(f, measure = "bhar", window = c(0, 5), weights = "mcap")$test, "t")
  expect_equal(unname(es_list_tests()$name[es_list_tests()$weighted]), c("t", "crude", "cluster"))
})

test_that("events with a missing or zero weight are left out", {
  f <- weighted_fit()
  ids <- f$params$event_id
  f$events$mcap[f$events$event_id %in% ids[1:3]] <- c(NA, 0, NA)
  car <- es_car(f, c(-1, 1))
  car <- car[!is.na(car$mcap) & car$mcap > 0, ]
  r <- es_test(f, test = "t", window = c(-1, 1), weights = "mcap")
  expect_equal(r$n, nrow(car))
  expect_equal(r$estimate, weighted.mean(car$car, car$mcap), tolerance = 1e-12)
  f$events$mcap <- NA_real_
  expect_error(es_test(f, test = "t", window = c(-1, 1), weights = "mcap"), class = "eventstudyfin_error_no_events")
})

test_that("weights give clear errors", {
  f <- weighted_fit()
  expect_error(es_test(f, test = c("t", "bmp"), weights = "mcap"), "`bmp` does not accept `weights`",
    class = "eventstudyfin_error_test"
  )
  expect_error(es_test(f, test = c("corrado", "patell"), weights = "mcap"), "es_portfolio\\(weights = \\)")
  expect_error(es_test(f, test = "pw", weights = "per_firm"), class = "eventstudyfin_error_test")
  expect_error(es_test(f, weights = "nope"), class = "eventstudyfin_error_missing_column")
  expect_error(es_test(f, weights = "firm"), "package manages")
  expect_error(es_test(f, weights = c("mcap", "size")), class = "eventstudyfin_error_input")
  f$events$neg <- -f$events$mcap
  expect_error(es_test(f, weights = "neg"), class = "eventstudyfin_error_column_type")
  f$events$per_firm <- 1
  expect_error(es_test(f, weights = "per_firm"), "ambiguous")
  expect_error(es_test(f, measure = "bhar", window = c(0, 5), test = "crude", weights = "mcap"),
    class = "eventstudyfin_error_test"
  )
})

test_that("custom tests opt in to weights", {
  f <- weighted_fit()
  plain <- es_test_method("plain", function(ctx) list(statistic = 0, distribution = "normal"))
  expect_false(plain$weighted)
  expect_error(es_test(f, test = plain, weights = "mcap"), "`plain` does not accept")
  seen <- NULL
  wz <- es_test_method("wz", function(ctx) {
    seen <<- ctx$weights
    list(statistic = 0, distribution = "normal", estimate = sum(ctx$weights * ctx$values))
  }, weighted = TRUE)
  expect_output(print(wz), "Accepts es_test(weights = )", fixed = TRUE)
  r <- es_test(f, test = list(wz, "t"), window = c(-1, 1), weights = "mcap")
  expect_equal(sum(seen), 1)
  expect_length(seen, r$n[1])
  expect_equal(r$estimate[1], r$estimate[2])
  expect_error(es_test_method("x", identity, weighted = NA), class = "eventstudyfin_error_test")
})

test_that("es_table notes the weights", {
  f <- weighted_fit()
  tab <- es_table(es_test(f, test = c("t", "cluster"), window = c(-1, 1), weights = "per_firm"))
  expect_match(attr(tab, "notes"), "CAAR and tests weighted so that each firm counts once")
  expect_no_match(attr(es_table(es_test(f, test = "t", window = c(-1, 1))), "notes"), "weighted")
})

test_that("cross-section user weights match lm(weights = ) with sandwich errors", {
  skip_if_not_installed("sandwich")
  f <- weighted_fit()
  f$events$ind <- rep(letters[1:4], length.out = nrow(f$events))
  car <- car_with_dates(f)
  m <- lm(car ~ size, data = car, weights = mcap)
  for (type in c("classical", "HC0", "HC1", "HC2", "HC3")) {
    cs <- es_cross_section(f, car ~ size, weights = "mcap", se = type)
    ref <- if (type == "classical") vcov(m) else sandwich::vcovHC(m, type = type)
    expect_equal(cs$coef$estimate, unname(coef(m)), tolerance = 1e-10)
    expect_equal(cs$coef$std_error, unname(sqrt(diag(ref))), tolerance = 1e-10)
  }
  expect_equal(cs$r_squared, summary(m)$r.squared, tolerance = 1e-10)
  expect_equal(cs$sigma, summary(m)$sigma, tolerance = 1e-10)
  one <- es_cross_section(f, car ~ size, weights = "mcap", se = "cluster")
  expect_equal(one$coef$std_error, unname(sqrt(diag(sandwich::vcovCL(m, cluster = ~date, type = "HC1")))),
    tolerance = 1e-10
  )
  two <- es_cross_section(f, car ~ size, weights = "mcap", se = "cluster", cluster = c("date", "ind"))
  expect_equal(two$coef$std_error, unname(sqrt(diag(
    sandwich::vcovCL(m, cluster = ~ date + ind, type = "HC1", multi0 = FALSE)
  ))), tolerance = 1e-10)
  pf <- es_cross_section(f, car ~ size, weights = "per_firm", se = "HC1")
  wf <- 1 / as.vector(table(car$firm)[car$firm])
  mp <- lm(car ~ size, data = car, weights = wf)
  expect_equal(pf$coef$estimate, unname(coef(mp)), tolerance = 1e-10)
  expect_equal(pf$coef$std_error, unname(sqrt(diag(sandwich::vcovHC(mp, type = "HC1")))), tolerance = 1e-10)
  # a data frame of CARs and BHAR regressions take weights too
  expect_equal(es_cross_section(car, car ~ size, weights = "mcap")$coef$estimate, unname(coef(m)), tolerance = 1e-10)
  bh <- es_bhar(f, c(0, 5))
  b <- es_cross_section(f, bhar ~ size, measure = "bhar", window = c(0, 5), weights = "mcap")
  expect_equal(b$coef$estimate, unname(coef(lm(bhar ~ size, data = bh, weights = mcap))), tolerance = 1e-10)
})

test_that("Sefcik-Thompson portfolio errors use the WLS portfolio weights", {
  f <- weighted_fit()
  car <- es_car(f, c(-1, 1))
  pf <- es_cross_section(f, car ~ size, window = c(-1, 1), weights = "mcap", portfolio = TRUE)
  X <- cbind(1, car$size)
  W <- (X * car$mcap) %*% solve(crossprod(X * sqrt(car$mcap)))
  expect_equal(pf$coef$estimate, unname(drop(crossprod(W, car$car))), tolerance = 1e-10)
  est <- f$ar[f$ar$window == "estimation", ]
  R <- tapply(est$ar, list(est$event_id, est$event_time), sum)[car$event_id, ]
  R <- R[, colSums(is.na(R)) == 0]
  expect_equal(pf$coef$std_error, unname(sqrt(3) * apply(t(W) %*% R, 1, sd)), tolerance = 1e-10)
})

test_that("cross-section weights: labels, dropped events and errors", {
  f <- weighted_fit()
  f$events$mcap[f$events$event_id == f$params$event_id[1]] <- 0
  cs <- es_cross_section(f, car ~ size, weights = "mcap")
  expect_equal(cs$n, nrow(es_car(f, c(-1, 1))) - 1)
  expect_equal(cs$weights, "mcap")
  expect_output(print(cs), "WLS by mcap")
  expect_equal(generics::glance(cs)$weights, "mcap")
  expect_match(
    attr(es_table(list(es_cross_section(f, car ~ size), cs)), "notes"),
    "Estimation: OLS, WLS by mcap."
  )
  expect_no_match(attr(es_table(es_cross_section(f, car ~ size, weights = "wls")), "notes"), "Estimation")
  expect_output(print(es_cross_section(f, car ~ size, weights = "per_firm")), "each firm once")
  expect_error(es_cross_section(f, car ~ size, weights = "nope"), class = "eventstudyfin_error_missing_column")
  expect_error(es_cross_section(f, car ~ size, weights = "firm"), "package manages")
  car <- es_car(f, c(-1, 1))
  car$firm <- NULL
  expect_error(es_cross_section(car, car ~ size, weights = "per_firm"), class = "eventstudyfin_error_missing_column")
  expect_error(es_cross_section(f, car ~ size, weights = "per_firm", data = data.frame(
    event_id = f$params$event_id, per_firm = 1
  )), "ambiguous")
})
