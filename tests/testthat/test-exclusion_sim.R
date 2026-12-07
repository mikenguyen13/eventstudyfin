sim_args <- list(
  n_sims = 2, test = "t", estimation_window = c(-120, -11), event_window = c(-3, 3), seed = 1
)

test_that("es_exclusion_sim shows drop keeping only each firm's first event", {
  s <- do.call(es_exclusion_sim, c(sim_args, list(
    n_events = 24, abnormal = c(0.02, 0.005), events_per_firm = 3
  )))
  expect_s3_class(s, "es_exclusion_sim")
  expect_equal(s$summary$overlap, c("mask", "flag", "drop"))
  expect_equal(s$summary$n_events, c(24, 24, 8))
  expect_equal(s$summary$truth, rep(0.01, 3))
  expect_equal(s$summary$truth_kept, c(0.01, 0.01, 0.02))
  expect_equal(nrow(s$raw), 6)
  expect_s3_class(generics::tidy(s), "tbl_df")
  expect_output(print(s), "3 per firm")
})

test_that("es_exclusion_sim compares keeping and excluding confounded events", {
  s <- do.call(es_exclusion_sim, c(sim_args, list(
    n_events = 30, confounded = 0.4, confound_abnormal = 0
  )))
  expect_equal(s$summary$overlap, c("mask", "mask"))
  expect_equal(s$summary$confounded, c("keep", "exclude"))
  expect_lt(s$summary$n_events[2], 30)
  # confounded events have no effect, so excluding them overstates the average
  expect_equal(s$summary$truth_kept[2], 0.01)
  expect_lt(s$summary$truth[2], 0.01)
  expect_error(es_exclusion_sim(confounded = 1), class = "eventstudyfin_error_input")
  expect_error(es_exclusion_sim(abnormal = NA), class = "eventstudyfin_error_input")
})
