liq_prices <- function() {
  data.frame(firm = "A", date = as.Date("2024-01-01") + 0:2,
             ret = c(NA, 0.01, 0), close = c(10, 10.1, 10.1),
             high = c(10.2, 10.3, 10.5), low = c(9.8, 9.9, 10.2),
             bid = c(9.99, 10.08, 10.05), ask = c(10.01, 10.12, 10.15),
             volume = c(1000, 2000, 0))
}

test_that("quoted spread, Amihud, zero returns and range (known answers)", {
  px <- liq_prices()
  l <- es_liquidity(px, ret = "ret", close = "close", high = "high", low = "low", bid = "bid",
                    ask = "ask", volume = "volume")
  expect_equal(l$quoted_spread, (px$ask - px$bid) / ((px$ask + px$bid) / 2))
  expect_equal(l$amihud, c(NA, 0.01 / (10.1 * 2000) * 1e6, NA))
  expect_equal(l$zero_return, c(NA, 0, 1))
  expect_equal(l$parkinson, log(px$high / px$low) / sqrt(4 * log(2)))
  # dollar volume supplied directly
  px$dv <- c(1, 4, 0)
  expect_equal(es_liquidity(px, ret = "ret", dollar_volume = "dv", measures = "amihud")$amihud,
               c(NA, 0.01 / 4 * 1e6, NA))
})

test_that("Corwin-Schultz with the overnight adjustment and Abdi-Ranaldo (known answers)", {
  px <- liq_prices()
  l <- es_liquidity(px, close = "close", high = "high", low = "low", measures = c("cs_spread", "ar_spread"))
  cs <- function(h0, l0, h1, l1) {
    b <- log(h0 / l0)^2 + log(h1 / l1)^2
    g <- log(max(h0, h1) / min(l0, l1))^2
    k <- 3 - 2 * sqrt(2)
    a <- (sqrt(2 * b) - sqrt(b)) / k - sqrt(g / k)
    max(2 * (exp(a) - 1) / (1 + exp(a)), 0)
  }
  # day 2: the low (9.9) is below the previous close, no adjustment
  expect_equal(l$cs_spread[2], cs(10.2, 9.8, 10.3, 9.9))
  # day 3: the low (10.2) is above the previous close (10.1), shift down by 0.1
  expect_equal(l$cs_spread[3], cs(10.3, 9.9, 10.4, 10.1))
  expect_true(is.na(l$cs_spread[1]))
  eta <- (log(px$high) + log(px$low)) / 2
  c0 <- log(px$close)
  expect_equal(l$ar_spread[2:3], sqrt(pmax(4 * (c0[1:2] - eta[1:2]) * (c0[1:2] - eta[2:3]), 0)))
})

test_that("Roll spread over a rolling window, zero for positive autocovariance", {
  set.seed(3)
  n <- 40
  r <- rnorm(n, 0, 0.01)
  px <- data.frame(firm = rep(c("A", "B"), each = n), date = rep(as.Date("2024-01-01") + 0:(n - 1), 2),
                   ret = c(r, cumsum(rnorm(n, 0, 0.01))))
  l <- es_liquidity(px, ret = "ret", measures = "roll", roll_window = 10)
  a <- l[l$firm == "A", ]
  expect_true(all(is.na(a$roll[1:4])))
  k <- 21:30
  cv <- cov(r[k], r[k - 1])
  expect_equal(a$roll[30], 2 * sqrt(max(-cv, 0)))
  expect_true(all(a$roll >= 0, na.rm = TRUE))
  # firm B's window does not borrow firm A's last returns
  expect_true(is.na(l$roll[l$firm == "B"][1]))
})

test_that("es_liquidity validates input", {
  px <- liq_prices()
  expect_error(es_liquidity(px, measures = "amihud", ret = "ret"), "need")
  expect_error(es_liquidity(px), "allow no liquidity measure")
  expect_error(es_liquidity(rbind(px, px), ret = "ret"), class = "eventstudyfin_error_duplicate")
  expect_error(es_liquidity(px, ret = "ret", measures = "bogus"), "must be among")
  # unsorted input comes back sorted by firm and date
  l <- es_liquidity(px[3:1, ], ret = "ret", measures = "zero_return")
  expect_equal(l$date, px$date)
})
