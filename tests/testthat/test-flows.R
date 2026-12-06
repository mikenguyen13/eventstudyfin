test_that("buy-sell imbalances and fund flows (known answers)", {
  d <- data.frame(firm = c("A", "A", "B"), date = as.Date("2024-01-01") + c(1, 0, 0),
                  buy = c(50, 100, 0), sell = c(50, 20, 0), shares = c(1e4, 1e4, 0))
  f <- es_flows(d, buy = "buy", sell = "sell", scale = "shares")
  expect_equal(f$firm, c("A", "A", "B"))
  expect_equal(f$net, c(80, 0, 0))
  expect_equal(f$imbalance, c(80 / 120, 0, NA))
  expect_equal(f$net_scaled, c(0.008, 0, NA))

  fd <- data.frame(firm = rep(c("F1", "F2"), each = 3), date = rep(as.Date("2024-01-31") + c(0, 29, 60), 2),
                   tna = c(100, 112, 110, 50, 50, 40), ret = c(NA, 0.02, -0.03, NA, 0, 0))
  g <- es_flows(fd, tna = "tna", ret = "ret")
  expect_equal(g$dollar_flow, c(NA, 112 - 102, 110 - 112 * 0.97, NA, 0, -10))
  expect_equal(g$flow, g$dollar_flow / c(NA, 100, 112, NA, 50, 50))

  expect_error(es_flows(d), "Supply `buy` and `sell`")
  expect_error(es_flows(d, buy = "buy"), "go together")
  expect_error(es_flows(rbind(d, d), buy = "buy", sell = "sell"), class = "eventstudyfin_error_duplicate")
})

test_that("es_consensus: active forecasts, expiry, revisions and targets (known answers)", {
  fc <- data.frame(firm = "A", analyst = c("x", "y", "x", "z"),
                   date = as.Date(c("2024-01-02", "2024-01-05", "2024-01-10", "2024-01-10")),
                   value = c(1.00, 1.20, 1.10, 0.90))
  cs <- es_consensus(fc, dates = as.Date("2024-01-01") + 0:30, horizon = 10)
  at <- function(d) cs[cs$date == as.Date(d), ]
  expect_equal(cs$date[1], as.Date("2024-01-02"))
  expect_equal(at("2024-01-05")$mean, 1.1)
  # x's revision replaces its first forecast; y, x, z active
  expect_equal(at("2024-01-10")$n_analysts, 3)
  expect_equal(at("2024-01-10")$mean, mean(c(1.2, 1.1, 0.9)))
  expect_equal(at("2024-01-10")$sd, sd(c(1.2, 1.1, 0.9)))
  expect_equal(c(at("2024-01-10")$n_up, at("2024-01-10")$n_down), c(1, 0))
  # y's forecast of 5 January expires after 10 days
  expect_equal(at("2024-01-14")$n_analysts, 3)
  expect_equal(at("2024-01-15")$n_analysts, 2)
  expect_equal(at("2024-01-15")$revision, mean(c(1.1, 0.9)) - mean(c(1.2, 1.1, 0.9)))
  expect_equal(max(cs$date), as.Date("2024-01-20"))
  expect_equal(at("2024-01-20")$n_analysts, 0)

  # a weekend forecast counts on the next reporting date; separate targets
  fc$fy <- c(2024, 2024, 2024, 2025)
  wk <- es_consensus(fc, dates = as.Date("2024-01-01") + c(0:3, 8:12), target = "fy")
  expect_equal(sort(unique(wk$target)), c("2024", "2025"))
  a <- wk[wk$target == "2024", ]
  expect_equal(a$n_analysts[a$date == as.Date("2024-01-09")], 2)
  expect_equal(sum(a$n_up), 1)
})
