test_that("print, summary, tidy and glance methods", {
  es <- event_study(sim_returns, sim_events, market = "mkt", quiet = TRUE)
  expect_s3_class(es, "event_study")
  expect_output(print(es), "event_study")
  expect_output(print(es$data), "es_data")
  expect_output(print(es$fit), "es_fit")
  expect_output(print(summary(es)), "Tests")
  expect_output(print(summary(es$fit)), "Average abnormal returns")
  expect_output(summary(es$data), "es_data")
  expect_identical(tidy(es)$p.value, es$tests$p_value)
  expect_identical(tidy(es)$term, paste(es$tests$test, es$tests$window))
  g <- glance(es)
  expect_equal(nrow(g), 1)
  expect_equal(g$n_events, 40L)
  for (w in c("aar", "car", "ar", "params", "events")) {
    expect_s3_class(tidy(es$fit, what = w), "tbl_df")
  }
  expect_equal(nrow(glance(es$fit)), 1)
  expect_output(print(es_model_ff3()), "Fama-French")
  expect_output(print(es_test_bmp()), "Boehmer")
  expect_s3_class(es_list_models(), "tbl_df")
  expect_s3_class(es_list_tests(), "tbl_df")
})

test_that("autoplot and plot methods return ggplots", {
  es <- event_study(sim_returns, sim_events, market = "mkt", quiet = TRUE)
  for (ty in c("caar", "aar", "car_dist")) {
    p <- autoplot(es, type = ty)
    expect_s3_class(p, "ggplot")
    expect_silent(ggplot2::ggplot_build(p))
  }
  expect_s3_class(autoplot(es$fit, window = c(-3, 3)), "ggplot")
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_invisible(plot(es))
  expect_invisible(plot(es$fit, type = "aar"))
})

test_that("event_study equals the step-by-step pipeline", {
  es <- event_study(sim_returns, sim_events, market = "mkt",
                    window = list(c(0, 0), c(-1, 1)), quiet = TRUE)
  d <- es_data(sim_returns, sim_events, market = "mkt", quiet = TRUE)
  f <- es_fit(d)
  expect_equal(es$tests, es_test(f, window = list(c(0, 0), c(-1, 1))))
  expect_equal(es$car, es_car(f, c(0, 0)))
})

test_that("datasets are consistent", {
  expect_true(all(sim_events$firm %in% sim_returns$firm))
  expect_equal(nrow(sim_factors), length(unique(sim_returns$date)))
  d <- es_data(sim_event_time, event_time = "event_time", market = "mkt", quiet = TRUE)
  expect_equal(nrow(d$events), 40)
  expect_true(all(c("scenario", "rejection_rate") %in% names(bw_results)))
})
