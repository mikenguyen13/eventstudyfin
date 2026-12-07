#' Advice on test choice and robustness
#'
#' A rule-based advisor: a small knowledge base of rules fired against the
#' [es_diagnose()] checks and the fitted model. Each fired rule states what
#' was found, with the number behind it, what to do, and where the advice
#' comes from. It runs offline and is deterministic. An optional `llm`
#' function adds a short interpretation in prose whose numbers are checked
#' against the diagnostics.
#'
#' **Rules.** Diagnostic rules fire exactly when [es_diagnose()] flags their
#' check, so they share its thresholds.
#'
# nolint start: line_length_linter.
#' | rule | fires when | advice | category |
#' |---|---|---|---|
#' | `cross_correlation` | `correlation` flagged | KP, clustered, CRS or date-portfolio tests; calendar time | test choice |
#' | `kp_miscalibrated` | `kp_calibration` flagged | clustered, date-portfolio, crude or BMP tests | test choice |
#' | `event_induced_variance` | `event_variance` flagged | BMP, KP, t, generalized rank | test choice |
#' | `autocorrelation` | `autocorrelation` flagged | cross-sectional variance; HAC calendar time | test choice |
#' | `fat_tails` | `tails` flagged | rank and sign tests | test choice |
#' | `skewness` | `skewness` flagged | skewness-adjusted and Hall t, generalized sign and rank tests, bootstrap | test choice |
#' | `few_events` | `sample_size` flagged | permutation, generalized rank, bootstrap | test choice |
#' | `few_event_dates` | `event_dates` flagged | CRS, date portfolios, wild cluster bootstrap | test choice |
#' | `thin_trading` | `thin_trading` flagged | Scholes-Williams, Dimson or trade-to-trade models | robustness |
#' | `low_r_squared` | median R-squared below 0.10 | a richer or better-matched benchmark | robustness |
#' | `constant_mean` | constant-mean model | the market model | robustness |
#' | `dropped_events` | any event dropped | check the screens with [es_attrition()] | robustness |
#' | `bhar` | measure is BHAR | skewness-robust tests; cumulative measures for causal claims | robustness |
#' | `check_size` | any check flagged | measure sizes with [es_placebo()] | robustness |
# nolint end
#'
#' A rule recommends those of its candidate tests that survive every
#' flagged problem (`es_diagnose()$recommended`), so it never names a test
#' that another flagged check invalidates. Where [es_diagnose()] finds the
#' crude dependence adjustment invalid under autocorrelation, the advice
#' follows it.
#'
#' **Severity.** A flagged check with an implied size (correlation,
#' KP calibration, event-induced variance, autocorrelation) is an `"error"`
#' when it invalidates a reported test (the tests of an [event_study()],
#' else the default battery of [es_test()]) and a `"warning"` otherwise. A
#' flagged rule of thumb (skewness, tails, few events or event dates) is a
#' `"warning"` when it affects a reported test and `"info"` otherwise. Thin
#' trading is a `"warning"` unless the model already adjusts for it. Model
#' and sample rules are `"info"`; the 0.10 R-squared threshold is a
#' convention of this advisor, since [es_diagnose()] does not check model
#' fit.
#'
#' **Language model.** `llm` is any function that takes a prompt string and
#' returns a string: eventstudyfin contains no network code, so you choose
#' the provider and hold the credentials. The prompt holds the design, the
#' reported tests, the diagnostic checks and the fired rules, and asks for a
#' short interpretation that uses only those numbers. Every number in each
#' sentence of the reply must then match a value of the prompt or the
#' diagnostics, to the precision written or within 1%; event counts, years
#' and the levels 0.01, 0.05 and 0.10 are exempt. Sentences that fail are
#' dropped with one warning. If `llm` fails, the offline advice is returned
#' with a warning. The checked text is in `attr(, "interpretation")`, and the
#' prompt, raw reply and dropped sentences in `attr(, "llm")`.
#'
#' @param x An [event_study()], [es_fit()] or [es_diagnose()] object; for
#'   `tidy()`, an `es_advice`. Model and sample rules need the fit, so they
#'   are skipped for an `es_diagnose`.
#' @param llm Optional `function(prompt)` returning a string; see Details.
#' @param ... Passed to [es_diagnose()] (e.g. `window`, `measure`, `alpha`)
#'   unless `x` is an `es_diagnose`. For an `event_study` the defaults are
#'   its test window and measure.
#'
#' @return An object of class `es_advice`: a tibble of fired rules, most
#'   severe first, with columns `id`, `category` (`"test choice"` or
#'   `"robustness"`), `severity` (`"error"`, `"warning"` or `"info"`),
#'   `check` (the [es_diagnose()] check, `NA` for model and sample rules),
#'   `size` (its implied size), `finding`, `recommendation` and `reference`.
#'   The diagnostics are in `attr(, "diagnose")`. `tidy()` returns the plain
#'   tibble.
#'
#' @references
#' Barber, B. M., & Lyon, J. D. (1997). Detecting long-run abnormal stock
#' returns: The empirical power and specification of test statistics.
#' *Journal of Financial Economics*, 43(3), 341-372.
#'
#' Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
#' methodology under conditions of event-induced variance. *Journal of
#' Financial Economics*, 30(2), 253-272.
#'
#' Brown, S. J., & Warner, J. B. (1980). Measuring security price
#' performance. *Journal of Financial Economics*, 8(3), 205-258.
#'
#' Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The case
#' of event studies. *Journal of Financial Economics*, 14(1), 3-31.
#'
#' Cameron, A. C., Gelbach, J. B., & Miller, D. L. (2008). Bootstrap-based
#' improvements for inference with clustered errors. *Review of Economics
#' and Statistics*, 90(3), 414-427.
#'
#' Corrado, C. J. (1989). A nonparametric test for abnormal security-price
#' performance in event studies. *Journal of Financial Economics*, 23(2),
#' 385-395.
#'
#' Cowan, A. R. (1992). Nonparametric event study tests. *Review of
#' Quantitative Finance and Accounting*, 2(4), 343-358.
#'
#' Dimson, E. (1979). Risk measurement when shares are subject to infrequent
#' trading. *Journal of Financial Economics*, 7(2), 197-226.
#'
#' Efron, B., & Tibshirani, R. J. (1993). *An Introduction to the
#' Bootstrap*. Chapman & Hall.
#'
#' Fama, E. F., & French, K. R. (1993). Common risk factors in the returns on
#' stocks and bonds. *Journal of Financial Economics*, 33(1), 3-56.
#'
#' Goldsmith-Pinkham, P., & Lyu, T. (2025). Causal inference in financial
#' event studies. arXiv:2511.15123.
#'
#' Hall, P. (1992). On the removal of skewness by transformation. *Journal
#' of the Royal Statistical Society: Series B*, 54(1), 221-228.
#'
#' Jaffe, J. F. (1974). Special information and insider trading. *Journal of
#' Business*, 47(3), 410-428.
#'
#' Johnson, N. J. (1978). Modified t tests and confidence intervals for
#' asymmetrical populations. *Journal of the American Statistical
#' Association*, 73(363), 536-544.
#'
#' Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
#' cross-sectional correlation of abnormal returns. *Review of Financial
#' Studies*, 23(11), 3996-4025.
#'
#' Kolari, J. W., & Pynnonen, S. (2011). Nonparametric rank tests for event
#' studies. *Journal of Empirical Finance*, 18(5), 953-971.
#'
#' Kothari, S. P., & Warner, J. B. (2007). Econometrics of event studies. In
#' B. E. Eckbo (Ed.), *Handbook of Empirical Corporate Finance* (Vol. 1,
#' pp. 3-36). Elsevier.
#'
#' Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
#' tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
#' 165-201.
#'
#' MacKinlay, A. C. (1997). Event studies in economics and finance.
#' *Journal of Economic Literature*, 35(1), 13-39.
#'
#' Maynes, E., & Rumsey, J. (1993). Conducting event studies with thinly
#' traded stocks. *Journal of Banking & Finance*, 17(1), 145-157.
#'
#' Newey, W. K., & West, K. D. (1987). A simple, positive semi-definite,
#' heteroskedasticity and autocorrelation consistent covariance matrix.
#' *Econometrica*, 55(3), 703-708.
#'
#' Romano, J. P. (1990). On the behavior of randomization tests without a
#' group invariance assumption. *Journal of the American Statistical
#' Association*, 85(411), 686-692.
#'
#' Scholes, M., & Williams, J. (1977). Estimating betas from nonsynchronous
#' data. *Journal of Financial Economics*, 5(3), 309-327.
#'
#' Webb, M. D. (2023). Reworking wild bootstrap-based inference for
#' clustered errors. *Canadian Journal of Economics*, 56(3), 839-858.
#' @family reporting
#' @seealso [es_diagnose()] for the checks, [es_report()] for a report that
#'   includes the advice.
#' @export
#' @examples
#' es <- event_study(sim_returns, sim_events[1:12, ], market = "mkt", quiet = TRUE)
#' adv <- es_advise(es)
#' adv
#' tidy(adv)
#'
#' # Any function(prompt) returning a string can interpret the advice. This
#' # stand-in quotes one diagnostic number and invents another; the second
#' # sentence is dropped with a warning.
#' fake_llm <- function(prompt) {
#'   n <- regmatches(prompt, regexpr("(?<=events: )[0-9]+", prompt, perl = TRUE))
#'   paste0("Only ", n, " events, so rank tests are safer. Skewness is 99.")
#' }
#' attr(es_advise(es, llm = fake_llm), "interpretation")
#'
#' \dontrun{
#' # ellmer, with any chat provider it supports
#' chat <- ellmer::chat_ollama(model = "llama3.2")
#' es_advise(es, llm = function(prompt) chat$chat(prompt, echo = "none"))
#'
#' # httr2, with a local Ollama server
#' ask <- function(prompt) {
#'   req <- httr2::request("http://localhost:11434/api/generate")
#'   req <- httr2::req_body_json(req, list(model = "llama3.2", prompt = prompt, stream = FALSE))
#'   httr2::resp_body_json(httr2::req_perform(req))$response
#' }
#' es_advise(es, llm = ask)
#' }
es_advise <- function(x, llm = NULL, ...) {
  es_check(is.null(llm) || is.function(llm), "`llm` must be NULL or a function(prompt) returning a string.",
    fix = "Wrap your client, e.g. `llm = function(prompt) chat$chat(prompt)`."
  )
  ctx <- advice_context(x, ...)
  rows <- Filter(Negate(is.null), lapply(advice_rules(), fire_rule, ctx = ctx))
  tb <- if (length(rows)) do.call(rbind, rows) else fire_rule(NULL, ctx)
  size <- ifelse(is.na(tb$size), -1, tb$size)
  tb <- tb[order(match(tb$severity, c("error", "warning", "info")), -size, seq_len(nrow(tb))), ,
    drop = FALSE
  ]
  rownames(tb) <- NULL
  out <- tibble::new_tibble(tibble::as_tibble(tb), class = "es_advice")
  attr(out, "diagnose") <- ctx$dg
  if (!is.null(llm)) out <- interpret_advice(out, ctx, llm)
  out
}

