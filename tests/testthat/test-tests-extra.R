fit <- es_fit(small_data(n = 30, seed = 3), quiet = TRUE)
w <- c(-1, 1)
one <- function(test, ...) es_test(fit, test = test, window = w, ...)

test_that("Wilcoxon signed-rank matches wilcox.test", {
  car <- es_car(fit, w)$car
  r <- one("wilcoxon")
  ref <- stats::wilcox.test(car, exact = FALSE, correct = FALSE)
  expect_equal(r$p_value, ref$p.value)
  expect_equal(r$estimate, stats::median(car))
  expect_error(es_test(fit, test = "wilcoxon", measure = "bhar", window = c(0, 5)), NA)
})

test_that("adjusted Patell scales Patell by the correlation factor", {
  p <- one("patell")$statistic
  r <- residual_correlation(fit)
  expect_equal(one("adj_patell")$statistic, p / sqrt(1 + (nrow(fit$params) - 1) * r))
})

test_that("Corrado-Zivney sign test (hand computation)", {
  ar <- fit$ar[!is.na(fit$ar$ar), ]
  ar$G <- stats::ave(ar$ar, ar$event_id, FUN = function(a) sign(rank(a) / (length(a) + 1) - 0.5))
  Gbar <- tapply(ar$G, ar$event_time, mean)
  Nt <- tapply(ar$G, ar$event_time, length)
  S <- sqrt(mean(Nt / nrow(fit$params) * Gbar^2))
  inw <- as.integer(names(Gbar)) %in% (-1:1)
  expect_equal(one("cz_sign")$statistic, sum(Gbar[inw]) / (sqrt(3) * S))
})

test_that("Hall (1992) skewness-corrected statistic (hand computation)", {
  x <- es_car(fit, w)$car
  n <- length(x)
  S <- mean(x) / sd(x)
  g <- n / ((n - 1) * (n - 2)) * sum((x - mean(x))^3) / sd(x)^3
  expect_equal(one("hall")$statistic, sqrt(n) * (S + g * S^2 / 3 + g^2 * S^3 / 27 + g / (6 * n)))
})

test_that("permutation test is reproducible and agrees with the t test", {
  a <- one("permutation")
  expect_identical(a$statistic, one("permutation")$statistic)
  expect_equal(a$p_value, one("t")$p_value, tolerance = 0.03)
  set.seed(5)
  before <- .Random.seed
  es_test(fit, test = es_test_permutation(B = 199, seed = 9), window = w)
  expect_identical(.Random.seed, before)
  g <- es_test(fit, test = "permutation", window = w, alternative = "greater")$p_value
  l <- es_test(fit, test = "permutation", window = w, alternative = "less")$p_value
  expect_equal(g + l, 1, tolerance = 0.01)
})

test_that("p_adjust adjusts each test across its windows", {
  ws <- list(c(0, 0), c(-1, 1), c(-5, 5))
  r <- es_test(fit, test = c("t", "bmp"), window = ws, p_adjust = "holm")
  for (tt in c("t", "bmp")) {
    s <- r[r$test == tt, ]
    expect_equal(s$p_adjusted, stats::p.adjust(s$p_value, "holm"))
  }
  expect_false("p_adjusted" %in% names(es_test(fit, test = "t", window = ws)))
  expect_error(es_test(fit, p_adjust = "nope"), class = "eventstudyfin_error")
})

test_that("uniform bands contain the pointwise bands and are reproducible", {
  p <- es_aar(fit)
  u <- es_aar(fit, band = "uniform", seed = 1)
  expect_identical(u, es_aar(fit, band = "uniform", seed = 1))
  expect_true(all(u$caar_high - u$caar_low >= p$caar_high - p$caar_low - 1e-12))
  expect_true(all(u$conf_high - u$conf_low >= p$conf_high - p$conf_low - 1e-12, na.rm = TRUE))
  # sup-t lies between pointwise and Bonferroni critical values
  k <- (u$caar_high - u$caar) / u$caar_se
  bonf <- stats::qnorm(1 - 0.025 / nrow(u))
  expect_lt(k[1], bonf + 0.5)
  expect_s3_class(autoplot(fit, band = "uniform", seed = 1), "ggplot")
})

test_that("uniform bands have close to nominal joint coverage", {
  skip_on_cran()
  hits <- vapply(1:40, function(s) {
    f <- es_fit(small_data(n = 40, seed = 100 + s), quiet = TRUE)
    u <- es_aar(f, band = "uniform", n_boot = 299, seed = s)
    all(u$caar_low <= 0 & u$caar_high >= 0)
  }, TRUE)
  expect_gt(mean(hits), 0.8)
})

test_that("new tests are registered", {
  expect_true(all(c("adj_patell", "cz_sign", "wilcoxon", "hall", "permutation") %in%
                    es_list_tests()$name))
})
