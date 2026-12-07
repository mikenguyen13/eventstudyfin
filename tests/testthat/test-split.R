test_that("es_split runs tests by group and tests differences", {
  cs_fit <- function() es_fit(small_data(n = 30, seed = 3))
  f <- cs_fit()
  sp <- es_split(f, by = "size", groups = 2, test = "t", window = c(-1, 1))
  car <- es_car(f, c(-1, 1))
  med <- median(car$size)
  hi <- car$car[car$size > med]
  lo <- car$car[car$size <= med]
  expect_equal(sp$results$estimate, c(mean(lo), mean(hi)))
  expect_equal(sp$difference$difference, mean(hi) - mean(lo))
  expect_equal(sp$difference$t_p_value, t.test(hi, lo)$p.value)
  expect_equal(sp$difference$w_p_value, wilcox.test(hi, lo, exact = FALSE)$p.value)
  expect_output(print(sp), "Difference tests")
  tab <- es_table(sp)
  expect_equal(names(tab)[1], "Group")
  # a logical split (positive vs negative news)
  f$events$good <- f$events$true_beta > 1
  sg <- es_split(f, by = "good", test = "t")
  expect_equal(sort(unique(sg$results$group)), c("FALSE", "TRUE"))
  expect_error(es_split(f, by = "good", compare = c("x", "y")), "two groups")
})

test_that("es_split adds Welch's one-way ANOVA", {
  fit <- es_fit(small_data(n = 30), quiet = TRUE)
  sp <- es_split(fit, by = "size", groups = 3, test = "t", window = c(-1, 1))
  car <- es_car(fit, window = c(-1, 1))
  g <- sp$groups$group[match(car$event_id, sp$groups$event_id)]
  expect_equal(sp$difference$anova_p_value, oneway.test(car$car ~ g)$p.value, tolerance = 1e-10)
})

test_that("es_split warns when tied quantiles merge groups", {
  f <- es_fit(small_data(n = 20, seed = 3), quiet = TRUE)
  f$events$tied <- rep(c(0, 0, 0, 1), length.out = nrow(f$events))
  expect_warning(sp <- es_split(f, by = "tied", groups = 4, test = "t"), class = "eventstudyfin_warning_groups")
  expect_equal(sort(unique(sp$results$group)), c("Q1", "Q2"))
})

test_that("es_split gives NA for difference tests a one-event group cannot support", {
  f <- es_fit(small_data(n = 30, seed = 3), quiet = TRUE)
  f$events$grp <- c("a", rep("b", nrow(f$events) - 1))
  sp <- suppressWarnings(es_split(f, by = "grp", test = "t", window = c(-1, 1)))
  expect_true(is.na(sp$difference$t_p_value))
  expect_true(is.na(sp$difference$anova_p_value))
  expect_false(is.na(sp$difference$w_p_value))
})
