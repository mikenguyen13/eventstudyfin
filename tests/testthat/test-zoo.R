# Data with the roles of every named factor model, reusing the simulated
# Fama-French columns under the other families' names.
all_factor_data <- function() {
  sim <- small_sim()
  r <- sim$returns
  r$me <- r$smb
  r$ia <- r$cma
  r$roe <- r$rmw
  r$eg <- r$hml
  r$smb_sy <- r$smb
  r$mgmt <- r$cma
  r$perf <- r$rmw
  r$pead <- r$umd
  r$fin <- r$hml
  r$hml_m <- r$hml
  roles <- c(
    "smb", "hml", "rmw", "cma", "umd", "me", "ia", "roe", "eg",
    "smb_sy", "mgmt", "perf", "pead", "fin", "hml_m"
  )
  es_data(r, sim$events,
    market = "mkt", rf = "rf", factors = roles,
    estimation_window = c(-130, -11), event_window = c(-5, 10),
    min_estimation = 60, quiet = TRUE
  )
}

test_that("named factor models match lm() on excess returns", {
  d <- all_factor_data()
  id <- d$events$event_id[3]
  p <- d$panel[d$panel$event_id == id & d$panel$window == "estimation", ]
  p$ex <- p$ret - p$rf
  specs <- list(
    ff6 = c("mktrf", "smb", "hml", "rmw", "cma", "umd"),
    q4 = c("mktrf", "me", "ia", "roe"),
    q5 = c("mktrf", "me", "ia", "roe", "eg"),
    sy4 = c("mktrf", "smb_sy", "mgmt", "perf"),
    dhs3 = c("mktrf", "pead", "fin"),
    bs6 = c("mktrf", "smb", "ia", "roe", "umd", "hml_m")
  )
  for (nm in names(specs)) {
    f <- es_fit(d, nm)
    m <- lm(reformulate(specs[[nm]], "ex"), data = p)
    got <- unlist(f$params[f$params$event_id == id, c("alpha", paste0("beta_", specs[[nm]]))])
    expect_equal(got, coef(m), tolerance = 1e-10, ignore_attr = TRUE, label = nm)
    expect_equal(f$params$sigma[f$params$event_id == id], summary(m)$sigma, tolerance = 1e-12)
  }
})

test_that("es_factor_roles() names the roles each model needs", {
  expect_equal(es_factor_roles("q5"), c("mktrf", "me", "ia", "roe", "eg"))
  expect_equal(es_factor_roles(c("ff3", "dhs3")), c("mktrf", "smb", "hml", "pead", "fin"))
  expect_error(es_factor_roles("market"), class = "eventstudyfin_error_input")
})

zoo_data <- function(n_common = 2, p = 12, seed = 3) {
  set.seed(seed)
  sim <- small_sim()
  md <- unique(sim$returns[c("date", "mkt", "rf")])
  md <- md[order(md$date), ]
  n <- nrow(md)
  common <- matrix(rnorm(n_common * n, 0, 0.01), n)
  md[paste0("z", seq_len(p))] <- common %*% matrix(rnorm(n_common * p), n_common) +
    matrix(rnorm(p * n, 0, 0.002), n)
  r <- sim$returns[c("firm", "date", "ret")]
  list(
    d = es_data(r, sim$events,
      market = "mkt", rf = "rf", market_data = md, factors = paste0("z", seq_len(p)),
      estimation_window = c(-130, -11), event_window = c(-5, 10),
      min_estimation = 60, quiet = TRUE
    ),
    zoo = paste0("z", seq_len(p))
  )
}

test_that("es_model_zoo() is OLS on the estimation-window components", {
  z <- zoo_data()
  f <- es_fit(z$d, es_model_zoo(z$zoo, k = 3))
  id <- f$params$event_id[2]
  p <- z$d$panel[z$d$panel$event_id == id, ]
  est <- p[p$window == "estimation" & !is.na(p$ret), ]
  evt <- p[p$window == "event", ]
  Z <- as.matrix(est[z$zoo])
  mu <- colMeans(Z)
  s <- apply(Z, 2, sd)
  W <- svd(scale(Z))$v[, 1:3]
  pcs <- function(x) sweep(sweep(as.matrix(x[z$zoo]), 2, mu), 2, s, "/") %*% W
  X <- cbind(1, est$mktrf, pcs(est))
  X0 <- cbind(1, evt$mktrf, pcs(evt))
  m <- lm.fit(X, est$ret - est$rf)
  sigma <- sqrt(sum(m$residuals^2) / (nrow(X) - ncol(X)))
  got <- f$params[f$params$event_id == id, ]
  expect_equal(unlist(got[c("alpha", "beta_mktrf", "beta_pc1", "beta_pc2", "beta_pc3")]),
    m$coefficients,
    tolerance = 1e-10, ignore_attr = TRUE
  )
  expect_equal(got$sigma, sigma, tolerance = 1e-12)
  ar <- f$ar[f$ar$event_id == id & f$ar$window == "event", ]
  expect_equal(ar$expected, as.vector(evt$rf + X0 %*% m$coefficients), tolerance = 1e-12)
  # MacKinlay (1997) eq. 8 with the components as regressors
  C <- diag(nrow(X0)) + X0 %*% solve(crossprod(X)) %*% t(X0)
  expect_equal(ar$var_ar, sigma^2 * diag(C), tolerance = 1e-10)
  expect_equal(got$k, 3L)
  expect_equal(got$zoo_r2, sum(svd(scale(Z))$d[1:3]^2) / sum(svd(scale(Z))$d^2), tolerance = 1e-12)
})

