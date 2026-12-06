study <- function(n = 12, seed = 1, ...) {
  sim <- small_sim(n = n, seed = seed)
  event_study(sim$returns, sim$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE, ...
  )
}

# Test names in the "es_test(fit, test = c(...))" hint of a recommendation.
suggested <- function(rec) {
  m <- regmatches(rec, regexpr("test = c\\([^)]*\\)", rec))
  if (!length(m)) {
    return(character())
  }
  eval(parse(text = sub("^test = ", "", m)))
}

test_that("es_advise fires rules on flagged checks, with the numbers behind them", {
  es <- study()
  adv <- es_advise(es)
  dg <- attr(adv, "diagnose")
  expect_s3_class(adv, c("es_advice", "tbl_df"))
  expect_s3_class(dg, "es_diagnose")
  expect_equal(names(adv), c(
    "id", "category", "severity", "check", "size", "finding",
    "recommendation", "reference"
  ))
  expect_equal(adv$id, c("few_events", "few_event_dates", "check_size"))
  few <- adv[adv$id == "few_events", ]
  expect_equal(few$check, "sample_size")
  # 12 events make the reported Patell, Corrado and generalized sign tests approximate
  expect_equal(few$severity, "warning")
  expect_match(few$finding, "Only 12 events")
  expect_match(few$finding, "Reported tests affected: patell, corrado, gen_sign.", fixed = TRUE)
  expect_match(few$reference, "Romano (1990)", fixed = TRUE)
  # event dates: the clustered test is not among the reported tests
  expect_equal(adv$severity[adv$id == "few_event_dates"], "info")
  expect_true(all(dg$checks$flagged[match(adv$check[!is.na(adv$check)], dg$checks$check)]))
})

