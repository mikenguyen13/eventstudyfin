#' Run the full robustness battery in one call
#'
#' Reruns an event study under every standard alternative choice and reports
#' whether the headline result survives each one: other test statistics,
#' other expected-return models, other event windows, other estimation
#' windows, bootstrap inference, placebo (pseudo-event) p-values, the
#' [es_diagnose()] checks and the minimum detectable effect. It is the
#' battery referees ask for (Brown and Warner 1985; MacKinlay 1997; Kolari
#' and Pynnonen 2010), assembled from [es_test()], [es_compare()],
#' [es_sensitivity()], [es_bootstrap()], [es_placebo()], [es_diagnose()] and
#' [es_mde()] with the study's own settings.
#'
#' **Baseline.** The headline result is the first test of `x` (or `"t"`) on
#' the study's window, model and measure. Every specification is compared
#' with it: `same_sign` says whether the estimate keeps the baseline's sign,
#' `significant` whether it is also significant at `alpha`. A result that
#' keeps its sign and significance across specifications is robust. One that
#' flips with the model or window is fragile.
#'
#' **Checks** (`checks`):
#'
#' * `"tests"`: the default battery of [es_default_tests()] for the measure.
#' * `"models"`: every model in `models` whose factors the data provide,
#'   on the events that all of them fit.
#' * `"windows"`: the standard windows of [es_windows()] that fit inside the
#'   event window.
#' * `"estimation"`: estimation windows of different lengths and gaps
#'   ([es_sensitivity()]).
#' * `"bootstrap"`: bootstrap-t by event and wild bootstrap clustered by
#'   event date ([es_bootstrap()]). The wild bootstrap needs at least five
#'   event dates and is skipped, with a note, below that.
#' * `"placebo"`: empirical p-values from pseudo-events of the same firms
#'   ([es_placebo()]). When events share a date, the events of a date move
#'   together to one pseudo-date (`cluster = "date"`), so the placebo
#'   samples keep the cross-correlation of the real one. It refits the study `n_sims` times and takes most of
#'   the run time, so leave it out of `checks` while iterating and run it
#'   once at the end.
#' * `"diagnose"`: the [es_diagnose()] checks. Tests that a flagged problem
#'   invalidates are marked `recommended = FALSE` in the summary.
#' * `"mde"`: the minimum detectable CAR ([es_mde()]), for reading a null
#'   result.
#'
#' Checks that need the data (`"models"`, `"estimation"`, `"placebo"`) are
#' skipped when `x` is an `es_fit`. A check that fails is skipped with its
#' error message, so one problem never stops the battery. `$skipped` lists
#' them.
#'
#' @param x An [event_study()] result, an `es_data` object or an `es_fit`.
#' @param checks Checks to run, see Details. Default: all.
#' @param model Baseline model when `x` is an `es_data`. Ignored otherwise.
#' @param models Candidate models for the `"models"` check. Those whose
#'   roles the data lack are left out.
#' @param test Baseline test. Default: the first test of `x`, else `"t"`.
#' @param window Baseline window. Default: the study's window.
#' @param measure `"car"` or `"bhar"`. Default: the study's measure.
#' @param alpha Significance level.
#' @param lengths,gaps Estimation-window lengths and gaps for
#'   `"estimation"`, see [es_sensitivity()].
#' @param n_boot Bootstrap draws.
#' @param n_sims Placebo samples.
#' @param seed Optional seed for the bootstrap and placebo draws. The global
#'   RNG state is restored afterwards.
#' @param quiet Suppress progress messages? Default `FALSE`.
#'
#' @return An object of class `es_robustness`: `summary` (tibble, one row
#'   per specification: `check`, `spec`, `test`, `window`, `n`, `estimate`,
#'   `statistic`, `p_value`, `same_sign`, `significant`, `recommended`),
#'   `baseline` (its first row), `results` (the object each check returned,
#'   by name), `skipped` (tibble: `check`, `reason`), `study` (the
#'   `event_study`), `alpha` and `measure`. `tidy()` returns `summary`,
#'   `autoplot()` draws a specification curve, and [es_report()] and
#'   [es_report_section()] accept it and add the battery to the robustness
#'   section.
#'
#' @references
#' Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The case
#' of event studies. *Journal of Financial Economics*, 14(1), 3-31.
#'
#' Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
#' cross-sectional correlation of abnormal returns. *Review of Financial
#' Studies*, 23(11), 3996-4025.
#'
#' MacKinlay, A. C. (1997). Event studies in economics and finance.
#' *Journal of Economic Literature*, 35(1), 13-39.
#'
#' Simonsohn, U., Simmons, J. P., & Nelson, L. D. (2020). Specification
#' curve analysis. *Nature Human Behaviour*, 4(11), 1208-1214.
#'
#' Webb, M. D. (2023). Reworking wild bootstrap-based inference for
#' clustered errors. *Canadian Journal of Economics*, 56(3), 839-858.
#' @family robustness
#' @export
#' @examples
#' es <- event_study(sim_returns, sim_events,
#'   market = "mkt", rf = "rf",
#'   factors = c(smb = "smb", hml = "hml"), quiet = TRUE
#' )
#' rob <- es_robustness(es, checks = c("tests", "models", "windows", "diagnose"))
#' rob
#' autoplot(rob)
#' \donttest{
#' # everything, then one report with the battery in it
#' rob <- es_robustness(es, n_boot = 499, n_sims = 50, seed = 1)
#' if (requireNamespace("knitr", quietly = TRUE)) {
#'   es_report(rob, file.path(tempdir(), "report.md"))
#' }
#' }
es_robustness <- function(x,
                          checks = c(
                            "tests", "models", "windows", "estimation", "bootstrap",
                            "placebo", "diagnose", "mde"
                          ),
                          model = "market",
                          models = c(
                            "mean", "market_adjusted", "market", "scholes_williams",
                            "capm", "ff3", "carhart", "ff5"
                          ),
                          test = NULL, window = NULL, measure = NULL, alpha = 0.05,
                          lengths = c(60L, 120L, 240L), gaps = c(0L, 10L, 30L),
                          n_boot = 999L, n_sims = 100L, seed = NULL, quiet = FALSE) {
  bad <- setdiff(checks, robustness_checks)
  es_check(is.character(checks) && length(checks) && !length(bad),
    sprintf("Unknown check%s %s.", plural(length(bad)), fmt_vec(bad)),
    fix = sprintf("Use any of %s.", fmt_vec(robustness_checks, 10))
  )
  es_check(is.numeric(alpha) && length(alpha) == 1 && alpha > 0 && alpha < 0.5,
    "`alpha` must be a single number between 0 and 0.5."
  )
  d <- if (inherits(x, "es_data")) x else if (inherits(x, "event_study")) x$data
  study <- if (inherits(x, "es_data")) {
    event_study_from(es_fit(x, model, quiet = TRUE), measure %||% "car", window, test)
  } else {
    if (inherits(x, "es_fit")) x <- report_study(x)
    es_check(inherits(x, "event_study"), "`x` must be an event_study, es_data or es_fit object.",
      fix = "Run event_study() first."
    )
    x
  }
  fit <- study$fit
  measure <- match_choice(measure %||% study$measure %||% "car", c("car", "bhar"), "measure")
  w <- check_sub_window(window %||% study$window, fit$spec)
  test <- test %||% study$tests$test[1] %||% "t"
  es_check(is.character(test) && length(test) == 1, "`test` must be a single test name.")
  base <- es_test(fit, test = test, window = w, measure = measure)
  sgn <- sign(base$estimate)

  run <- function(check, code) {
    if (!check %in% checks) {
      return(NULL)
    }
    es_inform(sprintf("es_robustness(): %s", check), quiet)
    tryCatch(code, error = function(e) {
      skipped[[check]] <<- sub("\n.*", "", conditionMessage(e))
      NULL
    })
  }
  need_data <- function() {
    es_check(!is.null(d) && identical(d$spec$layout, "calendar"),
      "needs the es_data of the study (pass an event_study or es_data).",
      type = "no_data"
    )
  }
  skipped <- list()
  res <- list()

  res$tests <- run("tests", es_test(fit,
    test = unique(c(test, es_default_tests(measure))),
    window = w, measure = measure
  ))
  res$models <- run("models", {
    need_data()
    have <- available_roles(d)
    m <- Filter(function(mm) all(mm$requires %in% have), lapply(models, resolve_model))
    es_check(length(m) > 1, "fewer than two candidate models fit the data's roles.")
    es_compare(d,
      models = m, test = test, windows = list(w), measure = measure,
      common_events = TRUE
    )
  })
  res$windows <- run("windows", es_test(fit,
    test = test, window = es_windows(fit, measure = measure), measure = measure
  ))
  res$estimation <- run("estimation", {
    need_data()
    es_sensitivity(d,
      lengths = lengths, gaps = gaps, model = fit$model, test = test,
      windows = list(w), measure = measure
    )
  })
  dates <- fit$events$trading_date[fit$events$event_id %in% fit$params$event_id]
  n_dates <- length(unique(dates))
  res$bootstrap <- run("bootstrap", with_seed(seed, {
    es_check(nrow(fit$params) >= 3, sprintf(
      "the bootstrap needs at least 3 events, and the sample has %d.", nrow(fit$params)
    ))
    b <- list(t = es_bootstrap(fit, w, measure = measure, n_boot = n_boot))
    # with a handful of date clusters even Webb weights cannot mimic the
    # sampling distribution (Webb 2023)
    if (n_dates >= 5) {
      b$wild_date <- es_bootstrap(fit, w,
        measure = measure, method = "wild", cluster = "date", n_boot = n_boot
      )
    } else {
      skipped$bootstrap <- sprintf(
        "the wild bootstrap by date needs at least 5 event dates, and the sample has %d.", n_dates
      )
    }
    b
  }))
  res$placebo <- run("placebo", {
    need_data()
    es_placebo(d,
      n_sims = n_sims, model = fit$model, test = unique(c(test, es_default_tests(measure))),
      window = w, measure = measure, alpha = alpha,
      cluster = if (anyDuplicated(dates)) "date" else "event", seed = seed
    )
  })
  res$diagnose <- run("diagnose", es_diagnose(fit, window = w, measure = measure, alpha = alpha))
  res$mde <- run("mde", {
    es_check(measure == "car", "es_mde() is for CARs.")
    es_mde(fit, window = w, alpha = alpha)
  })

  rows <- function(check, spec, tt, p = tt$p_value) {
    data.frame(
      check = check, spec = spec, test = tt$test, window = tt$window, n = tt$n,
      estimate = tt$estimate, statistic = tt$statistic, p_value = p,
      stringsAsFactors = FALSE
    )
  }
  boot <- res$bootstrap
  summ <- rbind(
    rows("baseline", fit$model$name, base),
    if (!is.null(res$tests)) rows("tests", fit$model$name, res$tests),
    if (!is.null(res$models)) rows("models", res$models$results$model, res$models$results),
    if (!is.null(res$windows)) rows("windows", fit$model$name, res$windows),
    if (!is.null(res$estimation)) {
      rows("estimation", res$estimation$results$model, res$estimation$results)
    },
    if (!is.null(boot)) {
      do.call(rbind, Map(function(b, nm) {
        rows("bootstrap", fit$model$name, cbind(test = paste0("boot_", nm), b$result))
      }, boot, names(boot)))
    },
    if (!is.null(res$placebo)) {
      rows("placebo", fit$model$name, res$placebo$actual, res$placebo$actual$empirical_p)
    }
  )
  summ$same_sign <- sign(summ$estimate) == sgn
  summ$significant <- summ$same_sign & summ$p_value < alpha
  dg <- res$diagnose
  # bootstrap rows are not tests es_diagnose() rules on
  summ$recommended <- if (is.null(dg)) {
    NA
  } else {
    ifelse(summ$test %in% es_list_tests()$name, summ$test %in% dg$recommended, NA)
  }
  summ <- tibble::as_tibble(summ)
  structure(
    list(
      summary = summ, baseline = summ[1, ], results = res,
      skipped = tibble::tibble(
        check = as.character(names(skipped)),
        reason = vapply(skipped, identity, "", USE.NAMES = FALSE)
      ),
      study = study, alpha = alpha, measure = measure
    ),
    class = "es_robustness"
  )
}