advice_context <- function(x, ...) {
  fit <- results <- NULL
  if (inherits(x, "es_diagnose")) {
    dg <- x
  } else {
    es_check(inherits(x, c("event_study", "es_fit")),
      "`x` must be an event_study, es_fit or es_diagnose object.",
      fix = "Run event_study(), es_fit() or es_diagnose() first."
    )
    study <- inherits(x, "event_study")
    fit <- if (study) x$fit else x
    args <- list(...)
    if (study) args <- utils::modifyList(list(window = x$window, measure = x$measure %||% "car"), args)
    dg <- do.call(es_diagnose, c(list(fit), args))
    if (study) results <- x$tests
  }
  ck <- dg$checks
  list(
    dg = dg, fit = fit, results = results,
    tests = if (is.null(results)) es_default_tests(dg$measure) else unique(results$test),
    ck = stats::setNames(split(ck, seq_len(nrow(ck))), ck$check),
    r2 = if (!is.null(fit)) stats::median(model_stats(fit)$r_squared, na.rm = TRUE)
  )
}

ck_flag <- function(ctx, check) isTRUE(ctx$ck[[check]]$flagged)
ck_value <- function(ctx, check) ctx$ck[[check]]$value %||% NA_real_
ck_size <- function(ctx, check) ctx$ck[[check]]$size %||% NA_real_
ck_hits <- function(ctx, check) {
  aff <- ctx$ck[[check]]$affects
  if (is.null(aff)) character() else intersect(strsplit(aff, ", ", fixed = TRUE)[[1]], ctx$tests)
}
thin_model <- function(ctx) {
  !is.null(ctx$fit) && ctx$fit$model$name %in% c("scholes_williams", "dimson", "trade_to_trade")
}

