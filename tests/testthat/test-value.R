value_fit <- function(...) {
  f <- es_fit(small_data(n = 20, seed = 8, ...))
  f$events$mcap <- seq(1e8, by = 5e7, length.out = nrow(f$events))
  f
}

test_that("es_value: value is BHAR x market value, with hand-computed aggregates", {
  f <- value_fit()
  v <- es_value(f, window = c(0, 1), mcap = "mcap", n_boot = 199, seed = 1)
  bh <- es_bhar(f, c(0, 1))
  mc <- f$events$mcap[match(bh$event_id, f$events$event_id)]
  expect_equal(v$events$value, bh$bhar * mc)
  expect_equal(v$events$mcap, mc)
  s <- v$summary[v$summary$group == "All", ]
  val <- bh$bhar * mc
  expect_equal(s$total, sum(val))
  expect_equal(s$mean, mean(val))
  expect_equal(s$median, median(val))
  expect_equal(s$mean_se, sd(val) / sqrt(length(val)))
  expect_equal(s$total_se, length(val) * sd(val) / sqrt(length(val)))
  expect_equal(s$ew_return, mean(bh$bhar))
  expect_equal(s$vw_return, sum(val) / sum(mc))
  expect_equal(s$top5_share, sum(head(sort(abs(val), decreasing = TRUE), 5)) / sum(abs(val)))
  h <- qt(0.975, length(val) - 1) * sd(val) / sqrt(length(val))
  expect_equal(c(s$mean_low, s$mean_high), mean(val) + c(-h, h))
  expect_equal(c(s$total_low, s$total_high), sum(val) + length(val) * c(-h, h))
  # the interval and tidy()'s p-value use the same t distribution
  td <- tidy(v)[tidy(v)$term == "total", ]
  expect_equal(td$p_value < 0.05, s$total_low > 0 || s$total_high < 0)
  p <- es_value(f, window = c(0, 1), mcap = "mcap", ci = "percentile", n_boot = 199, seed = 1)
  sp <- p$summary[p$summary$group == "All", ]
  expect_true(sp$total_low < sp$total && sp$total < sp$total_high)
  expect_false(isTRUE(all.equal(sp$total_low, s$total_low)))
  expect_output(print(v), "t intervals")
  expect_output(print(p), "percentile bootstrap")
  expect_error(es_value(f, mcap = "mcap", ci = "bca"), class = "eventstudyfin_error")
})

test_that("es_value: CAR measure, and log CARs are converted to simple", {
  f <- value_fit()
  v <- es_value(f, window = c(-1, 1), mcap = "mcap", measure = "car", n_boot = 199, seed = 1)
  car <- es_car(f, c(-1, 1))
  expect_equal(v$events$abnormal_return, car$car)
  fl <- value_fit(return_type = "log")
  vl <- es_value(fl, window = c(-1, 1), mcap = "mcap", measure = "car", n_boot = 199, seed = 1)
  expect_equal(vl$events$abnormal_return, expm1(es_car(fl, c(-1, 1))$car))
})

test_that("es_value: market value from a panel is taken on mcap_day, or the last day before", {
  f <- value_fit()
  ar <- f$ar
  panel <- data.frame(firm = ar$firm, date = ar$date, mcap = as.numeric(ar$date))
  panel <- panel[!duplicated(panel[c("firm", "date")]), ]
  v <- es_value(f, window = c(0, 1), mcap = panel, n_boot = 199, seed = 1)
  day <- ar[ar$event_time == -1, ]
  want <- as.numeric(day$date[match(v$events$event_id, day$event_id)])
  expect_equal(v$events$mcap_local, want)
  expect_equal(as.numeric(v$events$value_date), want)
  # with a gap in the panel, the latest earlier value is used
  panel2 <- panel[!(paste(panel$firm, panel$date) %in% paste(day$firm, day$date)), ]
  v2 <- es_value(f, window = c(0, 1), mcap = panel2, n_boot = 199, seed = 1)
  expect_true(all(v2$events$mcap_local < want))
  # mcap_day moves the measurement date
  v3 <- es_value(f, window = c(0, 1), mcap = panel, mcap_day = -5, n_boot = 199, seed = 1)
  d5 <- ar[ar$event_time == -5, ]
  expect_equal(v3$events$mcap_local, as.numeric(d5$date[match(v3$events$event_id, d5$event_id)]))
})

test_that("es_value: currency conversion at the rate on or before the value date", {
  f <- value_fit()
  dates <- es_value(f, window = c(0, 1), mcap = "mcap", n_boot = 199, seed = 1)$events$value_date
  cut <- sort(dates)[10]
  fx <- data.frame(date = c(min(dates) - 30, cut), rate = c(20000, 25000))
  v <- es_value(f, window = c(0, 1), mcap = "mcap", currency = "VND", to = "USD", fx = fx,
                n_boot = 199, seed = 1)
  rate <- ifelse(v$events$value_date >= cut, 25000, 20000)
  expect_equal(v$events$fx_rate, 1 / rate)
  expect_equal(v$events$mcap, v$events$mcap_local / rate)
  expect_identical(v$settings$unit, "USD")
  # the same rates quoted the other way round give the same values
  fx2 <- transform(fx, rate = 1 / rate)
  v2 <- es_value(f, window = c(0, 1), mcap = "mcap", currency = "VND", to = "USD", fx = fx2,
                 fx_quote = "target_per_local", n_boot = 199, seed = 1)
  expect_equal(v2$events$value, v$events$value)
  # a single number, and no conversion when the currency is already `to`
  v3 <- es_value(f, window = c(0, 1), mcap = "mcap", currency = "VND", to = "USD", fx = 25000,
                 n_boot = 199, seed = 1)
  expect_equal(v3$events$fx_rate, rep(1 / 25000, nrow(v3$events)))
  v4 <- es_value(f, window = c(0, 1), mcap = "mcap", currency = "USD", to = "USD",
                 n_boot = 199, seed = 1)
  expect_equal(v4$events$fx_rate, rep(1, nrow(v4$events)))
})

