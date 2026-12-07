# Characteristic-based benchmark returns

Long-horizon abnormal returns against the characteristic-based benchmark
of Bessembinder, Cooper and Zhang (2019). `es_char_benchmark()`
estimates the expected return of every firm and month of a monthly
panel. `es_model_char()` is the same benchmark as an expected-return
model for
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md),
so
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) and
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
work on the result.

## Usage

``` r
es_char_benchmark(
  data,
  vars,
  firm = "firm",
  date = "date",
  ret = "ret",
  width = 120L,
  min_months = width,
  winsorize = 0.01,
  standardize = TRUE,
  lag = 1L,
  impute = TRUE,
  return_type = c("simple", "log")
)

es_model_char(
  chars,
  vars,
  n_match = NULL,
  width = 120L,
  min_months = width,
  winsorize = 0.01,
  standardize = TRUE,
  lag = 1L,
  impute = TRUE
)
```

## Arguments

- data:

  Firm-month panel with the `firm`, `date` and `ret` columns and the
  characteristic columns `vars`, one row per firm and month.

- vars:

  Characteristic columns.

- firm, date, ret:

  Column names of the firm identifier, the date (any day of the month)
  and the simple monthly return.

- width:

  Months over which the monthly intercepts and slopes are averaged.
  Default 120.

- min_months:

  Fewest monthly regressions within `width` for a benchmark. Default
  `width`, as in the paper.

- winsorize:

  Tail proportion(s) at which characteristics are winsorized each month:
  one number for both tails or `c(lower, upper)`; `NULL` for none.
  Default 0.01 (1st and 99th percentiles).

- standardize:

  Scale characteristics each month to mean zero and unit variance?
  Default `TRUE`, as in the paper; see "Standardizing characteristics".

- lag:

  Months between the characteristics and the return they predict.
  Default 1: characteristics dated month \\t-1\\ predict the return of
  month \\t\\. Use 0 if the characteristic columns are already lagged.

- impute:

  When predicting, set a missing characteristic to its cross-sectional
  mean that month? Default `TRUE`, as in the paper. Regressions always
  use firms with every characteristic.

- return_type:

  `"simple"` (default) or `"log"`: the scale of returns and expected
  returns. `es_model_char()` uses the scale of
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).

- chars:

  For `es_model_char()`: data frame with columns `firm`, `date` and the
  `vars`, the characteristics observed in month `date`. Firms and months
  are matched to the returns of
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).

- n_match:

  For `es_model_char()`: `NULL` (default) benchmarks each event firm
  against its own expected return; a number benchmarks it against the
  mean return of that many firms with the closest expected return each
  month (see "Matched firms").

## Value

`es_char_benchmark()`: an object of class `es_char_benchmark`, a list
with

- expected:

  tibble with one row per row of `data`: `firm`, `date`, `ret` (on the
  `return_type` scale) and `expected`.

- coef:

  tibble with one row per month: `date`, `n_firms` and the month's
  cross-sectional `intercept` and slopes (`NA` if skipped).

- rolling:

  tibble with one row per month: `date`, `n_months` (the regressions
  averaged) and the averaged `intercept` and slopes that give that
  month's expected returns.

- spec:

  the settings.

[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns the
time-series mean of the monthly intercept and slopes with Fama-MacBeth
standard errors.

`es_model_char()`: an `es_model` object for
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md).

## Method

Each month \\t\\, the returns of all stocks are regressed on their
characteristics at the end of month \\t-1\\, with an intercept. The
intercept and slopes are averaged over months \\t - \\ `width` to
\\t-1\\, and the expected return is \$\$E\[R\_{it}\] = \bar b\_{0t} +
\bar b_t' X\_{i,t-1},\$\$ which uses only information available before
month \\t\\. Each month, characteristics are winsorized at the
`winsorize` tails and, with `standardize = TRUE`, scaled to mean zero
and unit variance; the tail percentiles, mean and standard deviation
come from the firms with every characteristic that month. Regressions
use those firms. When predicting, a missing characteristic is set to its
cross-sectional mean (`impute = TRUE`); a firm-month without any
characteristic has no benchmark. Months with no more firms than
coefficients are skipped.

Bessembinder, Cooper and Zhang (2019) use five characteristics (their
C5): log market capitalisation, log book-to-market, the return over
months \\t-12\\ to \\t-2\\, return on assets and asset growth, each
winsorized at 1% and 99% and standardized monthly, with slopes averaged
over 120 months. Build these columns yourself; the functions take any
characteristics.