robustness_checks <- c(
  "tests", "models", "windows", "estimation", "bootstrap", "placebo", "diagnose", "mde"
)

event_study_from <- function(fit, measure, window, test) {
  w <- check_sub_window(window %||% default_window(fit$spec, measure), fit$spec)
  structure(
    list(
      data = NULL, fit = fit,
      tests = es_test(fit, test = test, window = w, measure = measure), aar = es_aar(fit),
      car = es_car(fit, w), window = w, measure = measure,
      bhar = if (measure == "bhar") es_bhar(fit, w)
    ),
    class = "event_study"
  )
}

# One line per check: specifications, same sign, significant.
robustness_tally <- function(x) {
  # a test the sample cannot evaluate (NA p-value) is not a specification
  s <- x$summary[x$summary$check != "baseline" & !is.na(x$summary$p_value), , drop = FALSE]
  if (!nrow(s)) {
    return(data.frame(check = character(), specs = integer(), same_sign = integer(), significant = integer()))
  }
  s$check <- factor(s$check, levels = unique(s$check))
  out <- do.call(rbind, lapply(split(s, s$check), function(g) {
    data.frame(
      check = as.character(g$check[1]), specs = nrow(g),
      same_sign = sum(g$same_sign, na.rm = TRUE),
      significant = sum(g$significant, na.rm = TRUE), stringsAsFactors = FALSE
    )
  }))
  rownames(out) <- NULL
  out
}

