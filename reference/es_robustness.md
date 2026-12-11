# Run the full robustness battery in one call

Reruns an event study under every standard alternative choice and
reports whether the headline result survives each one: other test
statistics, other expected-return models, other event windows, other
estimation windows, bootstrap inference, placebo (pseudo-event)
p-values, the
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
checks and the minimum detectable effect. It is the battery referees ask
for (Brown and Warner 1985; MacKinlay 1997; Kolari and Pynnonen 2010),
assembled from
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md),
[`es_sensitivity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sensitivity.md),
[`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md),
[`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md),
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
and
[`es_mde()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_mde.md)
with the study's own settings.

## Usage

``` r
es_robustness(
  x,
  checks = c("tests", "models", "windows", "estimation", "bootstrap", "placebo",
    "diagnose", "mde"),
  model = "market",
  models = c("mean", "market_adjusted", "market", "scholes_williams", "capm", "ff3",
    "carhart", "ff5"),
  test = NULL,
  window = NULL,
  measure = NULL,
  alpha = 0.05,
  lengths = c(60L, 120L, 240L),
  gaps = c(0L, 10L, 30L),
  n_boot = 999L,
  n_sims = 100L,
  seed = NULL,
  quiet = FALSE
)
```

## Arguments

- x:

  An
  [`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
  result, an `es_data` object or an `es_fit`.

- checks:

  Checks to run, see Details. Default: all.

- model:

  Baseline model when `x` is an `es_data`. Ignored otherwise.

- models:

  Candidate models for the `"models"` check. Those whose roles the data
  lack are left out.

- test:

  Baseline test. Default: the first test of `x`, else `"t"`.

- window:

  Baseline window. Default: the study's window.

- measure:

  `"car"` or `"bhar"`. Default: the study's measure.

- alpha:

  Significance level.

- lengths, gaps:

  Estimation-window lengths and gaps for `"estimation"`, see
  [`es_sensitivity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sensitivity.md).

- n_boot:

  Bootstrap draws.

- n_sims:

  Placebo samples.

- seed:

  Optional seed for the bootstrap and placebo draws. The global RNG
  state is restored afterwards.

- quiet:

  Suppress progress messages? Default `FALSE`.

## Value

An object of class `es_robustness`: `summary` (tibble, one row per
specification: `check`, `spec`, `test`, `window`, `n`, `estimate`,
`statistic`, `p_value`, `same_sign`, `significant`, `recommended`),
`baseline` (its first row), `results` (the object each check returned,
by name), `skipped` (tibble: `check`, `reason`), `study` (the
`event_study`), `alpha` and `measure`.
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns
`summary`,
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws a specification curve, and
[`es_report()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_report.md)
and
[`es_report_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_report.md)
accept it and add the battery to the robustness section.

## Details

**Baseline.** The headline result is the first test of `x` (or `"t"`) on
the study's window, model and measure. Every specification is compared
with it: `same_sign` says whether the estimate keeps the baseline's
sign, `significant` whether it is also significant at `alpha`. A result
that keeps its sign and significance across specifications is robust.
One that flips with the model or window is fragile.

**Checks** (`checks`):

- `"tests"`: the default battery of
  [`es_default_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_default_tests.md)
  for the measure.

- `"models"`: every model in `models` whose factors the data provide, on
  the events that all of them fit.

- `"windows"`: the standard windows of
  [`es_windows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_windows.md)
  that fit inside the event window.

- `"estimation"`: estimation windows of different lengths and gaps
  ([`es_sensitivity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sensitivity.md)).

- `"bootstrap"`: bootstrap-t by event and wild bootstrap clustered by
  event date
  ([`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md)).
  The wild bootstrap needs at least five event dates and is skipped,
  with a note, below that.

- `"placebo"`: empirical p-values from pseudo-events of the same firms
  ([`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md)).
  When events share a date, the events of a date move together to one
  pseudo-date (`cluster = "date"`), so the placebo samples keep the
  cross-correlation of the real one. It refits the study `n_sims` times
  and takes most of the run time, so leave it out of `checks` while
  iterating and run it once at the end.

- `"diagnose"`: the
  [`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
  checks. Tests that a flagged problem invalidates are marked
  `recommended = FALSE` in the summary.

- `"mde"`: the minimum detectable CAR
  ([`es_mde()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_mde.md)),
  for reading a null result.

Checks that need the data (`"models"`, `"estimation"`, `"placebo"`) are
skipped when `x` is an `es_fit`. A check that fails is skipped with its
error message, so one problem never stops the battery. `$skipped` lists
them.

## References

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

Simonsohn, U., Simmons, J. P., & Nelson, L. D. (2020). Specification
curve analysis. *Nature Human Behaviour*, 4(11), 1208-1214.

Webb, M. D. (2023). Reworking wild bootstrap-based inference for
clustered errors. *Canadian Journal of Economics*, 56(3), 839-858.

## See also

Other robustness:
[`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md),
[`es_mde()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_mde.md),
[`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md),
[`es_power()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_power.md),
[`es_pseudo_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pseudo_portfolio.md),
[`es_sensitivity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sensitivity.md)

## Examples

``` r
es <- event_study(sim_returns, sim_events,
  market = "mkt", rf = "rf",
  factors = c(smb = "smb", hml = "hml"), quiet = TRUE
)
rob <- es_robustness(es, checks = c("tests", "models", "windows", "diagnose"))
#> es_robustness(): tests
#> es_robustness(): models
#> es_robustness(): windows
#> es_robustness(): diagnose
rob
#> <es_robustness> baseline CAAR(-1,1) = 0.0186 (market, t test, p = 0.003), 40 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check   specs same_sign significant
#>  tests   7     7/7       7/7        
#>  models  6     6/6       6/6        
#>  windows 5     5/5       3/5        
#>   Diagnostics flag nothing. Tests robust to them: `t`, `crude`, `patell`, `cluster`, `bmp`, `kp`, `adj_patell`, `corrado`, `cz_sign`, `sign` (+18 more)
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
autoplot(rob)

# \donttest{
# everything, then one report with the battery in it
rob <- es_robustness(es, n_boot = 499, n_sims = 50, seed = 1)
#> es_robustness(): tests
#> es_robustness(): models
#> es_robustness(): windows
#> es_robustness(): estimation
#> es_robustness(): bootstrap
#> es_robustness(): placebo
#> es_robustness(): diagnose
#> es_robustness(): mde
if (requireNamespace("knitr", quietly = TRUE)) {
  es_report(rob, file.path(tempdir(), "report.md"))
}
# }
```
