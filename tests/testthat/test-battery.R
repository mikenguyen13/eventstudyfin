rob_study <- function() {
  # long enough history to leave room for placebo pseudo-events
  sim <- es_simulate(n_events = 20, seed = 8, pre_days = 300, post_days = 60)
  event_study(sim$returns, sim$events,
    market = "mkt", rf = "rf",
    factors = c(smb = "smb", hml = "hml", rmw = "rmw", cma = "cma", umd = "umd"),
    estimation_window = c(-130, -11), event_window = c(-5, 10),
    min_estimation = 60, quiet = TRUE
  )
}

test_that("es_robustness runs every check and compares each with the baseline", {
  es <- rob_study()
  r <- es_robustness(es,
    lengths = c(60, 100), gaps = c(0, 10), n_boot = 199, n_sims = 5,
    seed = 1, quiet = TRUE
  )
  s <- r$summary
  expect_s3_class(r, "es_robustness")
  expect_equal(r$skipped, tibble::tibble(check = character(), reason = character()))
  expect_setequal(unique(s$check), c("baseline", setdiff(robustness_checks, c("diagnose", "mde"))))
  # the baseline is the study's first reported test
  base <- es_test(es$fit, test = es$tests$test[1], window = es$window)
  expect_equal(r$baseline$estimate, base$estimate)
  expect_equal(r$baseline$p_value, base$p_value)
  expect_equal(s$same_sign, sign(s$estimate) == sign(base$estimate))
  expect_equal(s$significant, s$same_sign & s$p_value < 0.05)
  # every model whose roles the data provide, on a common sample
  expect_setequal(
    s$spec[s$check == "models"],
    c("mean", "market_adjusted", "market", "scholes_williams", "capm", "ff3", "carhart", "ff5")
  )
  expect_equal(sum(s$check == "estimation"), 4)
  expect_equal(s$test[s$check == "bootstrap"], c("boot_t", "boot_wild_date"))
  expect_equal(
    s$p_value[s$check == "placebo"],
    r$results$placebo$actual$empirical_p
  )
  # bootstrap rows are not tests es_diagnose() rules on
  expect_true(all(is.na(s$recommended[s$check == "bootstrap"])))
  expect_equal(
    s$recommended[s$check == "tests"],
    s$test[s$check == "tests"] %in% r$results$diagnose$recommended
  )
  expect_equal(r$results$mde, es_mde(es$fit, window = es$window))
  expect_output(print(r), "Specifications with the baseline's sign")
  expect_equal(tidy(r)$p.value, s$p_value)
  expect_s3_class(autoplot(r), "ggplot")
})

test_that("es_robustness skips a failing check and keeps the rest", {
  es <- rob_study()
  r <- es_robustness(es$fit, checks = c("tests", "models", "placebo", "windows"), quiet = TRUE)
  expect_setequal(r$skipped$check, c("models", "placebo"))
  expect_match(r$skipped$reason, "needs the es_data")
  expect_setequal(unique(r$summary$check), c("baseline", "tests", "windows"))
  # BHARs have no MDE
  b <- es_robustness(es, checks = c("tests", "mde"), measure = "bhar", quiet = TRUE)
  expect_equal(b$skipped$check, "mde")
  expect_true(all(b$summary$test[b$summary$check == "tests"] %in% es_default_tests("bhar")))
})

test_that("es_robustness keeps same-date events together", {
  s <- es_simulate(n_events = 12, seed = 4, pre_days = 300, post_days = 60, clustered = TRUE)
  d <- es_data(s$returns, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  r <- es_robustness(d, checks = c("bootstrap", "placebo"), n_boot = 199, n_sims = 3, seed = 1, quiet = TRUE)
  # one date is one cluster: no wild bootstrap by date, and a clustered placebo
  expect_equal(r$summary$test[r$summary$check == "bootstrap"], "boot_t")
  expect_match(r$skipped$reason[r$skipped$check == "bootstrap"], "at least 5 event dates.*has 1")
  expect_equal(r$results$placebo$settings$cluster, "date")
})

test_that("es_robustness on one event counts only the tests it can evaluate", {
  s <- es_simulate(n_events = 1, seed = 5, pre_days = 400, post_days = 60)
  d <- es_data(s$returns, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  r <- es_robustness(d,
    checks = c("tests", "bootstrap", "placebo"), test = "patell",
    n_sims = 5, seed = 1, quiet = TRUE
  )
  expect_match(r$skipped$reason[r$skipped$check == "bootstrap"], "at least 3 events")
  pl <- r$results$placebo$actual
  expect_true(all(is.na(pl$empirical_p[is.na(pl$statistic)])))
  tl <- robustness_tally(r)
  s1 <- r$summary[r$summary$check == "tests", ]
  expect_equal(tl$specs[tl$check == "tests"], sum(!is.na(s1$p_value)))
  expect_lt(tl$specs[tl$check == "tests"], nrow(s1))
})

test_that("es_robustness takes es_data and checks its arguments", {
  d <- small_data(n = 20, seed = 8)
  r <- es_robustness(d, checks = "windows", model = "ff3", quiet = TRUE)
  expect_equal(r$baseline$spec, "ff3")
  expect_equal(r$study$fit$model$name, "ff3")
  expect_error(es_robustness(d, checks = "nope"), "Unknown check")
  expect_error(es_robustness(d, alpha = 2), "alpha")
  expect_error(es_robustness(1), "event_study, es_data or es_fit")
})

test_that("the report shows the battery when given an es_robustness", {
  skip_if_not_installed("knitr")
  r <- es_robustness(rob_study(), checks = c("tests", "models", "placebo"), n_sims = 3, quiet = TRUE)
  r$skipped <- tibble::tibble(check = "placebo", reason = "a reason")
  out <- capture.output(es_report_section(r, "robustness", format = "md", advice = FALSE))
  expect_true(any(grepl("Robustness battery", out)))
  expect_true(any(grepl("Skipped: placebo (a reason)", out, fixed = TRUE)))
  plain <- capture.output(es_report_section(r$study, "robustness", format = "md", advice = FALSE))
  expect_false(any(grepl("Robustness battery", plain)))
  expect_true(any(grepl("reruns the study", plain, fixed = TRUE)))
})