test_that("es_model_zoo() uses no event-window factor data in the fit", {
  z <- zoo_data()
  f1 <- es_fit(z$d, es_model_zoo(z$zoo, k = 2))
  d2 <- z$d
  evt <- d2$panel$window == "event"
  d2$panel$z1[evt] <- d2$panel$z1[evt] + 1
  f2 <- es_fit(d2, es_model_zoo(z$zoo, k = 2))
  expect_equal(f1$params$beta_pc1, f2$params$beta_pc1)
  expect_equal(f1$params$sigma, f2$params$sigma)
})

test_that("k = 'er' recovers the number of common factors", {
  for (n_common in c(1, 3)) {
    z <- zoo_data(n_common = n_common, p = 15)
    f <- es_fit(z$d, es_model_zoo(z$zoo, k = "er"))
    expect_true(all(f$params$k == n_common))
  }
})

test_that("es_model_zoo() without factors takes every factor role", {
  z <- zoo_data()
  a <- es_fit(z$d, "zoo")
  b <- es_fit(z$d, es_model_zoo(z$zoo))
  expect_equal(a$params$beta_pc1, b$params$beta_pc1)
  expect_equal(es_fit(z$d, es_model_zoo(extra = character()))$params$k[1], 5L)
  expect_error(es_model_zoo()$fit(data.frame()), class = "eventstudyfin_error_model")
})

test_that("es_model_zoo() uses the factors that cover each event", {
  z <- zoo_data(p = 6)
  late <- z$d$panel$date < sort(unique(z$d$panel$date))[150]
  z$d$panel$z6[late] <- NA # z6 starts mid-sample
  f <- es_fit(z$d, es_model_zoo(z$zoo, k = 2))
  expect_equal(nrow(f$params), nrow(z$d$events))
  covered <- tapply(!is.na(z$d$panel$z6), z$d$panel$event_id, all)
  expect_equal(f$params$n_factors, ifelse(covered[f$params$event_id], 6L, 5L), ignore_attr = TRUE)
  expect_false(anyNA(f$ar$expected[f$ar$window == "event"]))
})

test_that("es_model_zoo() rejects components the factors do not span", {
  z <- zoo_data(p = 5)
  z$d$panel$z5 <- z$d$panel$z1 + z$d$panel$z2
  expect_error(es_fit(z$d, es_model_zoo(z$zoo, k = 5)), "span only 4")
  expect_true(all(es_fit(z$d, es_model_zoo(z$zoo, k = "er"))$params$k <= 4))
})

test_that("es_model_zoo() checks its inputs", {
  expect_error(es_model_zoo(c("mktrf", "z1")), "at least two")
  z <- zoo_data(p = 4)
  expect_error(es_model_zoo("z1"), class = "eventstudyfin_error_model")
  expect_error(es_model_zoo(z$zoo, k = 0), class = "eventstudyfin_error_input")
  expect_error(es_model_zoo(z$zoo, extra = 1), class = "eventstudyfin_error_model")
  expect_error(es_model_zoo(z$zoo, scale = NA), class = "eventstudyfin_error_model")
  expect_error(es_model_zoo(z$zoo, k = 6), "exceeds")
  sim <- small_sim()
  d <- es_data(sim$returns, sim$events,
    market = "mkt", rf = "rf",
    estimation_window = c(-130, -11), event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  expect_error(es_fit(d, "zoo"), class = "eventstudyfin_error_missing_role")
  z$d$panel$z1 <- 0
  expect_error(es_fit(z$d, es_model_zoo(z$zoo, k = 2)), "constant")
})
