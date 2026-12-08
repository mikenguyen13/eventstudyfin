# Response of market prices to announcement news

Market-wide announcement studies regress the move of an asset over the
announcement window on a measure of the news by OLS, as the `surprise`
regression of
[`es_market_event()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_event.md)
does. That slope is biased when other news lands in the same window or
the news measure is noisy. This function compares announcement windows
with comparable windows without an announcement (control windows) and
estimates the response by one of two methods, each reported next to the
OLS event-study slope.

## Usage

``` r
es_market_response(
  data,
  events,
  outcome,
  surprise,
  date = "date",
  event_date = "event_date",
  method = c("rigobon_sack", "gkw"),
  window = c(0L, 0L),
  control = NULL,
  n_boot = 999L,
  level = 0.95,
  seed = NULL
)
```

## Arguments

- data:

  Date-level data frame with `date`, the outcome column(s) and, for
  `"rigobon_sack"`, the policy indicator.

- events:

  Event dates: a Date vector, or a data frame with `event_date` (and
  `surprise` for `"gkw"`). Events on non-trading dates move to the next
  date in `data`.

- outcome:

  Outcome column(s) of `data`, e.g. index returns or yield changes.

- surprise:

  The news measure: for `"rigobon_sack"` a column of `data` with the
  change of a policy indicator (e.g. a futures rate) on every date; for
  `"gkw"` a column of `events` with the measured surprise (or of `data`,
  summed over each window).

- date, event_date:

  Column names.

- method:

  `"rigobon_sack"` (default) or `"gkw"`.

- window:

  Days `c(start, end)` around each event (and control) date over which
  outcomes and the policy indicator are summed.

- control:

  Control windows: a vector of whole-number offsets in trading days from
  each event date (default for `"rigobon_sack"`: the window just before
  the event window, `-1` for one-day windows), a vector of control
  dates, or `"all"` (default for `"gkw"`): every date whose window does
  not overlap an event window, thinned so control windows do not overlap
  each other. Control windows overlapping an event window are dropped.

- n_boot:

  Bootstrap draws (`"rigobon_sack"`).

- level:

  Confidence level of the intervals.

- seed:

  Seed for the bootstrap (restored afterwards); `NULL` uses the current
  random-number stream.

## Value

An object of class `es_market_response` with

- `estimates`: per outcome, the response by `method` and by OLS on the
  event windows (HC1 errors): `outcome`, `estimator`, `term`
  (`"surprise"`, and `"news"` for the GKW loading \\\gamma\\),
  `estimate`, `std_error`, `statistic`, `p_value`, `conf_low`,
  `conf_high`;

- `diagnostics`: per outcome, the sample sizes and the identification
  checks described above (for `"gkw"` also `log_lik`, `iterations`,
  `converged`);

- `windows`: the date, type (`"event"` or `"control"`) and surprise of
  each window;

- `draws` (`"rigobon_sack"`): per outcome, the bootstrap draws of both
  estimators; `news` (`"gkw"`): per event, `surprise`, `news` and
  `news_sd`.

[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns
`estimates`,
[`glance()`](https://generics.r-lib.org/reference/glance.html)
`diagnostics`.

## Rigobon and Sack (2004)

`method = "rigobon_sack"` identifies the response from the rise in the
variance of policy news on announcement dates. With \\x\\ the change of
the policy indicator (`surprise`, a column of `data` observed on every
date) and \\y\\ the outcome, both summed over `window`, and \\E\\ and
\\C\\ the event and control windows, \$\$\hat\beta =
\frac{\mathrm{Cov}\_E(x, y) - \mathrm{Cov}\_C(x, y)}
{\mathrm{Var}\_E(x) - \mathrm{Var}\_C(x)},\$\$ consistent if the
variance of the policy shock rises on event dates while the variances of
the other shocks (common news, asset-specific noise) and the
coefficients stay the same. It equals the IV regression of \\y\\ on
\\x\\ with separate intercepts for event and control windows and
instrument \\+x\\ on event and \\-x\\ on control windows, each centred
and divided by its number of windows minus one.

Inference follows the paper: the standard error and percentile interval
come from a bootstrap that resamples event and control windows
separately (`n_boot` draws); `p_value` is twice the smaller share of
draws on either side of zero, so it agrees with the interval.
`diagnostics` adds:

- `iv_std_error`: the heteroskedasticity-robust IV standard error.

- `variance_ratio`, `variance_p_value`, `variance_p_boot`: the variance
  of \\x\\ on event over control windows, with the one-sided F test and
  the bootstrap p-value (share of draws without a rise) of the
  identifying condition \\\mathrm{Var}\_E(x) \> \mathrm{Var}\_C(x)\\.

- `effective_f`: robust first-stage F of the IV regression (Montiel Olea
  and Pflueger 2013); below about 10 the instrument is weak, the
  estimate has fat tails and the bootstrap interval is wide.

- `ar_p_value`: Anderson-Rubin test of a zero response, valid however
  weak the identification.

- `difference`, `difference_std_error`, `difference_p_value`: the
  heteroskedasticity-based minus the OLS estimate, bootstrapped from the
  same draws; the counterpart of the paper's test of the event-study
  assumptions.

The paper's baseline control windows are the days just before each
announcement (the default), which share the day-of-week pattern and keep
the two samples equally large; its robustness checks use the five days
before (`control = -(1:5)`).

## Gurkaynak, Kisacikoglu and Wright (2020)

`method = "gkw"` treats the measured surprise (`surprise`, a column of
`events`, zero in control windows) as one part of the news and the rest
as an unobserved factor present only in announcement windows. For the
outcomes \\y_t\\ (a vector) in every event and control window, \$\$y_t =
\mu + \delta d_t + \beta s_t + \gamma d_t f_t + e_t,\$\$ with \\d_t =
1\\ in event windows, \\f_t \sim N(0, 1)\\ the unmeasured news and \\e_t
\sim N(0, \Sigma)\\, \\\Sigma\\ diagonal. \\\beta\\ is identified as in
an OLS event study and the loadings \\\gamma\\ through
heteroskedasticity, both by maximum likelihood (EM algorithm, Dempster,
Laird and Rubin 1977). Standard errors are quasi-maximum likelihood
(sandwich) errors, robust to fat tails; with a surprise from `events`
those of \\\beta\\ are the HC0 OLS errors. `diagnostics` splits the
event-window variance of each outcome into the shares of the measured
surprise, the unmeasured news and noise; `news` holds the posterior mean
of \\f_t\\ for each event (the sign of \\\gamma\\ and \\f_t\\ is set so
the loadings sum to a positive number). By default every window of
`data` that does not overlap an event window is a control window, as in
the paper. A surprise taken from `data` instead enters every window.

## References

Anderson, T. W., & Rubin, H. (1949). Estimation of the parameters of a
single equation in a complete system of stochastic equations. *Annals of
Mathematical Statistics*, 20(1), 46-63.

Dempster, A. P., Laird, N. M., & Rubin, D. B. (1977). Maximum likelihood
from incomplete data via the EM algorithm. *Journal of the Royal
Statistical Society: Series B*, 39(1), 1-38.

Gurkaynak, R. S., Kisacikoglu, B., & Wright, J. H. (2020). Missing
events in event studies: Identifying the effects of partially measured
news surprises. *American Economic Review*, 110(12), 3871-3912.
[doi:10.1257/aer.20181470](https://doi.org/10.1257/aer.20181470)

Montiel Olea, J. L., & Pflueger, C. (2013). A robust test for weak
instruments. *Journal of Business & Economic Statistics*, 31(3),
358-369.

Rigobon, R. (2003). Identification through heteroskedasticity. *Review
of Economics and Statistics*, 85(4), 777-792.

Rigobon, R., & Sack, B. (2004). The impact of monetary policy on asset
prices. *Journal of Monetary Economics*, 51(8), 1553-1575.
[doi:10.1016/j.jmoneco.2004.02.004](https://doi.org/10.1016/j.jmoneco.2004.02.004)

## See also

[`es_market_event()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_event.md)
for announcement-day dummies and the OLS surprise regression.

