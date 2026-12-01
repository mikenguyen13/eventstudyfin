test_that("es_attrition counts drops by reason", {
  s <- small_sim(n = 10)
  r <- s$returns
  r$ret[r$firm == "F002"] <- 0
  ev <- rbind(s$events, transform(s$events[1, ], firm = "ZZZ"))
  d <- es_data(r, ev, market = "mkt", estimation_window = c(-130, -11), event_window = c(-5, 10),
               min_estimation = 60, max_zero_returns = 0.5, quiet = TRUE)
  a <- es_attrition(d)
  expect_equal(a$step, c("Events in input", "Dropped: firm not found in returns",
                         "Dropped: thin trading", "Final sample"))
  expect_equal(a$n_remaining, c(11L, 10L, 9L, 9L))
  expect_equal(es_attrition(es_fit(d))$n_remaining[4], 9L)
  expect_error(es_attrition(1), "es_data")
})

test_that("autoplot draws CAAR paths by group", {
  sp <- es_split(es_fit(small_data(n = 20)), by = "size", groups = 2, test = "t")
  expect_length(sp$fits, 2)
  expect_s3_class(autoplot(sp), "ggplot")
})

test_that("es_attrition works with no drops", {
  a <- es_attrition(small_data())
  expect_equal(a$step, c("Events in input", "Final sample"))
  expect_equal(a$n_remaining, c(12L, 12L))
})