rule <- function(id, category, check = NA_character_, finding, recommendation, reference,
                 when = NULL, severity = NULL) {
  list(
    id = id, category = category, check = check, finding = finding,
    recommendation = recommendation, reference = reference, when = when, severity = severity
  )
}

# One row for a fired rule, NULL otherwise; rule = NULL gives the empty table.
fire_rule <- function(rule, ctx) {
  if (is.null(rule)) {
    return(data.frame(
      id = character(), category = character(), severity = character(),
      check = character(), size = numeric(), finding = character(),
      recommendation = character(), reference = character(),
      stringsAsFactors = FALSE
    ))
  }
  on <- if (is.null(rule$when)) ck_flag(ctx, rule$check) else isTRUE(rule$when(ctx))
  if (!on) {
    return(NULL)
  }
  diag <- !is.na(rule$check)
  hits <- if (diag) ck_hits(ctx, rule$check) else character()
  size <- if (diag) ck_size(ctx, rule$check) else NA_real_
  severity <- if (is.function(rule$severity)) {
    rule$severity(ctx)
  } else if (!is.null(rule$severity)) {
    rule$severity
  } else if (is.na(size)) {
    if (length(hits)) "warning" else "info"
  } else {
    if (length(hits)) "error" else "warning"
  }
  finding <- rule$finding(ctx)
  if (length(hits)) finding <- sprintf("%s Reported tests affected: %s.", finding, paste(hits, collapse = ", "))
  data.frame(
    id = rule$id, category = rule$category, severity = severity, check = rule$check,
    size = size, finding = finding, recommendation = rule$recommendation(ctx),
    reference = rule$reference, stringsAsFactors = FALSE
  )
}

