# Advice on test choice and robustness

A rule-based advisor: a small knowledge base of rules fired against the
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
checks and the fitted model. Each fired rule states what was found, with
the number behind it, what to do, and where the advice comes from. It
runs offline and is deterministic. An optional `llm` function adds a
short interpretation in prose whose numbers are checked against the
diagnostics.

## Usage

``` r
es_advise(x, llm = NULL, ...)

# S3 method for class 'es_advice'
tidy(x, ...)
```

## Arguments

- x:

  An
  [`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md),
  [`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
  or
  [`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
  object; for
  [`tidy()`](https://generics.r-lib.org/reference/tidy.html), an
  `es_advice`. Model and sample rules need the fit, so they are skipped
  for an `es_diagnose`.

- llm:

  Optional `function(prompt)` returning a string; see Details.

- ...:

  Passed to
  [`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
  (e.g. `window`, `measure`, `alpha`) unless `x` is an `es_diagnose`.
  For an `event_study` the defaults are its test window and measure.

## Value

An object of class `es_advice`: a tibble of fired rules, most severe
first, with columns `id`, `category` (`"test choice"` or
`"robustness"`), `severity` (`"error"`, `"warning"` or `"info"`),
`check` (the
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
check, `NA` for model and sample rules), `size` (its implied size),
`finding`, `recommendation` and `reference`. The diagnostics are in
`attr(, "diagnose")`.
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns the
plain tibble.

## Details

**Rules.** Diagnostic rules fire exactly when
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
flags their check, so they share its thresholds.

|  |  |  |  |
|----|----|----|----|
| rule | fires when | advice | category |
| `cross_correlation` | `correlation` flagged | KP, clustered, CRS or date-portfolio tests; calendar time | test choice |
| `kp_miscalibrated` | `kp_calibration` flagged | clustered, date-portfolio, crude or BMP tests | test choice |
| `event_induced_variance` | `event_variance` flagged | BMP, KP, t, generalized rank | test choice |
| `autocorrelation` | `autocorrelation` flagged | cross-sectional variance; HAC calendar time | test choice |
| `fat_tails` | `tails` flagged | rank and sign tests | test choice |
| `skewness` | `skewness` flagged | skewness-adjusted and Hall t, generalized sign and rank tests, bootstrap | test choice |
| `few_events` | `sample_size` flagged | permutation, generalized rank, bootstrap | test choice |
| `few_event_dates` | `event_dates` flagged | CRS, date portfolios, wild cluster bootstrap | test choice |
| `thin_trading` | `thin_trading` flagged | Scholes-Williams, Dimson or trade-to-trade models | robustness |
| `low_r_squared` | median R-squared below 0.10 | a richer or better-matched benchmark | robustness |
| `constant_mean` | constant-mean model | the market model | robustness |
| `dropped_events` | any event dropped | check the screens with [`es_attrition()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_attrition.md) | robustness |
| `bhar` | measure is BHAR | skewness-robust tests; cumulative measures for causal claims | robustness |
| `check_size` | any check flagged | measure sizes with [`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md) | robustness |

A rule recommends those of its candidate tests that survive every
flagged problem (`es_diagnose()$recommended`), so it never names a test
that another flagged check invalidates. Where
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
finds the crude dependence adjustment invalid under autocorrelation, the
advice follows it.

**Severity.** A flagged check with an implied size (correlation, KP
calibration, event-induced variance, autocorrelation) is an `"error"`
when it invalidates a reported test (the tests of an
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md),
else the default battery of
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md))
and a `"warning"` otherwise. A flagged rule of thumb (skewness, tails,
few events or event dates) is a `"warning"` when it affects a reported
test and `"info"` otherwise. Thin trading is a `"warning"` unless the
model already adjusts for it. Model and sample rules are `"info"`; the
0.10 R-squared threshold is a convention of this advisor, since
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
does not check model fit.

**Language model.** `llm` is any function that takes a prompt string and
returns a string: eventstudyfin contains no network code, so you choose
the provider and hold the credentials. The prompt holds the design, the
reported tests, the diagnostic checks and the fired rules, and asks for
a short interpretation that uses only those numbers. Every number in
each sentence of the reply must then match a value of the prompt or the
diagnostics, to the precision written or within 1%; event counts, years
and the levels 0.01, 0.05 and 0.10 are exempt. Sentences that fail are
dropped with one warning. If `llm` fails, the offline advice is returned
with a warning. The checked text is in `attr(, "interpretation")`, and
the prompt, raw reply and dropped sentences in `attr(, "llm")`.

## References

Barber, B. M., & Lyon, J. D. (1997). Detecting long-run abnormal stock
returns: The empirical power and specification of test statistics.
*Journal of Financial Economics*, 43(3), 341-372.

Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.

Brown, S. J., & Warner, J. B. (1980). Measuring security price
performance. *Journal of Financial Economics*, 8(3), 205-258.

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Cameron, A. C., Gelbach, J. B., & Miller, D. L. (2008). Bootstrap-based
improvements for inference with clustered errors. *Review of Economics
and Statistics*, 90(3), 414-427.

Corrado, C. J. (1989). A nonparametric test for abnormal security-price
performance in event studies. *Journal of Financial Economics*, 23(2),
385-395.

Cowan, A. R. (1992). Nonparametric event study tests. *Review of
Quantitative Finance and Accounting*, 2(4), 343-358.

Dimson, E. (1979). Risk measurement when shares are subject to
infrequent trading. *Journal of Financial Economics*, 7(2), 197-226.

Efron, B., & Tibshirani, R. J. (1993). *An Introduction to the
Bootstrap*. Chapman & Hall.

