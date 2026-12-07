cs_fit <- function() es_fit(small_data(n = 30, seed = 3))

test_that("OLS, WLS and HC standard errors match lm() and sandwich", {
  skip_if_not_installed("sandwich")
  f <- cs_fit()
  car <- es_car(f, c(-1, 1))
  m <- lm(car ~ size + true_beta, data = car)
  for (type in c("HC0", "HC1", "HC2", "HC3")) {
    cs <- es_cross_section(f, car ~ size + true_beta, window = c(-1, 1), se = type)
    expect_equal(cs$coef$estimate, unname(coef(m)))
    expect_equal(cs$coef$std_error, unname(sqrt(diag(sandwich::vcovHC(m, type = type)))))
  }
  cl <- es_cross_section(f, car ~ size, se = "classical")
  m1 <- lm(car ~ size, data = car)
  expect_equal(cl$coef$std_error, unname(coef(summary(m1))[, 2]))
  expect_equal(cl$r_squared, summary(m1)$r.squared)
  expect_equal(cl$adj_r_squared, summary(m1)$adj.r.squared)
  w <- es_cross_section(f, car ~ size, weights = "wls", se = "classical")
  mw <- lm(car ~ size, data = car, weights = 1 / var_car)
  expect_equal(w$coef$estimate, unname(coef(mw)))
  expect_equal(w$coef$std_error, unname(coef(summary(mw))[, 2]))
  expect_equal(w$r_squared, summary(mw)$r.squared)
  # a data frame of CARs works too, and extra covariates join by event_id
  extra <- data.frame(event_id = car$event_id, z = seq_len(nrow(car)))
  expect_equal(es_cross_section(car, car ~ size)$coef$estimate, unname(coef(m1)))
  expect_equal(nrow(es_cross_section(f, car ~ z, data = extra)$coef), 2)
})

test_that("clustered standard errors match sandwich::vcovCL (one- and two-way)", {
  skip_if_not_installed("sandwich")
  s <- small_sim(n = 30, seed = 5)
  s$events$event_date <- s$events$event_date[rep(1:10, 3)] # 10 shared dates
  s$events$industry <- rep(c("a", "b", "c", "d", "e"), 6)
  d <- es_data(s$returns, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  f <- es_fit(d)
  car <- es_car(f, c(-1, 1))
  car$date <- f$events$trading_date[match(car$event_id, f$events$event_id)]
  m <- lm(car ~ size, data = car)
  one <- es_cross_section(f, car ~ size, se = "cluster")
  expect_equal(
    one$coef$std_error,
    unname(sqrt(diag(sandwich::vcovCL(m, cluster = ~date, type = "HC1"))))
  )
  expect_equal(one$coef$df, rep(length(unique(car$date)) - 1, 2))
  two <- es_cross_section(f, car ~ size, se = "cluster", cluster = c("date", "industry"))
  expect_equal(
    two$coef$std_error,
    unname(sqrt(diag(sandwich::vcovCL(m, cluster = ~ date + industry, type = "HC1", multi0 = FALSE))))
  )
  expect_output(print(two), "by date and industry")
  expect_error(es_cross_section(f, car ~ size, se = "cluster", cluster = "nope"),
    class = "eventstudyfin_error_missing_column"
  )
})

test_that("Sefcik-Thompson portfolio inference (known answer)", {
  f <- cs_fit()
  ols <- es_cross_section(f, car ~ size, window = c(-1, 1))
  pf <- es_cross_section(f, car ~ size, window = c(-1, 1), portfolio = TRUE)
  expect_equal(pf$coef$estimate, ols$coef$estimate)
  # by hand: portfolio weights, then the time series of portfolio residuals
  car <- es_car(f, c(-1, 1))
  X <- cbind(1, car$size)
  W <- X %*% solve(crossprod(X))
  est <- f$ar[f$ar$window == "estimation", ]
  R <- tapply(est$ar, list(est$event_id, est$event_time), sum)[car$event_id, ]
  R <- R[, colSums(is.na(R)) == 0]
  P <- t(W) %*% R
  expect_equal(pf$coef$std_error, sqrt(3) * apply(P, 1, sd))
  expect_equal(pf$coef$df, rep(ncol(R) - 1, 2))
  # the portfolio CAR equals the coefficient
  ar <- es_ar(f, c(-1, 1))
  A <- tapply(ar$ar, list(ar$event_id, ar$event_time), sum)[car$event_id, ]
  expect_equal(unname(rowSums(t(W) %*% A)), pf$coef$estimate)
  expect_error(es_cross_section(car, car ~ size, portfolio = TRUE), "needs an es_fit")
})

test_that("BHAR regressions and errors", {
  f <- cs_fit()
  b <- es_cross_section(f, bhar ~ size, measure = "bhar", window = c(0, 5), weights = "wls")
  bh <- es_bhar(f, c(0, 5))
  wt <- 1 / (f$params$sigma^2 * bh$n_days)
  expect_equal(b$coef$estimate, unname(coef(lm(bhar ~ size, data = bh, weights = wt))))
  expect_error(es_cross_section(f, ~size), "two-sided")
  expect_error(es_cross_section(f, car ~ missing_var), class = "eventstudyfin_error_missing_column")
  expect_s3_class(glance(b), "tbl_df")
  expect_equal(tidy(b)$std.error, b$coef$std_error)
})

test_that("autoplot draws coefficients with confidence intervals", {
  cs <- es_cross_section(cs_fit(), car ~ size + true_beta, window = c(-1, 1))
  p <- autoplot(cs)
  expect_s3_class(p, "ggplot")
  expect_equal(levels(p$data$term), c("true_beta", "size"))
  expect_true(all(p$data$low < p$data$estimate & p$data$estimate < p$data$high))
  expect_length(levels(autoplot(cs, intercept = TRUE)$data$term), 3)
})

test_that("es_cross_section reports variance inflation factors", {
  fit <- es_fit(small_data(n = 30), quiet = TRUE)
  cs <- es_cross_section(fit, car ~ size + true_beta, window = c(-1, 1))
  d <- cs$data
  ref <- 1 / (1 - summary(lm(size ~ true_beta, d))$r.squared)
  expect_equal(unname(cs$vif[["size"]]), ref, tolerance = 1e-10)
  expect_equal(generics::glance(cs)$max_vif, max(cs$vif))
  expect_output(print(cs), "largest VIF")
})

test_that("without an intercept the VIFs are uncentred", {
  fit <- es_fit(small_data(n = 30), quiet = TRUE)
  cs <- es_cross_section(fit, car ~ 0 + size + true_beta, window = c(-1, 1))
  ref <- 1 / (1 - summary(lm(size ~ 0 + true_beta, cs$data))$r.squared)
  expect_equal(unname(cs$vif[["size"]]), ref, tolerance = 1e-10)
  # dummies for every level are orthogonal, not collinear
  fit$events$grp <- rep(c("a", "b"), length.out = nrow(fit$events))
  expect_equal(unname(es_cross_section(fit, car ~ 0 + grp, window = c(-1, 1))$vif), c(1, 1))
})
