test_that("conditions name the exported function the user called", {
  fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt", quiet = TRUE), quiet = TRUE)
  es <- event_study(sim_returns, sim_events, market = "mkt", quiet = TRUE)
  e <- tryCatch(es_fit(es$data, model = "ff3"), error = identity)
  expect_s3_class(e, "eventstudyfin_error_missing_role")
  expect_identical(as.character(conditionCall(e)[[1]]), "es_fit")
  e <- tryCatch(es_aar(fit, level = 2), error = identity)
  expect_identical(as.character(conditionCall(e)[[1]]), "es_aar")
})