# The candidates that survive every flagged problem, as runnable advice.
recommend_tests <- function(ctx, candidates, extra = NULL) {
  ok <- intersect(candidates, ctx$dg$recommended)
  s <- if (length(ok)) {
    sprintf(
      "Report %s, which survive%s every flagged problem: es_test(fit, test = c(%s)).",
      and_list(ok), if (length(ok) == 1) "s" else "", paste0("\"", ok, "\"", collapse = ", ")
    )
  } else {
    sprintf(
      "None of %s survives every flagged problem; confirm with es_bootstrap() and check sizes with es_placebo().",
      and_list(candidates, "or")
    )
  }
  paste(c(s, extra), collapse = " ")
}

and_list <- function(x, and = "and") {
  if (length(x) < 2) {
    return(x)
  }
  paste(paste(x[-length(x)], collapse = ", "), and, x[length(x)])
}

advice_rules <- function() {
  meas <- function(ctx) toupper(ctx$dg$measure)
  nominal <- function(ctx) pct(ctx$dg$alpha, 0)
  list(
    rule("cross_correlation", "test choice", "correlation",
      finding = function(ctx) {
        sprintf(
          paste(
            "Event windows share calendar days and residuals are correlated: the variance of the",
            "mean %s is inflated %.2f times, so a nominal %s test that treats events as",
            "independent rejects %s of the time."
          ),
          meas(ctx), ck_value(ctx, "correlation"), nominal(ctx), pct(ck_size(ctx, "correlation"), 1)
        )
      },
      recommendation = function(ctx) {
        recommend_tests(
          ctx, c(
            if (!ck_flag(ctx, "kp_calibration")) "kp",
            if (!ck_flag(ctx, "event_dates")) "cluster", "crs", "date_portfolio", "crude"
          ),
          "Calendar-time portfolios (es_calendar_time()) avoid the problem."
        )
      },
      reference = "Kolari and Pynnonen (2010); Jaffe (1974); Brown and Warner (1980)"
    ),
    rule("kp_miscalibrated", "test choice", "kp_calibration",
      finding = function(ctx) {
        s <- ck_size(ctx, "kp_calibration")
        sprintf(
          paste(
            "The Kolari-Pynnonen correction uses the correlation of all pairs of events rather",
            "than of the days their windows share (variance factor ratio %.2f), so a nominal %s",
            "KP test rejects %s of the time."
          ),
          ck_value(ctx, "kp_calibration"), nominal(ctx),
          if (is.na(s)) "an undefined share" else pct(s, 1)
        )
      },
      recommendation = function(ctx) {
        recommend_tests(
          ctx, c("cluster", "date_portfolio", "crude", "bmp"),
          if (!is.null(ctx$fit) && ctx$fit$model$name %in% c("mean", "market_adjusted")) {
            "Fitting the market model also removes the market from the residuals."
          }
        )
      },
      reference = "Kolari and Pynnonen (2010)"
    ),
    rule("event_induced_variance", "test choice", "event_variance",
      finding = function(ctx) {
        sprintf(
          paste(
            "Standardised CARs vary %.2f times as much as the estimation window implies",
            "(event-induced variance), so tests that take the variance from the estimation",
            "window reject %s of the time at nominal %s."
          ),
          ck_value(ctx, "event_variance"), pct(ck_size(ctx, "event_variance"), 1), nominal(ctx)
        )
      },
      recommendation = function(ctx) recommend_tests(ctx, c("bmp", "kp", "t", "grank")),
      reference = "Boehmer, Musumeci and Poulsen (1991); Kolari and Pynnonen (2011)"
    ),
    rule("autocorrelation", "test choice", "autocorrelation",
      finding = function(ctx) {
        sprintf(
          paste(
            "Estimation-window residuals have lag-1 autocorrelation %.3f, so a %d-day CAR",
            "variance summed from daily variances is off and those tests reject %s of the time",
            "at nominal %s."
          ),
          ck_value(ctx, "autocorrelation"), as.integer(diff(ctx$dg$window) + 1),
          pct(ck_size(ctx, "autocorrelation"), 1), nominal(ctx)
        )
      },
      recommendation = function(ctx) {
        recommend_tests(
          ctx, c("t", "bmp", "grank"),
          paste(
            "They take the CAR variance from the cross-section of events. In",
            "calendar-time portfolio regressions use es_calendar_time(se = \"HAC\")",
            "(Newey-West)."
          )
        )
      },
      reference = "Newey and West (1987); Boehmer, Musumeci and Poulsen (1991)"
    ),
    rule("fat_tails", "test choice", "tails",
      finding = function(ctx) {
        sprintf(
          paste(
            "%ss have excess kurtosis %.1f: with fat tails one outlier moves the mean and the",
            "sample skewness together, so mean-based and skewness-corrected tests are unreliable."
          ),
          meas(ctx), ck_value(ctx, "tails")
        )
      },
      recommendation = function(ctx) recommend_tests(ctx, c("corrado", "grank", "gen_sign", "sign", "cz_sign")),
      reference = "Corrado (1989); Cowan (1992); Kolari and Pynnonen (2011)"
    ),
    rule("skewness", "test choice", "skewness",
      finding = function(ctx) {
        g <- ck_value(ctx, "skewness")
        sprintf(
          "%ss are %s (skewness %.2f), which biases mean-based tests and the plain sign test.",
          meas(ctx), if (g > 0) "right-skewed" else "left-skewed", g
        )
      },
      recommendation = function(ctx) {
        recommend_tests(
          ctx, c(if (!ck_flag(ctx, "tails")) c("skew_adj_t", "hall"), "gen_sign", "grank"),
          "es_bootstrap(fit, method = \"skew_adj\") gives the bootstrapped skewness-adjusted t."
        )
      },
      reference = "Johnson (1978); Cowan (1992); Hall (1992); Lyon, Barber and Tsai (1999)"
    ),
    rule("few_events", "test choice", "sample_size",
      finding = function(ctx) {
        sprintf(
          "Only %d events: tests with a normal reference distribution are approximate.",
          as.integer(ck_value(ctx, "sample_size"))
        )
      },
      recommendation = function(ctx) {
        recommend_tests(ctx, c("permutation", "grank", "t"), "Confirm with es_bootstrap(fit, method = \"wild\").")
      },
      reference = "Romano (1990); Kolari and Pynnonen (2011); Efron and Tibshirani (1993)"
    ),
    rule("few_event_dates", "test choice", "event_dates",
      finding = function(ctx) {
        sprintf(
          "%d distinct event dates: too few clusters for the event-date clustered test.",
          as.integer(ck_value(ctx, "event_dates"))
        )
      },
      recommendation = function(ctx) {
        recommend_tests(
          ctx, c("crs", "date_portfolio", "crude", "kp"),
          "es_bootstrap(fit, method = \"wild\", cluster = \"date\") stays accurate with few clusters."
        )
      },
      reference = "Canay, Romano and Shaikh (2017); Cameron, Gelbach and Miller (2008); Webb (2023)"
    ),
    rule("thin_trading", "robustness", "thin_trading",
      severity = function(ctx) if (thin_model(ctx)) "info" else "warning",
      finding = function(ctx) {
        sprintf(
          "%s of estimation-window returns are zero, which biases OLS betas and residual variances.",
          pct(ck_value(ctx, "thin_trading"), 1)
        )
      },
      recommendation = function(ctx) {
        if (thin_model(ctx)) {
          sprintf(
            paste(
              "The %s already adjusts for non-synchronous trading; screen the thinnest stocks",
              "with es_data(max_zero_returns = ) and check sizes with es_placebo()."
            ),
            ctx$fit$model$label
          )
        } else {
          paste(
            "Re-fit with model = \"scholes_williams\" or \"dimson\", or use trade-to-trade returns",
            "(es_data(trade_to_trade = TRUE) with model = \"trade_to_trade\"); screen the thinnest",
            "stocks with es_data(max_zero_returns = )."
          )
        }
      },
      reference = "Scholes and Williams (1977); Dimson (1979); Maynes and Rumsey (1993)"
    ),
    rule("low_r_squared", "robustness",
      severity = "info",
      when = function(ctx) {
        !is.null(ctx$fit) && any(startsWith(names(ctx$fit$params), "beta_")) && isTRUE(ctx$r2 < 0.10)
      },
      finding = function(ctx) {
        sprintf(
          paste(
            "The %s explains little of the estimation-window return variance: median R-squared",
            "%.3f across events."
          ),
          ctx$fit$model$label, ctx$r2
        )
      },
      recommendation = function(ctx) {
        paste(
          "The variance of abnormal returns falls as the benchmark's R-squared rises: check that the",
          "market index matches the firms' market (es_data(market_by = )), or add factors",
          "(model = \"ff3\" or \"carhart\", or an industry factor with es_linear_model())."
        )
      },
      reference = "MacKinlay (1997); Fama and French (1993)"
    ),
    rule("constant_mean", "robustness",
      severity = "info",
      when = function(ctx) identical(ctx$fit$model$name, "mean"),
      finding = function(ctx) {
        sprintf(
          paste(
            "The constant-mean model leaves market-wide moves in the abnormal returns (median",
            "residual SD %.4f), raising their variance and their correlation across events."
          ),
          stats::median(ctx$fit$params$sigma)
        )
      },
      recommendation = function(ctx) {
        "Use the market model (model = \"market\") unless the estimation window is contaminated by the event."
      },
      reference = "MacKinlay (1997); Brown and Warner (1985)"
    ),
    rule("dropped_events", "robustness",
      severity = "info",
      when = function(ctx) !is.null(ctx$fit) && any(ctx$fit$events$status == "dropped"),
      finding = function(ctx) {
        ev <- ctx$fit$events
        why <- sub(" \\(.*$", "", ev$reason[ev$status == "dropped"])
        sprintf(
          "%d of %d events (%s) were dropped, most often for: %s.", length(why), nrow(ev),
          pct(length(why) / nrow(ev), 0), names(sort(table(why), decreasing = TRUE))[1]
        )
      },
      recommendation = function(ctx) {
        paste(
          "Check that the screens are unrelated to the event (es_attrition() tabulates them): a",
          "sample selected on data availability can bias the CAAR."
        )
      },
      reference = "Kothari and Warner (2007)"
    ),
    rule("bhar", "robustness",
      severity = "info",
      when = function(ctx) identical(ctx$dg$measure, "bhar"),
      finding = function(ctx) {
        sprintf(
          paste(
            "The measure is the BHAR over %s; against a benchmark less volatile than one stock,",
            "BHARs are right-skewed and can be non-zero without any event effect (skewness here",
            "%.2f)."
          ),
          window_label(ctx$dg$window), ck_value(ctx, "skewness")
        )
      },
      recommendation = function(ctx) {
        paste(
          "Test it with skew_adj_t or es_bootstrap(method = \"skew_adj\"); for causal claims prefer",
          "cumulative measures or control-firm counterfactuals (es_att())."
        )
      },
      reference = "Barber and Lyon (1997); Lyon, Barber and Tsai (1999); Goldsmith-Pinkham and Lyu (2025)"
    ),
    rule("check_size", "robustness",
      severity = "info",
      when = function(ctx) any(ctx$dg$checks$flagged),
      finding = function(ctx) {
        sprintf(
          "%d of %d checks are flagged; their thresholds are conventions and the statistics are estimated.",
          sum(ctx$dg$checks$flagged), nrow(ctx$dg$checks)
        )
      },
      recommendation = function(ctx) {
        paste(
          "Measure each test's rejection rate on pseudo-events from your own sample with es_placebo()",
          "before relying on it."
        )
      },
      reference = "Brown and Warner (1985)"
    )
  )
}