Fama, E. F., & French, K. R. (1993). Common risk factors in the returns
on stocks and bonds. *Journal of Financial Economics*, 33(1), 3-56.

Goldsmith-Pinkham, P., & Lyu, T. (2025). Causal inference in financial
event studies. arXiv:2511.15123.

Hall, P. (1992). On the removal of skewness by transformation. *Journal
of the Royal Statistical Society: Series B*, 54(1), 221-228.

Jaffe, J. F. (1974). Special information and insider trading. *Journal
of Business*, 47(3), 410-428.

Johnson, N. J. (1978). Modified t tests and confidence intervals for
asymmetrical populations. *Journal of the American Statistical
Association*, 73(363), 536-544.

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025.

Kolari, J. W., & Pynnonen, S. (2011). Nonparametric rank tests for event
studies. *Journal of Empirical Finance*, 18(5), 953-971.

Kothari, S. P., & Warner, J. B. (2007). Econometrics of event studies.
In B. E. Eckbo (Ed.), *Handbook of Empirical Corporate Finance* (Vol. 1,
pp. 3-36). Elsevier.

Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
165-201.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

Maynes, E., & Rumsey, J. (1993). Conducting event studies with thinly
traded stocks. *Journal of Banking & Finance*, 17(1), 145-157.

Newey, W. K., & West, K. D. (1987). A simple, positive semi-definite,
heteroskedasticity and autocorrelation consistent covariance matrix.
*Econometrica*, 55(3), 703-708.

Romano, J. P. (1990). On the behavior of randomization tests without a
group invariance assumption. *Journal of the American Statistical
Association*, 85(411), 686-692.

Scholes, M., & Williams, J. (1977). Estimating betas from nonsynchronous
data. *Journal of Financial Economics*, 5(3), 309-327.

Webb, M. D. (2023). Reworking wild bootstrap-based inference for
clustered errors. *Canadian Journal of Economics*, 56(3), 839-858.

## See also

[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
for the checks,
[`es_report()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_report.md)
for a report that includes the advice.

Other reporting:
[`es_attrition()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_attrition.md),
[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md),
[`es_export()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_export.md),
[`es_report()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_report.md),
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md),
[`es_windows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_windows.md)

## Examples

``` r
es <- event_study(sim_returns, sim_events[1:12, ], market = "mkt", quiet = TRUE)
adv <- es_advise(es)
adv
#> <es_advice> Market model, CAR (-1,1), 12 events: 3 rules fired
#> ! few_events [warning, test choice]
#>     Finding: Only 12 events: tests with a normal reference distribution
#>       are approximate. Reported tests affected: patell, corrado,
#>       gen_sign.
#>     Advice: Report permutation, grank and t, which survive every
#>       flagged problem: es_test(fit, test = c("permutation", "grank",
#>       "t")). Confirm with es_bootstrap(fit, method = "wild").
#>     Ref: Romano (1990); Kolari and Pynnonen (2011); Efron and
#>       Tibshirani (1993)
#> i few_event_dates [info, test choice]
#>     Finding: 12 distinct event dates: too few clusters for the
#>       event-date clustered test.
#>     Advice: Report crs, crude and kp, which survive every flagged
#>       problem: es_test(fit, test = c("crs", "crude", "kp")).
#>       es_bootstrap(fit, method = "wild", cluster = "date") stays
#>       accurate with few clusters.
#>     Ref: Canay, Romano and Shaikh (2017); Cameron, Gelbach and Miller
#>       (2008); Webb (2023)
#> i check_size [info, robustness]
#>     Finding: 2 of 9 checks are flagged; their thresholds are
#>       conventions and the statistics are estimated.
#>     Advice: Measure each test's rejection rate on pseudo-events from
#>       your own sample with es_placebo() before relying on it.
#>     Ref: Brown and Warner (1985)
tidy(adv)
#> # A tibble: 3 × 8
#>   id              category severity check  size finding recommendation reference
#>   <chr>           <chr>    <chr>    <chr> <dbl> <chr>   <chr>          <chr>    
#> 1 few_events      test ch… warning  samp…    NA Only 1… "Report permu… Romano (…
#> 2 few_event_dates test ch… info     even…    NA 12 dis… "Report crs, … Canay, R…
#> 3 check_size      robustn… info     NA       NA 2 of 9… "Measure each… Brown an…

# Any function(prompt) returning a string can interpret the advice. This
# stand-in quotes one diagnostic number and invents another; the second
# sentence is dropped with a warning.
fake_llm <- function(prompt) {
  n <- regmatches(prompt, regexpr("(?<=events: )[0-9]+", prompt, perl = TRUE))
  paste0("Only ", n, " events, so rank tests are safer. Skewness is 99.")
}
attr(es_advise(es, llm = fake_llm), "interpretation")
#> Warning: Dropped 1 sentence of the `llm` reply whose numbers match no diagnostic value: "Skewness is 99."
#> [1] "Only 12 events, so rank tests are safer."

if (FALSE) { # \dontrun{
# ellmer, with any chat provider it supports
chat <- ellmer::chat_ollama(model = "llama3.2")
es_advise(es, llm = function(prompt) chat$chat(prompt, echo = "none"))

# httr2, with a local Ollama server
ask <- function(prompt) {
  req <- httr2::request("http://localhost:11434/api/generate")
  req <- httr2::req_body_json(req, list(model = "llama3.2", prompt = prompt, stream = FALSE))
  httr2::resp_body_json(httr2::req_perform(req))$response
}
es_advise(es, llm = ask)
} # }
```
