test_that("es_compare stacks es_test() for every model on the same events", {
  d <- small_data(n = 20)
  cmp <- es_compare(d, models = c("market", "mean"), test = c("t", "bmp"),
                    windows = list(c(-1, 1), c(0, 0)))
  expect_s3_class(cmp, "es_compare")
  r <- tidy(cmp)
  expect_equal(nrow(r), 2 * 2 * 2)
  ref <- es_test(es_fit(d, "mean"), test = c("t", "bmp"), window = list(c(-1, 1), c(0, 0)))
  got <- r[r$model == "mean", ]
  expect_equal(got$statistic, ref$statistic)
  expect_equal(got$estimate, ref$estimate)
  expect_equal(got$median, rep(c(median(es_car(es_fit(d, "mean"), c(-1, 1))$car),
                                 median(es_car(es_fit(d, "mean"), c(0, 0))$car)), each = 2))
  expect_output(print(cmp), "2 models x 2 tests x 2 windows")
  expect_s3_class(autoplot(cmp), "ggplot")
})

test_that("common_events restricts every model to the shared sample", {
  d <- small_data(n = 15)
  mm <- es_model_market()
  # a model that cannot be fitted for one firm
  picky <- es_model("picky", fit = function(data) {
    if (data$firm[1] == "F003") stop("no data")
    mm$fit(data)
  }, predict = mm$predict, requires = mm$requires, forecast_cov = mm$forecast_cov)
  cmp <- es_compare(d, models = list("market", picky), test = "t", windows = list(c(0, 0)))
  expect_equal(tidy(cmp)$n, c(14L, 14L))
  expect_equal(tidy(cmp)$statistic[1], tidy(cmp)$statistic[2])
  expect_equal(cmp$events$reason[cmp$events$firm == "F003"], "not fitted by every compared model")
  own <- es_compare(d, models = list("market", picky), test = "t", windows = list(c(0, 0)),
                    common_events = FALSE)
  expect_equal(tidy(own)$n, c(15L, 14L))
  # a named list of fits is accepted
  fl <- list(a = es_fit(d, "market", quiet = TRUE), b = es_fit(d, "mean", quiet = TRUE))
  expect_equal(unique(tidy(es_compare(fl, test = "t", windows = list(c(0, 0))))$model), c("a", "b"))
  expect_error(es_compare(list(es_fit(d))), "named list")
})

test_that("es_windows keeps the standard windows inside the event window", {
  expect_equal(names(es_windows(c(-5, 5))), c("(-1,1)", "(0,1)", "(0,0)", "(-5,5)"))
  expect_true(all(c("(-20,-2)", "(2,20)") %in% names(es_windows(c(-20, 20), set = "pre_post"))))
  expect_equal(names(es_windows(c(-5, 5), measure = "bhar")), c("(0,1)", "(0,0)"))
  expect_equal(es_windows(small_data()), es_windows(c(-5, 10)))
})

test_that("es_table formats a publication table (known answer)", {
  f <- es_fit(small_data(n = 20))
  tt <- es_test(f, test = c("t", "corrado"), window = list(c(-1, 1), c(0, 0)))
  tab <- es_table(tt)
  expect_s3_class(tab, "es_table")
  expect_named(tab, c("Window", "N", "CAAR (%)", "Median (%)", "% positive", "t", "Corrado z"))
  expect_equal(tab$`CAAR (%)`[1], sprintf("%.3f", 100 * tt$estimate[1]))
  expect_equal(tab$t[2], paste0(sprintf("%.2f", tt$statistic[3]), tt$stars[3]))
  expect_equal(tab$`% positive`[1],
               sprintf("%.1f", 100 * mean(es_car(f, c(-1, 1))$car > 0)))
  p <- es_table(tt, stat = "p_value", test = "t")
  expect_equal(p$t, format_p(tt$p_value[tt$test == "t"]))
  expect_match(es_table(tt, stat = "both")$t[1], "\\(")
  expect_output(print(tab), "Stars:")
  expect_error(es_table(tt, test = "bmp"), "not in `x`")
  expect_error(es_table(mtcars), "es_compare")
  expect_match(paste(es_table(tt, format = "latex"), collapse = "\n"), "toprule")
  expect_match(paste(es_table(tt, format = "markdown"), collapse = "\n"), "\\|Window")
  expect_match(paste(es_table(tt, format = "html"), collapse = "\n"), "<table")
  skip_if_not_installed("gt")
  expect_s3_class(es_table(tt, format = "gt", caption = "A"), "gt_tbl")
})

test_that("format_p and test headers", {
  expect_equal(format_p(c(0.0004, 0.0123, NA)), c("<0.001", "0.012", "NA"))
  expect_equal(test_header("bmp", "t"), "BMP t")
  expect_equal(test_header("mine", "normal"), "mine z")
})
