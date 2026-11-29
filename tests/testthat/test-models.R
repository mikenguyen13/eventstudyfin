test_that("market model matches lm() coefficients, sigma and prediction errors", {
  d <- small_data()
  f <- es_fit(d, "market")
  id <- f$params$event_id[3]
  h <- hand_market_model(d, id)
  p <- f$params[f$params$event_id == id, ]
  expect_equal(unname(coef(h$model)), c(p$alpha, p$beta_market), tolerance = 1e-10)
  expect_equal(p$sigma, h$sigma, tolerance = 1e-12)
  expect_equal(p$df, h$n - 2)
  ar <- f$ar[f$ar$event_id == id & f$ar$window == "event", ]
  expect_equal(ar$ar, unname(h$ar), tolerance = 1e-12)
  # MacKinlay (1997) eq. 8: var(AR) = sigma^2 + var(prediction) = sigma^2 + se.fit^2
  expect_equal(ar$var_ar, h$sigma^2 + unname(h$se_fit)^2, tolerance = 1e-12)
  expect_equal(ar$sar, ar$ar / sqrt(ar$var_ar))
  # estimation-window residuals
  est <- f$ar[f$ar$event_id == id & f$ar$window == "estimation" & !is.na(f$ar$ar), ]
  expect_equal(est$ar, unname(residuals(h$model)), tolerance = 1e-12)
  expect_equal(est$sar, est$ar / h$sigma, tolerance = 1e-12)
})

test_that("forecast covariance matrix matches the OLS formula", {
  d <- small_data()
  f <- es_fit(d, "market")
  id <- f$params$event_id[1]
  h <- hand_market_model(d, id)
  C <- diag(nrow(h$X0)) + h$X0 %*% h$XtX_inv %*% t(h$X0)
  expect_equal(unname(f$cov[[id]]), C, tolerance = 1e-10)
})

test_that("constant-mean and market-adjusted models", {
  d <- small_data()
  fm <- es_fit(d, "mean")
  id <- fm$params$event_id[2]
  p <- d$panel[d$panel$event_id == id, ]
  est <- p$ret[p$window == "estimation" & !is.na(p$ret)]
  expect_equal(fm$params$alpha[2], mean(est))
  expect_equal(fm$params$sigma[2], sd(est))
  ar <- fm$ar[fm$ar$event_id == id & fm$ar$window == "event", ]
  expect_equal(ar$var_ar, rep(sd(est)^2 * (1 + 1 / length(est)), nrow(ar)))

  fa <- es_fit(d, "market_adjusted")
  ar <- fa$ar[fa$ar$event_id == id & fa$ar$window == "event", ]
  evt <- p[p$window == "event", ]
  expect_equal(ar$ar, evt$ret - evt$market)
  e <- (p$ret - p$market)[p$window == "estimation" & !is.na(p$ret)]
  expect_equal(fa$params$sigma[2], sqrt(sum(e^2) / length(e)))
  expect_equal(fa$params$df[2], length(e))
})

test_that("factor models match lm() on excess returns", {
  d <- small_data()
  id <- d$events$event_id[4]
  p <- d$panel[d$panel$event_id == id & d$panel$window == "estimation", ]
  p$ex <- p$ret - p$rf
  f3 <- es_fit(d, "ff3")
  m3 <- lm(ex ~ mktrf + smb + hml, data = p)
  expect_equal(unlist(f3$params[4, c("alpha", "beta_mktrf", "beta_smb", "beta_hml")]),
               coef(m3), tolerance = 1e-10, ignore_attr = TRUE)
  f4 <- es_fit(d, "carhart")
  m4 <- lm(ex ~ mktrf + smb + hml + umd, data = p)
  expect_equal(f4$params$beta_umd[4], unname(coef(m4)["umd"]), tolerance = 1e-10)
  f5 <- es_fit(d, "ff5")
  m5 <- lm(ex ~ mktrf + smb + hml + rmw + cma, data = p)
  expect_equal(f5$params$sigma[4], summary(m5)$sigma, tolerance = 1e-12)
  fc <- es_fit(d, "capm")
  mc <- lm(ex ~ 0 + mktrf, data = p)
  expect_equal(fc$params$beta_mktrf[4], unname(coef(mc)), tolerance = 1e-10)
  expect_false("alpha" %in% names(fc$params))
  # expected return adds back the risk-free rate
  evt <- d$panel[d$panel$event_id == id & d$panel$window == "event", ]
  ar <- f3$ar[f3$ar$event_id == id & f3$ar$window == "event", ]
  expect_equal(ar$expected, unname(evt$rf + predict(m3, newdata = evt)), tolerance = 1e-12)
})

