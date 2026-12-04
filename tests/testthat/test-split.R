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
