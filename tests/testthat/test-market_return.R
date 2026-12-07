# Two dates: market caps on day 1 weight the returns of day 2.
cap_panel <- function(mktcap) {
  n <- length(mktcap)
  data.frame(
    firm = rep(sprintf("F%d", seq_len(n)), 2), date = rep(as.Date("2024-01-01") + 0:1, each = n),
    ret = c(rep(0, n), seq_len(n) / 100), mktcap = c(mktcap, rep(1, n))
  )
}

# Closed form min(cap, lambda * v), with lambda from the k largest weights held at the cap.
closed_cap <- function(v, cap) {
  v <- v / sum(v)
  s <- sort(v, decreasing = TRUE)
  lambda <- function(k) (1 - k * cap) / sum(s[(k + 1):length(s)])
  k <- 0
  while (lambda(k) * s[k + 1] > cap) k <- k + 1
  pmin(cap, lambda(k) * v)
}

test_that("value and equal weights are unchanged and carry no audit columns", {
  r <- cap_panel(c(50, 30, 10, 10))
  v <- es_market_return(r)
  expect_named(v, c("date", "n_firms", "market"))
  expect_null(attr(v, "weights"))
  expect_equal(v$market, sum(c(50, 30, 10, 10) * (1:4) / 100) / 100, tolerance = 1e-15)
  expect_equal(es_market_return(r, "equal")$market, c(0, 0.025))
})

test_that("capped weights match hand computations with one and several capping rounds", {
  # 0.5 is held at 0.35, its excess lifts 0.3 to 0.39, held too, and the 0.1s share the rest
  expect_equal(cap_weights(c(0.5, 0.3, 0.1, 0.1), 0.35), c(0.35, 0.35, 0.15, 0.15), tolerance = 1e-15)
  # round 1 holds 0.30 and 0.20, round 2 holds 0.14 and 0.12 (now 0.196 and 0.168), round 3
  # holds 0.10 (now 1/6), and 0.08 and 0.06 share the last 0.25
  v <- c(0.30, 0.20, 0.14, 0.12, 0.10, 0.08, 0.06)
  expect_equal(cap_weights(v, 0.15), c(rep(0.15, 5), 1 / 7, 3 / 28), tolerance = 1e-15)
  expect_equal(cap_weights(v * 37, 0.15), cap_weights(v, 0.15), tolerance = 1e-15)
  expect_equal(cap_weights(v, 0.5), v)
  expect_equal(cap_weights(v, 1 / 7), rep(1 / 7, 7))
  expect_equal(cap_weights(c(3, 1), 0.4), c(0.5, 0.5))

  r <- cap_panel(c(50, 30, 10, 10))
  m <- es_market_return(r, weights = "capped", cap = 0.35)
  w <- c(0.35, 0.35, 0.15, 0.15)
  expect_named(m, c("date", "n_firms", "market", "n_capped"))
  expect_equal(m$market, sum(w * (1:4) / 100), tolerance = 1e-15)
  expect_equal(m$n_capped, 2L)
  a <- attr(m, "weights")
  expect_equal(a$firm, sprintf("F%d", 1:4))
  expect_equal(a$weight, w, tolerance = 1e-15)
  m7 <- es_market_return(cap_panel(v * 100), weights = "capped", cap = 0.15)
  expect_equal(m7$n_capped, 5L)
  expect_equal(attr(m7, "weights")$weight, c(rep(0.15, 5), 1 / 7, 3 / 28), tolerance = 1e-15)
})

test_that("capped weights equal the closed form on every date and sum to one", {
  set.seed(3)
  r <- expand.grid(firm = sprintf("F%02d", 1:40), date = as.Date("2024-01-01") + 0:20, stringsAsFactors = FALSE)
  r$ret <- rnorm(nrow(r), 0, 0.02)
  r$mktcap <- exp(rnorm(nrow(r), 5, 2))
  r$ret[c(45, 300)] <- NA
  m <- es_market_return(r, weights = "capped", cap = 0.05)
  a <- attr(m, "weights")
  expect_true(all(a$weight <= 0.05))
  expect_equal(as.vector(tapply(a$weight, a$date, sum)), rep(1, nrow(m)), tolerance = 1e-14)
  r$v <- ave(r$mktcap, r$firm, FUN = function(x) c(NA, head(x, -1)))
  for (d in as.list(m$date)) {
    x <- r[r$date == d & !is.na(r$v) & !is.na(r$ret), ]
    cf <- closed_cap(x$v, 0.05)
    expect_equal(a$weight[a$date == d], cf, tolerance = 1e-14)
    expect_equal(m$market[m$date == d], sum(cf * x$ret), tolerance = 1e-14)
    expect_equal(m$n_capped[m$date == d], sum(cf >= 0.05 - 1e-14))
  }
  expect_gt(min(m$n_capped), 1)
})

test_that("too few firms for the cap gives equal weights and a warning", {
  r <- cap_panel(c(60, 30, 10))
  expect_warning(m <- es_market_return(r, weights = "capped", cap = 0.2), "cannot hold on 1 date",
    class = "eventstudyfin_warning"
  )
  expect_equal(m$market, 0.02, tolerance = 1e-15)
  expect_equal(m$n_capped, 3L)
})

test_that("free float multiplies lagged market cap and works with capped weights", {
  r <- expand.grid(firm = c("A", "B"), date = as.Date("2024-01-01") + 0:2, stringsAsFactors = FALSE)
  r$ret <- c(0.01, 0.03, -0.02, 0.00, 0.04, 0.01)
  r$mktcap <- c(300, 100, 200, 200, 100, 300)
  r$ff <- c(0.5, 1, 0.25, 1, 1, 1)
  # day 2 uses day-1 cap times day-1 float (150, 100), day 3 day-2 values (50, 200)
  expect_equal(
    es_market_return(r, float = "ff")$market,
    c(150 * -0.02 / 250, (50 * 0.04 + 200 * 0.01) / 250),
    tolerance = 1e-15
  )
  # weights 0.6/0.4 and 0.2/0.8 capped at 0.55
  expect_equal(
    es_market_return(r, "capped", cap = 0.55, float = "ff")$market,
    c(0.55 * -0.02, 0.45 * 0.04 + 0.55 * 0.01),
    tolerance = 1e-15
  )
  r$one <- 1
  expect_identical(es_market_return(r, float = "one"), es_market_return(r))
  r$ff[1] <- 0
  z <- es_market_return(r, float = "ff")
  expect_equal(z$n_firms, c(1L, 2L))
  expect_equal(z$market[1], 0)
})

test_that("cap and float are validated", {
  r <- cap_panel(c(50, 30, 10, 10))
  r$ff <- 0.5
  expect_error(es_market_return(r, weights = "capped"), "needs `cap`", class = "eventstudyfin_error_input")
  for (bad in list(0, 1, 1.5, NA_real_, c(0.1, 0.2), "0.1")) {
    expect_error(es_market_return(r, "capped", cap = bad), "needs `cap`", class = "eventstudyfin_error_input")
  }
  expect_error(es_market_return(r, cap = 0.1), "only used with", class = "eventstudyfin_error_input")
  expect_error(es_market_return(r, "equal", float = "ff"), "value or capped", class = "eventstudyfin_error_input")
  expect_error(es_market_return(r, float = "FF"), class = "eventstudyfin_error_missing_column")
  r$ff <- 45
  expect_error(es_market_return(r, float = "ff"), "between 0 and 1", class = "eventstudyfin_error_input")
  r$ff <- "0.5"
  expect_error(es_market_return(r, float = "ff"), class = "eventstudyfin_error_column_type")
})
