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

test_that("per-event and data plots build", {
  d <- small_data()
  fit <- es_fit(d, quiet = TRUE)
  ids <- fit$params$event_id[1:3]
  for (type in c("ar", "car", "residuals", "qq", "acf")) {
    p <- ggplot2::autoplot(fit, type = type, events = ids)
    expect_s3_class(p, "ggplot")
    expect_silent(ggplot2::ggplot_build(p))
  }
  b <- ggplot2::ggplot_build(ggplot2::autoplot(fit, type = "car", events = ids[1]))$plot$data
  car <- es_car(fit, window = fit$spec$event_window)
  expect_equal(unname(tail(b$high - b$ar, 1)) / qt(0.975, fit$params$df[1]), car$sd_car[1], tolerance = 1e-10)
  expect_error(ggplot2::autoplot(fit, type = "ar", events = "nope"), "Unknown event id")
  expect_s3_class(ggplot2::autoplot(d), "ggplot")
  expect_s3_class(ggplot2::autoplot(d, type = "returns"), "ggplot")
})
