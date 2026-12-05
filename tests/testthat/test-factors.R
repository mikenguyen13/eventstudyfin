factor_data <- function(seed = 1, n_firms = 30) {
  set.seed(seed)
  firms <- sprintf("F%02d", seq_len(n_firms))
  dates <- seq(as.Date("2020-01-01"), by = "month", length.out = 30)
  r <- expand.grid(firm = firms, date = dates, stringsAsFactors = FALSE)
  r$ret <- rnorm(nrow(r), 0.01, 0.08)
  r$mktcap <- exp(rnorm(nrow(r), 5, 1))
  ch <- expand.grid(firm = firms, formation_date = as.Date(c("2020-07-01", "2021-07-01")),
                    stringsAsFactors = FALSE)
  ch$size <- exp(rnorm(nrow(ch), 5, 1))
  ch$bm <- exp(rnorm(nrow(ch)))
  ch$op <- rnorm(nrow(ch))
  ch$inv <- rnorm(nrow(ch))
  list(r = r, ch = ch)
}

# Hand computation of one factor on one date, straight from the definitions.
hand_factor <- function(r, ch, var, d, dependent = FALSE) {
  f <- max(ch$formation_date[ch$formation_date <= d])
  c0 <- ch[ch$formation_date == f, ]
  c0$s <- ifelse(c0$size <= quantile(c0$size, 0.5), "S", "B")
  grp3 <- function(x) {
    b <- quantile(x, c(0.3, 0.7))
    ifelse(x <= b[1], "L", ifelse(x <= b[2], "M", "H"))
  }
  c0$c <- if (dependent) ave(c0[[var]], c0$s, FUN = function(x) 0) else grp3(c0[[var]])
  if (dependent) for (sg in c("S", "B")) c0$c[c0$s == sg] <- grp3(c0[[var]][c0$s == sg])
  r <- r[order(r$firm, r$date), ]
  r$w <- ave(r$mktcap, r$firm, FUN = function(x) c(NA, head(x, -1)))
  x <- merge(r[r$date == d, ], c0[c("firm", "s", "c")], by = "firm")
  pr <- sapply(c("S_L", "S_M", "S_H", "B_L", "B_M", "B_H"), function(l) {
    y <- x[paste(x$s, x$c, sep = "_") == l, ]
    sum(y$ret * y$w) / sum(y$w)
  })
  list(hl = mean(pr[c("S_H", "B_H")]) - mean(pr[c("S_L", "B_L")]),
       smb = mean(pr[1:3]) - mean(pr[4:6]))
}

test_that("factors match a hand computation (independent and dependent sorts)", {
  dt <- factor_data()
  d <- as.Date("2021-03-01")
  f <- es_build_factors(dt$r, dt$ch, bm = "bm")
  h <- hand_factor(dt$r, dt$ch, "bm", d)
  expect_equal(f$hml[f$date == d], h$hl, tolerance = 1e-12)
  expect_equal(f$smb[f$date == d], h$smb, tolerance = 1e-12)
  f5 <- es_build_factors(dt$r, dt$ch, bm = "bm", op = "op", inv = "inv", sort = "dependent")
  d2 <- as.Date("2021-11-01")
  hb <- hand_factor(dt$r, dt$ch, "bm", d2, dependent = TRUE)
  ho <- hand_factor(dt$r, dt$ch, "op", d2, dependent = TRUE)
  hi <- hand_factor(dt$r, dt$ch, "inv", d2, dependent = TRUE)
  expect_equal(f5$hml[f5$date == d2], hb$hl, tolerance = 1e-12)
  expect_equal(f5$rmw[f5$date == d2], ho$hl, tolerance = 1e-12)
  expect_equal(f5$cma[f5$date == d2], -hi$hl, tolerance = 1e-12)
  expect_equal(f5$smb[f5$date == d2], mean(c(hb$smb, ho$smb, hi$smb)), tolerance = 1e-12)
})