#' @export
print.es_advice <- function(x, ...) {
  if (!all(c("id", "category", "severity", "finding", "recommendation", "reference") %in% names(x))) {
    return(NextMethod())
  }
  dg <- attr(x, "diagnose")
  n <- nrow(x)
  cat(sprintf(
    "<es_advice>%s %d rule%s fired\n",
    if (is.null(dg)) {
      ""
    } else {
      sprintf(
        " %s, %s %s, %d events:", dg$model, toupper(dg$measure),
        window_label(dg$window), dg$n
      )
    },
    n, plural(n)
  ))
  if (!n) cat("  Every check passed.\n")
  width <- max(40, 0.9 * getOption("width"))
  wrap <- function(label, s) cat(strwrap(paste(label, s), width = width, indent = 4, exdent = 6), sep = "\n")
  mark <- c(error = "x", warning = "!", info = "i")
  for (i in seq_len(n)) {
    cat(sprintf("%s %s [%s, %s]\n", mark[[x$severity[i]]], x$id[i], x$severity[i], x$category[i]))
    wrap("Finding:", x$finding[i])
    wrap("Advice:", x$recommendation[i])
    wrap("Ref:", x$reference[i])
  }
  it <- attr(x, "interpretation")
  if (!is.null(it)) {
    cat("Interpretation (from `llm`; numbers checked against the diagnostics):\n")
    cat(strwrap(it, width = width, indent = 2, exdent = 2), sep = "\n")
  }
  invisible(x)
}