test_that("missing roles produce an actionable error", {
  sim <- small_sim()
  d <- es_data(sim$returns, sim$events, market = "mkt", estimation_window = c(-130, -11),
               min_estimation = 60, quiet = TRUE)
  err <- expect_error(es_fit(d, "ff3"), class = "eventstudyfin_error_missing_role")
  expect_match(conditionMessage(err), "rf")
  expect_match(conditionMessage(err), "factors = c\\(")
  expect_error(es_fit(d, "nope"), class = "eventstudyfin_error_model")
  expect_error(es_fit(list(), "market"), class = "eventstudyfin_error_input")
})

test_that("custom models via es_model() and es_linear_model()", {
  d <- small_data()
  med <- es_model("median", fit = function(data) {
    m <- median(data$ret)
    list(coef = c(median = m), sigma = sd(data$ret - m), df = nrow(data) - 1,
         residuals = data$ret - m)
  }, predict = function(fitted, newdata) rep(fitted$coef[["median"]], nrow(newdata)))
  f <- es_fit(d, med)
  expect_true("median" %in% names(f$params))
  ar <- f$ar[f$ar$window == "event", ]
  expect_equal(ar$var_ar, f$params$sigma[match(ar$event_id, f$params$event_id)]^2)

  lm2 <- es_linear_model("two", regressors = c("market", "smb"))
  f2 <- es_fit(d, lm2)
  id <- d$events$event_id[1]
  p <- d$panel[d$panel$event_id == id & d$panel$window == "estimation", ]
  expect_equal(f2$params$beta_smb[1], unname(coef(lm(ret ~ market + smb, p))["smb"]),
               tolerance = 1e-10)

  bad <- es_model("bad", fit = function(data) list(coef = numeric()),
                  predict = function(f, n) 0)
  expect_error(es_fit(d, bad), class = "eventstudyfin_error_model")
  expect_error(es_model("x", fit = 1, predict = 2), class = "eventstudyfin_error_model")
  expect_error(es_linear_model("z", intercept = FALSE), class = "eventstudyfin_error_model")
})

test_that("collinear regressors drop the event with a reason", {
  sim <- small_sim()
  r <- sim$returns
  r$dup <- r$mkt
  d <- es_data(r, sim$events, market = "mkt", factors = c(dup = "dup"),
               estimation_window = c(-130, -11), min_estimation = 60, quiet = TRUE)
  m <- es_linear_model("collinear", regressors = c("market", "dup"))
  expect_error(es_fit(d, m, quiet = TRUE), class = "eventstudyfin_error_no_events")
})

test_that("model registry", {
  on.exit(es_unregister("reg_test", "model"))
  m <- es_linear_model("reg_test", "market", intercept = FALSE)
  es_register_model(m)
  expect_true("reg_test" %in% es_list_models()$name)
  expect_error(es_register_model(m), class = "eventstudyfin_error_registry")
  expect_silent(es_register_model(m, overwrite = TRUE))
  expect_error(es_register_model(es_linear_model("market", "market")),
               class = "eventstudyfin_error_registry")
  f <- es_fit(small_data(), "reg_test")
  expect_equal(f$model$name, "reg_test")
  expect_output(print(m), "reg_test")
})