Other analyses:
[`es_adjustment()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_adjustment.md),
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md),
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md),
[`es_intraday_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_returns.md),
[`es_intraday_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_test.md),
[`es_market_event()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_event.md),
[`es_model_check()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_check.md),
[`es_operating()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_operating.md),
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md),
[`es_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_portfolio.md),
[`es_spillover()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spillover.md),
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md),
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md),
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md),
[`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)

## Examples

``` r
# Policy news is four times as volatile on announcement days; other news
# (z) moves the policy rate and the index every day, biasing OLS.
set.seed(1)
days <- seq(as.Date("2015-01-01"), by = "day", length.out = 1500)
fomc <- days[seq(20, 1500, by = 10)]
on <- days %in% fomc
z <- rnorm(1500, 0, 2)
rate <- z + rnorm(1500, 0, ifelse(on, 3, 1))
mkt <- data.frame(date = days, rate = rate, index = -2 * rate + z + rnorm(1500))
rs <- es_market_response(mkt, fomc, "index", "rate", n_boot = 199, seed = 1)
rs
#> <es_market_response> Rigobon-Sack heteroskedasticity-based, window (0,0)
#>   149 event and 149 control windows
#>   index: response -2.006 (se 0.089, p = 0.010); event-study OLS -1.732 (se 0.032, p = <0.001)
#>     policy variance x2.92 on events (F p = <0.001), effective F 38.6, IV se 0.0958, AR p = <0.001
tidy(rs)
#> # A tibble: 2 × 9
#>   outcome estimator    term     estimate std.error statistic  p.value conf.low
#>   <chr>   <chr>        <chr>       <dbl>     <dbl>     <dbl>    <dbl>    <dbl>
#> 1 index   rigobon_sack surprise    -2.01    0.0890     -22.6 1   e- 2    -2.23
#> 2 index   ols          surprise    -1.73    0.0320     -54.1 6.86e-99    -1.80
#> # ℹ 1 more variable: conf.high <dbl>

# Measured surprise plus unmeasured news in the same release
ev <- data.frame(event_date = fomc, surprise = rnorm(length(fomc)))
f <- rnorm(length(fomc))
y <- matrix(rnorm(1500 * 3), ncol = 3)
y[on, ] <- y[on, ] + ev$surprise %o% c(1, 0.5, 0.2) + f %o% c(2, 1.5, 1)
bonds <- data.frame(date = days, y2 = y[, 1], y5 = y[, 2], y10 = y[, 3])
gkw <- es_market_response(bonds, ev, c("y2", "y5", "y10"), "surprise", method = "gkw")
gkw
#> <es_market_response> GKW measured and unmeasured news (ML), window (0,0)
#>   149 event and 1351 control windows
#>   log-likelihood -6518.54, converged after 16 EM iterations
#>   y2: surprise 0.7607 (se 0.172, p = <0.001); unmeasured news 1.894 (se 0.126, p = <0.001)
#>     event-window variance: surprise 12%, news 69%, noise 19%
#>   y5: surprise 0.5081 (se 0.124, p = <0.001); unmeasured news 1.385 (se 0.12, p = <0.001)
#>     event-window variance: surprise 8%, news 60%, noise 32%
#>   y10: surprise 0.2002 (se 0.115, p = 0.083); unmeasured news 1.012 (se 0.0948, p = <0.001)
#>     event-window variance: surprise 2%, news 50%, noise 48%
glance(gkw)
#> # A tibble: 3 × 11
#>   outcome n_events n_control noise_variance surprise_share news_share
#>   <chr>      <int>     <int>          <dbl>          <dbl>      <dbl>
#> 1 y2           149      1351          0.983         0.116       0.694
#> 2 y5           149      1351          1.01          0.0833      0.600
#> 3 y10          149      1351          0.981         0.0202      0.501
#> # ℹ 5 more variables: noise_share <dbl>, log_lik <dbl>, iterations <int>,
#> #   converged <lgl>, method <chr>
```