#' @rdname es_advise
#' @exportS3Method generics::tidy
tidy.es_advice <- function(x, ...) {
  attr(x, "diagnose") <- NULL
  attr(x, "interpretation") <- NULL
  attr(x, "llm") <- NULL
  class(x) <- setdiff(class(x), "es_advice")
  x
}

# Language-model interpretation ----------------------------------------------

interpret_advice <- function(adv, ctx, llm) {
  prompt <- advice_prompt(adv, ctx)
  reply <- tryCatch(llm(prompt), error = function(e) e)
  if (inherits(reply, "error")) {
    es_warn(sprintf("`llm` failed (%s); returning the offline advice only.", conditionMessage(reply)), "llm")
    return(adv)
  }
  if (!is.character(reply) || all(is.na(reply))) {
    es_warn("`llm` did not return a string; returning the offline advice only.", "llm")
    return(adv)
  }
  reply <- paste(reply[!is.na(reply)], collapse = "\n")
  g <- ground_reply(reply, grounding_values(prompt, ctx), event_counts(ctx))
  if (length(g$dropped)) {
    es_warn(sprintf(
      "Dropped %d sentence%s of the `llm` reply whose numbers match no diagnostic value: %s",
      length(g$dropped), plural(length(g$dropped)),
      paste(sprintf("\"%s\"", g$dropped), collapse = " ")
    ), "llm")
  }
  attr(adv, "interpretation") <- if (nzchar(g$text)) g$text
  attr(adv, "llm") <- list(prompt = prompt, reply = reply, dropped = g$dropped)
  adv
}

