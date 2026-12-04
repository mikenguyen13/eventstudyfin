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

test_that("autoplot draws CAAR paths by group", {
  sp <- es_split(es_fit(small_data(n = 20)), by = "size", groups = 2, test = "t")
  expect_length(sp$fits, 2)
  expect_s3_class(autoplot(sp), "ggplot")
})
