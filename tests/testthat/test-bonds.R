test_that("bond returns, matched benchmarks and issuer aggregation (known answers)", {
  d0 <- as.Date("2024-01-02")
  b <- data.frame(
    bond = c("a1", "a1", "a2", "a2", "b1", "b1", "c1", "c1", "c1", "d1"),
    issuer = c("A", "A", "A", "A", "B", "B", "C", "C", "C", "D"),
    date = d0 + c(0, 1, 0, 1, 0, 1, 0, 1, 3, 2),
    price = c(100, 101, 99, 99, 100, 102, 90, 91, 92, 100),
    accrued = c(1, 1.1, 0.5, 0, 0, 0, 0, 0, 0, 0),
    coupon = c(0, 0, 0, 2, 0, 0, 0, 0, 0, 0),
    rating = c("A", "A", "A", "A", "A", "A", "BBB", "BBB", "BBB", "AAA"),
    maturity = c(2, 2, 2, 2, 2.5, 2.5, 5, 5, 5, 1),
    amount = c(100, 100, 300, 300, 200, 200, 50, 50, 50, 10)
  )
  br <- es_bond_returns(b, accrued = "accrued", coupon = "coupon", amount = "amount")
  r_a1 <- (101 + 1.1) / 101 - 1
  r_a2 <- (99 + 0 + 2) / 99.5 - 1
  r_b1 <- 102 / 100 - 1
  a <- br[br$issuer == "A", ]
  expect_equal(a$ret, (100 * r_a1 + 300 * r_a2) / 400)
  # A's benchmark leaves out A's own bonds: only B's bond is in its cell
  expect_equal(a$benchmark, r_b1)
  expect_equal(a$n_bonds, 2)
  bb <- br[br$issuer == "B", ]
  expect_equal(bb$benchmark, (100 * r_a1 + 300 * r_a2) / 400)
  expect_equal(bb$abnormal, bb$ret - bb$benchmark)
  # C is alone in its cell (no benchmark); d1 trades only on d0 + 2, so c1's last
  # return spans two dates of the calendar
  expect_false("C" %in% br$issuer)
  with_own <- es_bond_returns(b,
    accrued = "accrued", coupon = "coupon", amount = "amount",
    exclude_issuer = FALSE, max_gap = 2
  )
  cc <- with_own[with_own$issuer == "C", ]
  expect_equal(cc$ret, c(91 / 90 - 1, 92 / 91 - 1))
  expect_equal(cc$abnormal, c(0, 0))
  expect_error(es_bond_returns(rbind(b, b)), class = "eventstudyfin_error_duplicate")
})

test_that("bond abnormal returns run through the pipeline", {
  set.seed(2)
  days <- seq(as.Date("2023-01-02"), by = "day", length.out = 120)
  b <- expand.grid(bond = sprintf("b%d", 1:6), date = days, stringsAsFactors = FALSE)
  b$issuer <- sprintf("i%d", (as.integer(factor(b$bond)) + 1) %/% 2)
  b$rating <- "A"
  b$maturity <- 4
  b$price <- 100 + ave(rnorm(nrow(b), 0, 0.1), b$bond, FUN = cumsum)
  br <- es_bond_returns(b)
  ev <- data.frame(issuer = c("i1", "i2"), event_date = days[100])
  # the synthetic dates include weekends, which the calendar check flags
  d <- suppressWarnings(es_data(br, ev,
    firm = "issuer", estimation_window = c(-80, -11), event_window = c(-5, 5),
    min_estimation = 50, quiet = TRUE
  ), classes = "eventstudyfin_warning_calendar")
  f <- es_outcome(d, "abnormal", data = br, firm = "issuer", model = "zero")
  expect_equal(nrow(f$params), 2)
  row <- f$ar[f$ar$event_time == 0, ][1, ]
  expect_equal(row$ar, br$abnormal[br$issuer == row$firm & br$date == row$date])
})

test_that("implied announcement move from the volatility term structure (known answer)", {
  iv <- data.frame(
    firm = c("A", "B"), date = as.Date("2024-04-20"), iv1 = c(0.60, 0.30), tau1 = c(5, 5),
    iv2 = c(0.40, 0.40), tau2 = c(25, 25), straddle = c(4, 3), spot = c(100, 50)
  )
  m <- es_implied_move(iv, "iv1", "tau1", "iv2", "tau2", straddle = "straddle", spot = "spot")
  v1 <- 0.36 * 5 / 252
  v2 <- 0.16 * 25 / 252
  vd <- (v2 - v1) / 20
  expect_equal(m$event_var[1], v1 - 4 * vd)
  expect_equal(m$event_vol[1], sqrt(v1 - 4 * vd))
  expect_equal(m$diffusive_vol[1], sqrt(vd))
  expect_equal(m$ratio[1], m$event_vol[1] / m$diffusive_vol[1])
  # the near expiry is cheaper than the far one: no event premium
  expect_lt(m$event_var[2], 0)
  expect_true(is.na(m$event_vol[2]))
  expect_equal(m$straddle_move, c(0.04, 0.06))
  iv$tau2 <- 3
  expect_error(es_implied_move(iv, "iv1", "tau1", "iv2", "tau2"), "tau1 < tau2")
})