Abnormal returns are actual minus expected returns on one scale
(`return_type`, or the scale of
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)):
log returns against expected log returns, the scale implicit in
buy-and-hold returns, or simple returns against expected simple returns,
the scale of calendar-time portfolios. Bessembinder, Cooper and Zhang
(2019) show that the two can disagree when event firms are more or less
volatile than other stocks, and that comparing one scale with the other
produces spurious abnormal returns.

## Matched firms

With `n_match`, the benchmark of an event firm in month \\t\\ is the
mean return of the `n_match` firms whose expected return that month is
closest to its own (Bessembinder, Cooper and Zhang use 1 and 10). Firms
are re-matched every month. Candidates are the firms of `returns` with a
return and an expected return that month, except the event firm and any
firm with an event of its own between the start of this event's
estimation window and the end of its event window. If fewer than
`n_match` candidates remain, the benchmark averages those there are.
Unexpected returns common to event and matched firms cancel, which
tightens the standard errors.

## Long-run tests

Bessembinder, Cooper and Zhang (2019) test the mean monthly abnormal
return over the 36 or 60 months after the event, in two ways, both in
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md):
`test = "pooled"` weights every event-month equally, with standard
errors clustered by calendar month (Petersen 2009);
`test = "fama_macbeth"` averages the abnormal returns of event firms
within each calendar month and weights months equally (Fama and MacBeth
1973). Their `estimate` is the mean monthly abnormal return. Holding
period measures come from
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
(the sum of monthly abnormal returns) and
[`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
(\\\prod_t (1+R\_{it}) - \prod_t (1+E\[R\_{it}\])\\). The
cross-sectional tests of
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
apply to them too, but treat events as independent; when events cluster
in calendar time, prefer the two tests above or
[`es_calendar_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_calendar_time.md).

## Data for es_model_char()

[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
must use the calendar layout with monthly returns of all stocks, event
firms and others, since every stock enters the monthly regressions;
event and estimation windows then count months. Nothing is estimated per
event: the estimation window only gives each event's residual standard
deviation for the standardised tests (Patell, BMP, KP), so lower
`min_estimation` from its daily default. The fitted benchmark is kept in
`fit$model$benchmark`.

## Standardizing characteristics

Within a month, standardizing is an affine map, so each monthly
regression fits the same values either way. The choice matters through
the average across months: standardized slopes are premia per
cross-sectional standard deviation of a characteristic, raw slopes
premia per unit. Bessembinder, Cooper and Zhang (2019) standardize so
that slopes are comparable across characteristics and months. Kolari,
Pynnonen and Tuncez (2022) argue, for the same normalisation in
Bessembinder and Zhang (2013), that when returns are linear in the raw
characteristics the monthly transformation distorts the slopes and
inflates standard errors, so that economically large abnormal returns
can look insignificant. Bessembinder and Zhang (2022) reply that
characteristics are heavily skewed, so the true relation is unlikely to
be linear in raw values. The two settings agree when the cross-sectional
mean and dispersion of each characteristic are stable over time and
differ when they drift (firm size, for one, grows over decades), so
reporting both (`standardize = FALSE` keeps winsorized raw values) is a
cheap robustness check.

## Deviations from the paper

The paper's characteristic data start ten years before its first event,
so every benchmark averages a full 120 months; `min_months` below
`width` lets shorter histories through. The paper truncates a firm's
post-event window at delisting or at its next event of the same type;
here missing months follow `max_missing_event` and overlapping events
are flagged by
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).
The per-event residual standard deviation (for standardised tests) is an
addition; the paper's tests do not use it. Imputing missing
characteristics follows the paper's working-paper version (Bessembinder,
Cooper and Zhang 2015, footnote 8).

## References

Bessembinder, H., Cooper, M. J., & Zhang, F. (2015).
Characteristic-based expected returns and corporate events. Working
paper, University of Utah.