#' @export
print.es_robustness <- function(x, ...) {
  b <- x$baseline
  lab <- if (x$measure == "bhar") "Mean BHAR" else "CAAR"
  cat(sprintf(
    "<es_robustness> baseline %s%s = %.4f (%s, %s test, p = %s), %d events\n",
    lab, b$window, b$estimate, b$spec, b$test, format_p(b$p_value), b$n
  ))
  tl <- robustness_tally(x)
  if (nrow(tl)) {
    cat(sprintf("  Specifications with the baseline's sign, and also significant at %s:\n", x$alpha))
    print(
      data.frame(
        check = tl$check, specs = tl$specs,
        same_sign = sprintf("%d/%d", tl$same_sign, tl$specs),
        significant = sprintf("%d/%d", tl$significant, tl$specs)
      ),
      row.names = FALSE, right = FALSE
    )
  }
  dg <- x$results$diagnose
  if (!is.null(dg)) {
    fl <- dg$checks$check[dg$checks$flagged %in% TRUE]
    cat(sprintf(
      "  Diagnostics flag %s. Tests robust to them: %s\n",
      if (length(fl)) fmt_vec(fl, 10) else "nothing", fmt_vec(dg$recommended, 10)
    ))
  }
  mde <- x$results$mde
  if (!is.null(mde)) {
    cat(sprintf(
      "  Minimum detectable CAR%s: %.4f (power %.0f%%, alpha %s)\n",
      mde$window[1], mde$mde[1], 100 * mde$power[1], mde$alpha[1]
    ))
  }
  for (i in seq_len(nrow(x$skipped))) {
    cat(sprintf("  Skipped %s: %s\n", x$skipped$check[i], x$skipped$reason[i]))
  }
  cat("  Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)\n")
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_robustness <- function(x, ...) as_broom(x$summary)

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_robustness <- function(object, ...) {
  # as in the tally, a test the sample cannot evaluate is not a specification
  s <- object$summary[!is.na(object$summary$p_value), , drop = FALSE]
  s <- s[order(s$estimate), , drop = FALSE]
  s$rank <- seq_len(nrow(s))
  s$sig <- ifelse(s$p_value < object$alpha, sprintf("p < %s", object$alpha), "not significant")
  s$check <- factor(s$check, levels = unique(object$summary$check))
  ggplot2::ggplot(s, ggplot2::aes(x = .data$rank, y = .data$estimate)) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey50") +
    ggplot2::geom_hline(yintercept = object$baseline$estimate, colour = "grey50", linetype = 2) +
    ggplot2::geom_point(ggplot2::aes(colour = .data$check, shape = .data$sig), size = 2.4) +
    ggplot2::scale_shape_manual(values = stats::setNames(c(16, 1), c(
      sprintf("p < %s", object$alpha), "not significant"
    ))) +
    ggplot2::labs(
      x = "Specification (sorted by estimate)",
      y = if (object$measure == "bhar") "Mean BHAR" else "CAAR",
      colour = "Check", shape = NULL, title = "Specification curve",
      subtitle = "Dashed line: baseline estimate"
    )
}
