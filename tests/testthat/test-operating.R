op_data <- function() {
  acc <- data.frame(
    firm = rep(c("E", "C1", "C2", "C3", "C4"), each = 4),
    year = rep(2018:2021, 5),
    sic2 = rep(c(10, 10, 10, 20, 20), each = 4),
    sic1 = rep(1, 20),
    roa = c(
      0.10, 0.10, 0.06, 0.05, # event firm, event in 2020
      0.08, 0.105, 0.10, 0.09, # same industry, within 10% in 2019
      0.09, 0.095, 0.08, 0.10, # same industry, within 10% in 2019
      0.07, 0.098, 0.11, 0.12, # other industry, within 10%
      0.12, 0.20, 0.20, 0.20
    )
  )
  list(acc = acc, ev = data.frame(firm = "E", year = 2020))
}

test_that("Barber-Lyon matching, abnormal levels and changes (known answers)", {
  o <- op_data()
  op <- es_operating(o$acc, o$ev, "roa",
    period = "year", event_period = "year",
    industry = c("sic2", "sic1"), window = c(-1, 1)
  )
  e <- op$events
  expect_equal(e$match[1], "industry1")
  expect_equal(e$n_controls, c(2, 2, 2))
  ctrl <- list(c(0.105, 0.095), c(0.10, 0.08), c(0.09, 0.10))
  expect_equal(e$control, vapply(ctrl, median, 1))
  expect_equal(e$abnormal, c(0.10, 0.06, 0.05) - e$control)
  expect_equal(
    e$abnormal_change,
    (c(0.10, 0.06, 0.05) - 0.10) - c(0, median(c(-0.005, -0.015)), median(c(-0.015, 0.005)))
  )
  s <- op$summary
  expect_equal(nrow(s), 6)
  expect_equal(s$median[s$measure == "abnormal" & s$rel_period == 0], e$abnormal[2])
})

test_that("matching falls back to coarser industry, all firms, then the closest firm", {
  o <- op_data()
  acc <- o$acc
  acc$sic2[acc$firm %in% c("C1", "C2")] <- 30
  op <- es_operating(acc, o$ev, "roa",
    period = "year", event_period = "year",
    industry = c("sic2", "sic1"), window = c(0, 0)
  )
  expect_equal(op$events$match, "industry2")
  expect_equal(op$events$n_controls, 3)
  op <- es_operating(acc, o$ev, "roa", period = "year", event_period = "year", window = c(0, 0))
  expect_equal(op$events$match, "performance")
  op <- es_operating(acc, o$ev, "roa",
    period = "year", event_period = "year", window = c(0, 0),
    tolerance = 0.01
  )
  expect_equal(op$events$match, "closest")
  expect_equal(op$events$control, 0.11)
})

test_that("event firms are not controls, and inputs are checked", {
  o <- op_data()
  ev <- data.frame(firm = c("E", "C1"), year = c(2020, 2020))
  op <- es_operating(o$acc, ev, "roa",
    period = "year", event_period = "year", industry = "sic2",
    window = c(0, 0)
  )
  expect_equal(op$events$n_controls[op$events$firm == "E"], 1)
  expect_s3_class(autoplot(op), "ggplot")
  expect_equal(tidy(op)$rel_period, c(0, 0))
  expect_error(es_operating(o$acc, rbind(o$ev, o$ev), "roa", period = "year", event_period = "year"),
    class = "eventstudyfin_error_duplicate"
  )
  bad <- o$ev
  bad$year <- 2030
  expect_error(es_operating(o$acc, bad, "roa", period = "year", event_period = "year"),
    class = "eventstudyfin_error_no_events"
  )
})

test_that("print shows the abnormal path and how events were matched", {
  o <- op_data()
  op <- es_operating(o$acc, o$ev, "roa",
    period = "year", event_period = "year",
    industry = c("sic2", "sic1"), window = c(-1, 1)
  )
  out <- capture.output(print(op))
  expect_match(out[1], "<es_operating> roa, 1 event (0 without", fixed = TRUE)
  expect_length(grep("n=1", out, fixed = TRUE), 3)
  expect_match(out[length(out)], "Matches: industry1 1", fixed = TRUE)
})
