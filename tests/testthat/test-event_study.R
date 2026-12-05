test_that("event_study equals the step-by-step pipeline", {
  es <- event_study(sim_returns, sim_events, market = "mkt",
                    window = list(c(0, 0), c(-1, 1)), quiet = TRUE)
  d <- es_data(sim_returns, sim_events, market = "mkt", quiet = TRUE)
  f <- es_fit(d)
  expect_equal(es$tests, es_test(f, window = list(c(0, 0), c(-1, 1))))
  expect_equal(es$car, es_car(f, c(0, 0)))
})
