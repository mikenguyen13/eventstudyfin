test_that("datasets are consistent", {
  expect_true(all(sim_events$firm %in% sim_returns$firm))
  expect_equal(nrow(sim_factors), length(unique(sim_returns$date)))
  d <- es_data(sim_event_time, event_time = "event_time", market = "mkt", quiet = TRUE)
  expect_equal(nrow(d$events), 40)
  expect_true(all(c("scenario", "rejection_rate") %in% names(bw_results)))
})