test_that("es_value: mixed currencies from an event column", {
  f <- value_fit()
  f$events$ccy <- rep(c("VND", "EUR", "USD"), length.out = nrow(f$events))
  fx <- data.frame(date = as.Date("2000-01-01"), currency = c("VND", "EUR"),
                   rate = c(25000, 0.9))
  v <- es_value(f, window = c(0, 1), mcap = "mcap", currency = "ccy", to = "USD", fx = fx,
                n_boot = 199, seed = 1)
  want <- c(VND = 1 / 25000, EUR = 1 / 0.9, USD = 1)[v$events$currency]
  expect_equal(v$events$fx_rate, unname(want))
  expect_error(es_value(f, window = c(0, 1), mcap = "mcap", currency = "ccy", n_boot = 199),
               class = "eventstudyfin_error")
  expect_error(es_value(f, window = c(0, 1), mcap = "mcap", currency = "ccy", to = "USD",
                        fx = 25000, n_boot = 199), class = "eventstudyfin_error")
})

test_that("es_value: constant prices with a deflator", {
  f <- value_fit()
  cpi <- data.frame(date = as.Date(c("2000-01-01", "2030-01-01")), index = c(100, 125))
  v <- es_value(f, window = c(0, 1), mcap = "mcap", deflator = cpi, n_boot = 199, seed = 1)
  expect_equal(v$events$price_factor, rep(1.25, nrow(v$events)))
  expect_equal(v$settings$base_date, as.Date("2030-01-01"))
  v2 <- es_value(f, window = c(0, 1), mcap = "mcap", deflator = cpi, base_date = "2000-06-01",
                 n_boot = 199, seed = 1)
  expect_equal(v2$events$price_factor, rep(1, nrow(v2$events)))
  late <- data.frame(date = as.Date("2030-01-01"), index = 100)
  expect_error(es_value(f, window = c(0, 1), mcap = "mcap", deflator = late, n_boot = 199),
               class = "eventstudyfin_error")
})

test_that("es_value: groups, missing values, tidy shape and reproducibility", {
  f <- value_fit()
  f$events$big <- f$events$mcap > median(f$events$mcap)
  f$events$mcap[1] <- NA
  expect_message(v <- es_value(f, window = c(0, 1), mcap = "mcap", by = "big", n_boot = 199,
                               seed = 1), "left out")
  expect_equal(v$summary$group, c("All", "FALSE", "TRUE"))
  expect_equal(v$summary$n[1], nrow(f$params) - 1)
  td <- tidy(v)
  expect_named(td, c("group", "term", "estimate", "std_error", "statistic", "p_value",
                     "conf_low", "conf_high", "n", "n_clusters", "unit"))
  expect_equal(nrow(td), 6)
  expect_equal(td$estimate[td$group == "All" & td$term == "total"], v$summary$total[1])
  expect_identical(glance(v), v$summary)
  set.seed(5)
  before <- runif(1)
  set.seed(5)
  b1 <- es_value(f, window = c(0, 1), mcap = "mcap", by = "big", ci = "percentile",
                 n_boot = 199, seed = 1, quiet = TRUE)
  expect_equal(runif(1), before)
  b2 <- es_value(f, window = c(0, 1), mcap = "mcap", by = "big", ci = "percentile",
                 n_boot = 199, seed = 1, quiet = TRUE)
  expect_equal(b2$summary, b1$summary)
  expect_output(print(v), "x market value on day -1")
  expect_s3_class(autoplot(v), "ggplot")
})

test_that("es_value: date clustering and input errors", {
  s <- small_sim(n = 24, seed = 2)
  s$events$event_date <- s$events$event_date[rep(1:6, 4)]
  f <- es_fit(es_data(s$returns, s$events, market = "mkt", estimation_window = c(-130, -11),
                      event_window = c(-5, 10), min_estimation = 60, quiet = TRUE))
  f$events$mcap <- 1e9
  v <- es_value(f, window = c(0, 0), mcap = "mcap", cluster = "date", n_boot = 199, seed = 1)
  expect_equal(v$summary$n_clusters, 6)
  expect_error(es_value(f, mcap = "nope"), class = "eventstudyfin_error")
  expect_error(es_value(f, mcap = "mcap", fx = 2), class = "eventstudyfin_error")
  expect_error(es_value(f, mcap = "mcap", currency = "VND", to = "USD"),
               class = "eventstudyfin_error")
})