test_that("advice only names tests that survive every flagged problem", {
  sim <- es_simulate(
    n_events = 30, clustered = TRUE, cross_correlation = 0.4, seed = 2,
    pre_days = 140, post_days = 25
  )
  d <- es_data(sim$returns, sim$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  f <- es_fit(d, model = "mean")
  adv <- es_advise(f)
  dg <- attr(adv, "diagnose")
  expect_true("cross_correlation" %in% adv$id)
  cc <- adv[adv$id == "cross_correlation", ]
  # the default battery includes t, patell and bmp, which assume independent events
  expect_equal(cc$severity, "error")
  expect_equal(cc$size, dg$checks$size[dg$checks$check == "correlation"])
  expect_match(cc$finding, sprintf("inflated %.2f times", dg$checks$value[dg$checks$check == "correlation"]),
    fixed = TRUE
  )
  for (r in adv$recommendation) expect_true(all(suggested(r) %in% dg$recommended))
  expect_true("constant_mean" %in% adv$id)
  sev <- match(adv$severity, c("error", "warning", "info"))
  expect_false(is.unsorted(sev))
})

test_that("an event_study's reported tests set the severity", {
  es <- study(test = c("t", "permutation"))
  adv <- es_advise(es)
  # neither reported test needs a normal reference with few events
  expect_equal(adv$severity[adv$id == "few_events"], "info")
  expect_false(grepl("Reported tests affected", adv$finding[adv$id == "few_events"]))
})

test_that("model and sample rules read the fit", {
  sim <- small_sim(n = 8, seed = 3)
  set.seed(3)
  sim$returns$ret <- stats::rnorm(nrow(sim$returns), 0, 0.02)
  zero <- sample(nrow(sim$returns), round(0.2 * nrow(sim$returns)))
  sim$returns$ret[zero] <- 0
  d <- es_data(sim$returns, sim$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  f <- es_fit(d)
  adv <- es_advise(f)
  expect_true(all(c("thin_trading", "low_r_squared") %in% adv$id))
  expect_equal(adv$severity[adv$id == "thin_trading"], "warning")
  expect_match(adv$recommendation[adv$id == "thin_trading"], "scholes_williams", fixed = TRUE)
  expect_match(adv$finding[adv$id == "low_r_squared"],
    sprintf("median R-squared %.3f", stats::median(model_stats(f)$r_squared)),
    fixed = TRUE
  )

  sw <- es_advise(es_fit(d, model = "scholes_williams"))
  expect_equal(sw$severity[sw$id == "thin_trading"], "info")
  expect_match(sw$recommendation[sw$id == "thin_trading"], "already adjusts", fixed = TRUE)

  f$events$status[1] <- "dropped"
  f$events$reason[1] <- "insufficient estimation data for model `market` (50 < min_estimation = 60)"
  drop <- es_advise(f)
  expect_match(drop$finding[drop$id == "dropped_events"],
    "1 of 8 events (12%) were dropped, most often for: insufficient estimation data",
    fixed = TRUE
  )
})

test_that("es_advise takes es_fit, es_diagnose and es_diagnose() arguments", {
  f <- es_fit(small_data(n = 12))
  bh <- es_advise(f, measure = "bhar", window = c(0, 10))
  expect_equal(attr(bh, "diagnose")$measure, "bhar")
  expect_match(bh$finding[bh$id == "bhar"], "BHAR over (0,10)", fixed = TRUE)
  m <- es_fit(small_data(n = 12), model = "mean")
  from_dg <- es_advise(es_diagnose(m))
  expect_false("constant_mean" %in% from_dg$id) # fit rules need the fit
  expect_true("constant_mean" %in% es_advise(m)$id)
  expect_error(es_advise(f$params), "event_study, es_fit or es_diagnose")
})

test_that("print and tidy", {
  es <- study()
  adv <- es_advise(es)
  expect_output(print(adv), "<es_advice> Market model, CAR (-1,1), 12 events: 3 rules fired", fixed = TRUE)
  expect_output(print(adv), "! few_events [warning, test choice]", fixed = TRUE)
  td <- tidy(adv)
  expect_false(inherits(td, "es_advice"))
  expect_s3_class(td, "tbl_df")
  expect_null(attr(td, "diagnose"))
  expect_equal(td$id, adv$id)
  clean <- adv[0, ]
  expect_output(print(clean), "Every check passed")
})

test_that("an llm interpretation keeps grounded sentences and drops the rest", {
  es <- study()
  dg <- attr(es_advise(es), "diagnose")
  v <- sprintf("%.3f", dg$checks$value[dg$checks$check == "event_variance"])
  s <- sprintf("%.1f%%", 100 * dg$checks$size[dg$checks$check == "correlation"])
  seen <- NULL
  llm <- function(prompt) {
    seen <<- prompt
    paste0(
      "The SCAR variance ratio is ", v, " and correlation gives a size of ", s, ". ",
      "The skewness is 42.5! Only 12 events (from 2015), so p < .05 is hard to reach at 5%."
    )
  }
  expect_warning(adv <- es_advise(es, llm = llm), "Dropped 1 sentence",
    class = "eventstudyfin_warning_llm"
  )
  expect_equal(
    attr(adv, "interpretation"),
    paste0(
      "The SCAR variance ratio is ", v, " and correlation gives a size of ", s, ". ",
      "Only 12 events (from 2015), so p < .05 is hard to reach at 5%."
    )
  )
  expect_equal(attr(adv, "llm")$dropped, "The skewness is 42.5!")
  expect_identical(attr(adv, "llm")$prompt, seen)
  expect_match(seen, "Diagnostic checks", fixed = TRUE)
  expect_match(seen, "- [warning] few_events: Only 12 events", fixed = TRUE)
  expect_output(print(adv), "Interpretation (from `llm`", fixed = TRUE)
})

test_that("llm failures fall back to the offline advice", {
  es <- study()
  offline <- es_advise(es)
  expect_warning(adv <- es_advise(es, llm = function(prompt) stop("no network")), "no network",
    class = "eventstudyfin_warning_llm"
  )
  expect_null(attr(adv, "interpretation"))
  expect_equal(tidy(adv), tidy(offline))
  expect_warning(es_advise(es, llm = function(prompt) 42), "did not return a string")
  expect_error(es_advise(es, llm = "a model"), "`llm` must be NULL or a function")
})

test_that("numbers are parsed with the precision they are written to", {
  n <- parse_numbers("lag-1 autocorrelation -0.25, size 5.2% or 7 percent, 1.5e-3 over (-1,1) in ff3")
  expect_equal(n$literal, c("-0.25", "5.2%", "7 percent", "1.5e-3", "-1", "1"))
  expect_equal(n$value, c(-0.25, 0.052, 0.07, 0.0015, -1, 1))
  expect_equal(n$tol, c(0.005, 0.0005, 0.005, 5e-5, 0.5, 0.5))
  expect_equal(n$integer, c(FALSE, FALSE, FALSE, FALSE, TRUE, TRUE))
  expect_true(number_grounded(0.052, 0.0005, FALSE, values = 0.0516, counts = 12))
  expect_false(number_grounded(0.06, 0.005, FALSE, values = 0.0516, counts = 12))
  expect_true(number_grounded(12, 0.5, TRUE, values = numeric(), counts = 12))
  expect_true(number_grounded(1997, 0.5, TRUE, values = numeric(), counts = 12))
  expect_true(number_grounded(0.1, 0.05, FALSE, values = numeric(), counts = 12))
  expect_false(number_grounded(13, 0.5, TRUE, values = numeric(), counts = 12))
})

test_that("the advisor contains no network code", {
  fns <- c(
    "es_advise", "advice_context", "interpret_advice", "advice_prompt", "ground_reply",
    "grounding_values", "parse_numbers", "fire_rule", "recommend_tests"
  )
  src <- unlist(lapply(fns, function(f) deparse(get(f, asNamespace("eventstudyfin")))))
  expect_false(any(grepl("httr|curl|url\\(|download\\.file|socketConnection|ellmer", src)))
})

test_that("every rule writes a finding and a recommendation once its check is flagged", {
  ctx <- advice_context(study())
  ctx$ck <- lapply(ctx$ck, function(k) {
    k$flagged <- TRUE
    k
  })
  fired <- Filter(Negate(is.null), lapply(advice_rules(), fire_rule, ctx = ctx))
  ids <- vapply(fired, `[[`, "", "id")
  expect_true(all(c("autocorrelation", "fat_tails", "skewness") %in% ids))
  for (row in fired) {
    expect_true(nzchar(row$finding) && !grepl("NA", row$finding, fixed = TRUE), label = row$id)
    expect_true(nzchar(row$recommendation), label = row$id)
    expect_true(row$severity %in% c("error", "warning", "info"), label = row$id)
  }
})
