sim <- es_simulate_panel(n_firms = 60, seed = 1)
dp <- es_data(sim$returns, sim$events, market = "mkt", quiet = TRUE)

test_that("ridge weights match the closed form, effective df and brute-force LOO-CV", {
  set.seed(1)
  A <- matrix(rnorm(120 * 15), 120)
  b <- rnorm(120)
  r <- ridge_weights(A, b, 0.01, 120)
  K <- solve(crossprod(A) + 1.2 * diag(15))
  expect_equal(r$w, drop(K %*% crossprod(A, b)))
  expect_equal(r$edf, sum(diag(A %*% K %*% t(A))))
  cv <- ridge_weights(A, b, "cv", 120)
  loo <- function(lam) mean(vapply(1:120, function(i) {
    w <- solve(crossprod(A[-i, ]) + lam * diag(15), crossprod(A[-i, ], b[-i]))
    (b[i] - sum(A[i, ] * w))^2
  }, 0))
  grid <- mean(svd(A)$d^2) * 10^seq(-4, 1, length.out = 26)
  expect_equal(cv$lambda, grid[which.min(vapply(grid, loo, 0))])
})

test_that("synthetic control with negative weights", {
  f <- es_fit(dp, model = es_model_synth(negative = TRUE, penalty = "cv", intercept = TRUE),
              quiet = TRUE)
  expect_true(all(c("alpha", "n_donors", "penalty") %in% names(f$params)))
  expect_true(all(f$params$df < f$params$n_estimation - 1))
  expect_error(es_model_synth(negative = TRUE, sum_to_one = TRUE), class = "eventstudyfin_error_model")
  expect_error(es_model_synth(penalty = "cv"), class = "eventstudyfin_error_model")
})

test_that("gsynth pseudo-treated variance: hand computation for one control", {
  set.seed(3)
  Y <- matrix(rnorm(70 * 8, sd = 0.01), 70) + rnorm(70, sd = 0.01)
  n <- 60
  P <- pseudo_errors(Y, n, 1L, "unit", 100L)
  e1 <- {
    Z <- sweep(Y[, -1], 2, colMeans(Y[, -1]))
    Fh <- sqrt(70) * svd(Z)$u[, 1]
    m <- lm(Y[1:n, 1] ~ Fh[1:n])
    (Y[-(1:n), 1] - cbind(1, Fh[-(1:n)]) %*% coef(m)) / summary(m)$sigma
  }
  E <- vapply(1:8, function(j) {
    Z <- sweep(Y[, -j], 2, colMeans(Y[, -j]))
    Fh <- sqrt(70) * svd(Z)$u[, 1]
    m <- lm(Y[1:n, j] ~ Fh[1:n])
    drop((Y[-(1:n), j] - cbind(1, Fh[-(1:n)]) %*% coef(m)) / summary(m)$sigma)
  }, numeric(10))
  expect_equal(E[, 1], drop(e1))
  expect_equal(P, tcrossprod(E) / 8)

  fa <- es_fit(dp, model = es_model_gsynth(r = 1), quiet = TRUE)
  fp <- es_fit(dp, model = es_model_gsynth(r = 1, variance = "pseudo", n_pseudo = 20), quiet = TRUE)
  expect_equal(es_car(fp)$car, es_car(fa)$car)
  expect_false(isTRUE(all.equal(es_car(fp)$var_car, es_car(fa)$var_car)))
})

d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf", quiet = TRUE)
f <- es_fit(d, quiet = TRUE)

test_that("date-portfolio test: equals crude for one date, hand computation for several", {
  one <- sim_events
  one$event_date <- one$event_date[1]
  f1 <- es_fit(es_data(sim_returns, one, market = "mkt", quiet = TRUE), quiet = TRUE)
  r1 <- es_test(f1, test = c("crude", "date_portfolio"), window = c(-1, 1))
  expect_equal(r1$statistic[2], r1$statistic[1])
  expect_equal(r1$df[2], r1$df[1])

  r <- es_test(f, test = "date_portfolio", window = c(-1, 1))
  car <- es_car(f, window = c(-1, 1))
  g <- format(f$events$trading_date[match(car$event_id, f$events$event_id)])
  est <- f$ar[f$ar$window == "estimation", ]
  per <- sapply(split(seq_len(nrow(car)), g), function(ix) {
    p <- tapply(est$ar[est$event_id %in% car$event_id[ix]],
                est$event_time[est$event_id %in% car$event_id[ix]], mean)
    c(mean(car$car[ix]) / (sqrt(3) * sd(p)), length(p) - 1)
  })
  expect_equal(r$statistic, sum(per[1, ]) / sqrt(sum(per[2, ] / (per[2, ] - 2))))
  expect_equal(r$distribution, "normal")
})