test_that("market factor uses lagged weights; rf gives mktrf; no look-ahead before formation", {
  dt <- factor_data()
  f <- es_build_factors(dt$r, dt$ch, bm = "bm",
                        rf = data.frame(date = unique(dt$r$date), rf = 0.001))
  r <- dt$r[order(dt$r$firm, dt$r$date), ]
  r$w <- ave(r$mktcap, r$firm, FUN = function(x) c(NA, head(x, -1)))
  d <- as.Date("2020-05-01")
  x <- r[r$date == d, ]
  expect_equal(f$market[f$date == d], sum(x$ret * x$w) / sum(x$w), tolerance = 1e-12)
  expect_equal(f$mktrf, f$market - 0.001)
  # before the first formation date (2020-07-01) there is no value factor
  expect_true(all(is.na(f$hml[f$date < as.Date("2020-07-01")])))
  expect_true(all(!is.na(f$hml[f$date >= as.Date("2020-07-01")])))
  # the first date has no lagged weight
  expect_false(min(dt$r$date) %in% f$date)
})

test_that("breakpoint universe restricts breakpoints, not membership", {
  dt <- factor_data(n_firms = 40)
  dt$ch$main <- dt$ch$firm %in% sprintf("F%02d", 1:20)
  a <- es_build_factors(dt$r, dt$ch, bm = "bm")
  b <- es_build_factors(dt$r, dt$ch, bm = "bm", breakpoint_universe = "main")
  expect_false(isTRUE(all.equal(a$hml, b$hml)))
  expect_equal(a$market, b$market)
})

test_that("output feeds es_data() directly and inputs are validated", {
  dt <- factor_data()
  f <- es_build_factors(dt$r, dt$ch, bm = "bm", rf = data.frame(date = unique(dt$r$date), rf = 0.001))
  expect_true(all(c("market", "rf", "mktrf", "smb", "hml") %in% names(f)))
  expect_error(es_build_factors(dt$r, dt$ch, bm = "BM"), class = "eventstudyfin_error_missing_column")
  expect_error(es_build_factors(dt$r, dt$ch, breakpoints = c(0.7, 0.3)),
               class = "eventstudyfin_error_input")
  bad <- dt$r
  bad$ret <- bad$ret * 100
  expect_error(es_build_factors(bad, dt$ch), class = "eventstudyfin_error_return_scale")
  # size-only SMB when no characteristic is requested
  s <- es_build_factors(dt$r, dt$ch)
  expect_true("smb" %in% names(s) && !"hml" %in% names(s))
})

test_that("es_market_return weights by lagged market cap or equally", {
  r <- expand.grid(firm = c("A", "B"), date = as.Date("2024-01-01") + 0:2, stringsAsFactors = FALSE)
  r$ret <- c(0.01, 0.03, -0.02, 0.00, 0.04, 0.01)
  r$mktcap <- c(300, 100, 200, 200, 100, 300)
  v <- es_market_return(r)
  # day 1 has no lagged cap; day 2 uses day-1 caps, day 3 day-2 caps
  expect_equal(v$date, as.Date("2024-01-01") + 1:2)
  expect_equal(v$market, c((300 * -0.02 + 100 * 0) / 400, (200 * 0.04 + 200 * 0.01) / 400))
  expect_equal(v$n_firms, c(2, 2))
  e <- es_market_return(r[c("firm", "date", "ret")], weights = "equal")
  expect_equal(e$market, c(0.02, -0.01, 0.025))
  # es_build_factors uses the same market
  ch <- data.frame(firm = c("A", "B"), formation_date = as.Date("2023-07-01"), size = c(2, 1))
  expect_equal(es_build_factors(r, ch)$market, v$market)
  expect_error(es_market_return(r[c("firm", "date", "ret")]), class = "eventstudyfin_error_missing_column")
})

test_that("es_rf_from_yield converts annual yields and carries them forward", {
  y <- data.frame(date = as.Date(c("2024-01-05", "2024-01-02")), yield = c(5.1, 5))
  expect_error(es_rf_from_yield(y), "look like percent")
  rf <- es_rf_from_yield(y, percent = TRUE)
  expect_equal(rf$date, as.Date(c("2024-01-02", "2024-01-05")))
  expect_equal(rf$rf, (1 + c(0.05, 0.051))^(1 / 252) - 1)
  expect_equal(es_rf_from_yield(y, percent = TRUE, compounding = "simple", periods = 12)$rf,
               c(0.05, 0.051) / 12)
  on <- es_rf_from_yield(y, percent = TRUE, periods = 250, dates = as.Date("2024-01-01") + 0:5)
  expect_equal(on$rf, c(NA, rep((1.05)^(1 / 250) - 1, 3), rep((1.051)^(1 / 250) - 1, 2)))
})