advice_prompt <- function(adv, ctx) {
  dg <- ctx$dg
  g4 <- function(v) ifelse(is.na(v), "NA", formatC(v, digits = 4, format = "g"))
  ck <- dg$checks
  tt <- ctx$results
  paste(c(
    "You are reviewing the statistical tests of a finance event study.",
    paste(
      "In no more than five sentences of plain prose, tell the researcher what the diagnostics below",
      "mean for the reported results and which tests to rely on."
    ),
    "Quote only numbers that appear below, exactly as written. Do not compute new numbers or invent results.",
    "",
    sprintf(
      "Design: %s; %s over the window %s; events: %d; tests checked at the %s level.", dg$model,
      toupper(dg$measure), window_label(dg$window), dg$n, g4(dg$alpha)
    ),
    if (!is.null(tt)) {
      c(
        "", "Reported tests (test, window: estimate, statistic, p-value):",
        sprintf(
          "- %s, %s: %s, %s, %s", tt$label, tt$window, g4(tt$estimate), g4(tt$statistic),
          g4(test_p(tt))
        )
      )
    },
    "", "Diagnostic checks (check: statistic = value; implied size of a nominal test; status):",
    sprintf(
      "- %s: %s = %s; size %s; %s", ck$check, ck$statistic, g4(ck$value), g4(ck$size),
      ifelse(ck$flagged, "FLAGGED", "ok")
    ),
    "", sprintf(
      "Tests robust to every flagged problem: %s.",
      if (length(dg$recommended)) paste(dg$recommended, collapse = ", ") else "none"
    ),
    "", "Advisor findings:",
    if (nrow(adv)) sprintf("- [%s] %s: %s %s", adv$severity, adv$id, adv$finding, adv$recommendation) else "- none"
  ), collapse = "\n")
}

