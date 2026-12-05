fit_sim <- function(...) {
  d <- small_data(...)
  es_fit(d, quiet = TRUE)
}

test_that("es_model_check matches lm, Box.test and Newey-West", {
  fit <- fit_sim()
  mc <- es_model_check(fit)
  expect_equal(nrow(mc), nrow(fit$params))
  id <- fit$params$event_id[2]
  h <- hand_market_model(small_data(), id)
  e <- unname(residuals(h$model))
  row <- mc[mc$event_id == id, ]
  expect_equal(row$r_squared, summary(h$model)$r.squared, tolerance = 1e-10)
  expect_equal(row$beta, unname(coef(h$model)[2]), tolerance = 1e-10)
  expect_equal(row$durbin_watson, sum(diff(e)^2) / sum(e^2), tolerance = 1e-10)
  expect_equal(row$ljung_box_p, Box.test(e, lag = min(10, length(e) %/% 5), type = "Ljung-Box")$p.value,
               tolerance = 1e-10)
  expect_equal(row$shapiro_p, shapiro.test(e)$p.value, tolerance = 1e-10)
  skip_if_not_installed("sandwich")
  L <- floor(4 * (length(e) / 100)^(2 / 9))
  V <- sandwich::NeweyWest(h$model, lag = L, prewhite = FALSE, adjust = TRUE)
  t_beta <- coef(h$model)[2] / sqrt(V[2, 2])
  expect_equal(row$beta_p, unname(2 * pt(-abs(t_beta), h$model$df.residual)), tolerance = 1e-8)
})

test_that("es_model_check omits coefficient tests for non-market models", {
  fit <- es_fit(small_data(), model = "mean", quiet = TRUE)
  mc <- es_model_check(fit)
  expect_false("beta" %in% names(mc))
  expect_true(all(is.finite(mc$acf1)))
})

test_that("es_pretrend is Hotelling's T^2 test", {
  fit <- fit_sim()
  pt <- es_pretrend(fit, window = c(-5, -1))
  a <- es_ar(fit, window = c(-5, -1))
  A <- do.call(rbind, lapply(split(a$ar, a$event_id), identity))
  A <- A[complete.cases(A), , drop = FALSE]
  ref <- anova(lm(A ~ 1), test = "Hotelling-Lawley")
  expect_equal(pt$statistic, ref$`approx F`[1], tolerance = 1e-8)
  expect_equal(pt$p_value, ref$`Pr(>F)`[1], tolerance = 1e-8)
  expect_equal(c(pt$df1, pt$df2), c(5, nrow(A) - 5))
  expect_error(es_pretrend(fit, window = c(-1, 1)), "before the event")
  expect_error(es_pretrend(fit_sim(n = 5), window = c(-5, -1)), "more complete events")
})

test_that("es_pretrend has about nominal size", {
  skip_on_cran()
  p <- vapply(1:40, function(s) es_pretrend(fit_sim(n = 30, seed = s), window = c(-5, -1))$p_value, 0)
  expect_lt(abs(mean(p < 0.10) - 0.10), 0.12)
})

test_that("es_joint_test matches a hand-built covariance under full clustering", {
  sim <- es_simulate(n_events = 8, clustered = TRUE, cross_correlation = 0.3, pre_days = 140,
                     post_days = 20, seed = 3)
  d <- es_data(sim$returns, sim$events, market = "mkt", estimation_window = c(-130, -11),
               event_window = c(-5, 5), quiet = TRUE)
  fit <- es_fit(d, quiet = TRUE)
  jt <- es_joint_test(fit, window = c(-1, 1))
  car <- es_car(fit, window = c(-1, 1))
  est <- es_ar(fit, estimation = TRUE)
  est <- est[est$window == "estimation", ]
  E <- tapply(est$ar, list(est$date, est$event_id), sum)[, car$event_id]
  V <- 3 * cov(E, use = "pairwise.complete.obs")
  diag(V) <- car$var_car
  expect_equal(jt$statistic[1], drop(t(car$car) %*% solve(V, car$car)), tolerance = 1e-8)
  expect_equal(jt$statistic[2], sum(car$car) / sqrt(sum(V)), tolerance = 1e-8)
  expect_equal(jt$df1[1], nrow(car))
  u <- solve(V, rep(1, nrow(car)))
  expect_equal(jt$estimate[3], sum(u * car$car) / sum(u), tolerance = 1e-8)
  expect_equal(jt$statistic[3], sum(u * car$car) / sqrt(sum(u)), tolerance = 1e-8)
  expect_equal(jt$estimate[2], mean(car$car))
})

test_that("es_joint_test reduces to independent events without shared days", {
  fit <- fit_sim()
  jt <- es_joint_test(fit, window = c(0, 0))
  car <- es_car(fit, window = c(0, 0))
  ov <- eventstudyfin:::window_overlap(fit, car$event_id, c(0, 0))
  if (all(attr(ov, "shared")[upper.tri(ov)] == 0)) {
    expect_equal(jt$statistic[1], sum(car$car^2 / car$var_car), tolerance = 1e-10)
  }
  expect_true(all(jt$p_value >= 0 & jt$p_value <= 1))
})