test_that("Corrado rank averages over the firms present each day (estudy2 inflates by N/N_t)", {
  f2 <- f
  set.seed(5)
  f2$ar$ar[sample(nrow(f2$ar), 400)] <- NA
  r <- es_test(f2, test = "corrado", window = c(-1, 1))
  a <- f2$ar[!is.na(f2$ar$ar), ]
  U <- ave(a$ar, a$event_id, FUN = function(x) rank(x) / (length(x) + 1) - 0.5)
  Ub <- tapply(U, a$event_time, mean)
  Nt <- tapply(U, a$event_time, length)
  S <- sqrt(mean(Nt / length(unique(a$event_id)) * Ub^2))
  inw <- as.integer(names(Ub)) %in% -1:1
  expect_equal(r$statistic, sum(Ub[inw]) / (sqrt(3) * S))
})

test_that("wild bootstrap imposes the null and is reproducible", {
  b <- es_bootstrap(f, window = c(-1, 1), method = "wild", cluster = "date", n_boot = 499, seed = 2)
  expect_identical(b, es_bootstrap(f, window = c(-1, 1), method = "wild", cluster = "date",
                                   n_boot = 499, seed = 2))
  t <- es_bootstrap(f, window = c(-1, 1), method = "t", cluster = "date", n_boot = 499, seed = 2)
  expect_equal(b$result$statistic, t$result$statistic)
  expect_lt(abs(mean(b$draws[[1]])), 0.2)
  expect_true(b$result$conf_low < b$result$estimate && b$result$estimate < b$result$conf_high)
  # few clusters switch to Webb weights, which take six values
  few <- f
  few$events$trading_date <- rep(few$events$trading_date[1:5], length.out = nrow(few$events))
  bf <- es_bootstrap(few, window = c(-1, 1), method = "wild", cluster = "date", n_boot = 199, seed = 1)
  expect_gt(length(unique(round(bf$draws[[1]], 10))), 2^5)
})

test_that("calendar-time WLS weights days by portfolio size", {
  ct <- es_calendar_time(d, window = c(1, 60), model = "market", regression = "wls")
  p <- ct$portfolio[ct$used, ]
  ref <- lm(I(ret - rf) ~ mktrf, data = p, weights = n_firms)
  expect_equal(ct$coef$estimate, unname(coef(ref)))
  expect_equal(ct$coef$std_error, unname(sqrt(diag(vcov(ref)))))
  expect_equal(glance(ct)$regression, "wls")
})

test_that("BHAR straight from es_data() matches the fitted path and keeps IPOs", {
  a <- es_bhar(f, window = c(0, 10), benchmark = "market")
  b <- es_bhar(d, window = c(0, 10))
  expect_equal(b$bhar[match(a$event_id, b$event_id)], a$bhar)
  ipo <- as.data.frame(sim_events[1, ])
  ipo$firm <- "IPO"
  r <- as.data.frame(sim_returns[sim_returns$firm == sim_events$firm[1] &
                                   sim_returns$date >= ipo$event_date, ])
  r$firm <- "IPO"
  d2 <- es_data(rbind(as.data.frame(sim_returns), r), rbind(as.data.frame(sim_events), ipo),
                market = "mkt", quiet = TRUE)
  expect_false("IPO" %in% d2$panel$firm)
  bi <- es_bhar(d2, window = c(0, 20))
  row <- bi[bi$firm == "IPO", ]
  m <- sim_returns$mkt[match(r$date[1:21], sim_returns$date)]
  expect_equal(row$bhar, prod(1 + r$ret[1:21]) - prod(1 + m))
  expect_error(es_bhar(d, benchmark = "nope"), class = "eventstudyfin_error_missing_role")
})

test_that("es_check_source passes a good adapter and pinpoints failures", {
  good <- es_source("good", fetch = function(events = NULL, ...) {
    list(returns = sim_returns[c("firm", "date", "ret")],
         events = if (is.null(events)) sim_events else events,
         market_data = data.frame(date = sim_factors$date, market = sim_factors$mkt))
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
  expect_equal(res$check[res$status == "fail"],
               c("ids are character and dates are Date", "every event firm has returns"))

  down <- es_source("down", fetch = function(events = NULL, ...) stop("no connection"))
  res <- es_check_source(down)
  expect_equal(res$status[2], "fail")
  expect_true(all(res$status[-(1:2)] == "skip"))
  expect_error(es_check_source(down, strict = TRUE), class = "eventstudyfin_error_source")
})