# Every number the prompt states, plus the unrounded diagnostics behind them.
grounding_values <- function(prompt, ctx) {
  tt <- ctx$results
  v <- c(
    parse_numbers(prompt)$value, ctx$dg$checks$value, ctx$dg$checks$size, ctx$dg$alpha,
    if (!is.null(tt)) {
      unlist(tt[intersect(c(
        "estimate", "statistic", "p_value", "p_adjusted", "median",
        "pct_positive"
      ), names(tt))])
    }
  )
  v[is.finite(v)]
}

event_counts <- function(ctx) {
  fit <- ctx$fit
  c(
    ctx$dg$n, ck_value(ctx, "sample_size"), ck_value(ctx, "event_dates"),
    if (!is.null(fit)) {
      c(
        nrow(fit$events), nrow(fit$params), sum(fit$events$status == "dropped"),
        length(unique(fit$params$firm))
      )
    }
  )
}

# Numeric literals with the tolerance their written precision implies. A
# hyphen after a letter is part of a word ("lag-1"), not a sign.
parse_numbers <- function(text) {
  text <- gsub("\u2212", "-", text, fixed = TRUE)
  re <- "(?<![A-Za-z0-9_.])(?<![A-Za-z]-)-?(?:\\d+(?:\\.\\d+)?|\\.\\d+)(?:[eE][-+]?\\d+)?(?:\\s?%|\\s(?:per ?cent))?"
  lit <- regmatches(text, gregexpr(re, text, perl = TRUE))[[1]]
  pctg <- grepl("%|per", lit)
  core <- trimws(sub("\\s?(%|per ?cent)$", "", lit))
  mant <- sub("[eE].*$", "", core)
  expo <- ifelse(grepl("[eE]", core), suppressWarnings(as.numeric(sub("^.*[eE]", "", core))), 0)
  dec <- ifelse(grepl(".", mant, fixed = TRUE), nchar(sub("^[^.]*\\.", "", mant)), 0)
  scale <- ifelse(pctg, 0.01, 1)
  data.frame(
    literal = lit, value = as.numeric(core) * scale, tol = 0.5 * 10^(expo - dec) * scale,
    integer = !pctg & !grepl(".", mant, fixed = TRUE) & expo == 0,
    stringsAsFactors = FALSE
  )
}

number_grounded <- function(value, tol, integer, values, counts) {
  v <- abs(value)
  if (integer && (v %in% abs(counts) || (v >= 1900 && v <= 2100))) {
    return(TRUE)
  }
  if (any(abs(v - c(0.01, 0.05, 0.10)) < 1e-9)) {
    return(TRUE)
  }
  any(abs(v - abs(values)) <= pmax(tol, 0.01 * abs(values)) + 1e-12)
}

ground_reply <- function(reply, values, counts) {
  sentences <- trimws(unlist(strsplit(trimws(reply), "(?<=[.!?])\\s+", perl = TRUE)))
  sentences <- sentences[nzchar(sentences)]
  ok <- vapply(sentences, function(s) {
    n <- parse_numbers(s)
    if (!nrow(n)) {
      return(TRUE)
    }
    all(mapply(number_grounded, n$value, n$tol, n$integer, MoreArgs = list(values = values, counts = counts)))
  }, NA, USE.NAMES = FALSE)
  list(text = paste(sentences[ok], collapse = " "), dropped = sentences[!ok])
}