Bessembinder, H., Cooper, M. J., & Zhang, F. (2019).
Characteristic-based benchmark returns and corporate events. *Review of
Financial Studies*, 32(1), 75-125.
[doi:10.1093/rfs/hhy037](https://doi.org/10.1093/rfs/hhy037)

Bessembinder, H., & Zhang, F. (2013). Firm characteristics and long-run
stock returns after corporate events. *Journal of Financial Economics*,
109(1), 83-102.
[doi:10.1016/j.jfineco.2013.02.009](https://doi.org/10.1016/j.jfineco.2013.02.009)

Bessembinder, H., & Zhang, F. (2022). Long run stock returns after
corporate events revisited. *Critical Finance Review*, 11(1), 169-183.
[doi:10.1561/104.00000070](https://doi.org/10.1561/104.00000070)

Fama, E. F., & MacBeth, J. D. (1973). Risk, return, and equilibrium:
Empirical tests. *Journal of Political Economy*, 81(3), 607-636.

Kolari, J. W., Pynnonen, S., & Tuncez, A. M. (2022). On long-run stock
returns after corporate events. *Critical Finance Review*, 11(1),
117-167.
[doi:10.1561/104.00000049](https://doi.org/10.1561/104.00000049)

Petersen, M. A. (2009). Estimating standard errors in finance panel data
sets: Comparing approaches. *Review of Financial Studies*, 22(1),
435-480.

## See also

[`es_calendar_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_calendar_time.md),
[`es_match_controls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_match_controls.md),
[`es_pseudo_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pseudo_portfolio.md)
for other long-horizon designs.

Other models:
[`es_beta_path()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_beta_path.md),
[`es_control_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md),
[`es_factor_roles()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factor_roles.md),
[`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md),
[`es_list_models()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_models.md),
[`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md),
[`es_model_world()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_world.md),
[`es_model_zoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_zoo.md),
[`es_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md),
[`es_models_extra`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md),
[`es_models_tv`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_tv.md)

## Examples

``` r
# 120 firms over 72 months; returns load on last month's characteristics
set.seed(1)
n <- 120
months <- seq(as.Date("2010-02-01"), by = "month", length.out = 72) - 1
panel <- expand.grid(firm = sprintf("F%03d", 1:n), date = months, stringsAsFactors = FALSE)
panel$size <- rnorm(nrow(panel))
panel$bm <- rnorm(nrow(panel))
last_month <- function(v) c(rep(NA, n), head(v, -n))
panel$ret <- 0.01 - 0.004 * last_month(panel$size) + 0.006 * last_month(panel$bm) +
  rep(rnorm(72, 0, 0.04), each = n) + rnorm(nrow(panel), 0, 0.08)

bench <- es_char_benchmark(panel, vars = c("size", "bm"), width = 36, min_months = 24)
bench
#> <es_char_benchmark> 2 characteristics (standardized), simple returns
#>   71 monthly regressions; slopes averaged over 36 months (min 24); characteristics lagged 1 month
#>   Expected returns for 5640 of 8640 firm-months
tidy(bench)
#> # A tibble: 3 × 7
#>   term      estimate std.error statistic    df  p.value n_months
#>   <chr>        <dbl>     <dbl>     <dbl> <dbl>    <dbl>    <int>
#> 1 intercept  0.00958  0.00571       1.68    70 9.78e- 2       71
#> 2 size      -0.00358  0.000791     -4.53    70 2.38e- 5       71
#> 3 bm         0.00701  0.000753      9.31    70 7.22e-14       71

# 40 events without any effect, 12 months after each
events <- data.frame(
  firm = sample(unique(panel$firm), 40),
  event_date = sample(months[40:55], 40, TRUE)
)
d <- es_data(panel[c("firm", "date", "ret")], events,
  estimation_window = c(-12, -1), event_window = c(0, 12), min_estimation = 10, quiet = TRUE
)
fit <- es_fit(d, model = es_model_char(panel, vars = c("size", "bm"), width = 36, min_months = 24))
es_test(fit, test = c("pooled", "fama_macbeth", "t"), window = c(1, 12))
#> # A tibble: 3 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 pool… (1,12)    40 -0.00651    -0.652   0.520 ""    Pool… car                1
#> 2 fama… (1,12)    40 -0.00824    -0.826   0.416 ""    Fama… car                1
#> 3 t     (1,12)    40 -0.0781     -1.30    0.202 ""    Cros… car                1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
head(es_bhar(fit, window = c(1, 12)))
#> # A tibble: 6 × 8
#>   event_id    firm  window_start window_end n_days     bhr benchmark_bhr    bhar
#>   <chr>       <chr>        <int>      <int>  <int>   <dbl>         <dbl>   <dbl>
#> 1 F090_2014-… F090             1         12     12  0.173          0.246 -0.0728
#> 2 F001_2014-… F001             1         12     12 -0.349          0.212 -0.561 
#> 3 F022_2013-… F022             1         12     12 -0.178          0.167 -0.345 
#> 4 F015_2013-… F015             1         12     12  0.768          0.254  0.514 
#> 5 F017_2013-… F017             1         12     12  0.0336         0.169 -0.135 
#> 6 F071_2013-… F071             1         12     12  0.450          0.212  0.238 

# benchmark: the ten firms with the closest expected return each month
fit10 <- es_fit(d, model = es_model_char(panel,
  vars = c("size", "bm"), n_match = 10, width = 36, min_months = 24
))
es_test(fit10, test = c("pooled", "fama_macbeth"), window = c(1, 12))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 pool… (1,12)    40 -3.43e-3    -0.829   0.415 ""    Pool… car                1
#> 2 fama… (1,12)    40 -8.29e-4    -0.160   0.874 ""    Fama… car                1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
