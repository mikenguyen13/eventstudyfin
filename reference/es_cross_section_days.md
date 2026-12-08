# Cross-sectional event regressions tested against placebo days

One event date hits many firms (an election, a law, a policy shock), and
the question is which firms it moved: regress returns on firm
characteristics across firms, \$\$r\_{it} = a_t + b_t' x\_{i,t-1} +
e\_{it},\$\$ on the event day \\\tau\\. Routine news on every day moves
firms with similar characteristics together, so \\b_t\\ varies from day
to day with no event at all, and the event regression's own standard
errors (robust or clustered by industry) ignore that variation: Cohn,
Johnson, Liu and Wardlaw (2026) find size or market-to-book
"significant" at 1% on up to half of all days. Following them, the same
regression is run on each of the \\L\\ placebo days before the event,
and the effect is the event slope net of their mean, \$\$\hat e = \hat
b\_\tau - \frac{1}{L}\sum\_{\ell=1}^{L} \hat b\_{\tau-\ell},\$\$ judged
against the spread of the placebo slopes.

## Usage

``` r
es_cross_section_days(
  returns,
  formula,
  event_date,
  data = NULL,
  firm = "firm",
  date = "date",
  window = c(0L, 0L),
  n_placebo = 199L,
  method = c("ols", "gls"),
  n_pc = 100L,
  cov_days = 200L,
  level = 0.95
)
```

## Arguments

- returns:

  Data frame of daily returns, one row per firm and trading date, with
  any time-varying characteristics.

- formula:

  Model formula with the return column of `returns` on the left and
  characteristics on the right, e.g. `ret ~ size + bm`. Characteristics
  are columns of `returns` (lagged, see Timing) or of `data`; factors
  and transformations work as in
  [`stats::lm()`](https://rdrr.io/r/stats/lm.html) and are evaluated
  within each window's cross-section, so `scale(size)` standardises size
  on each day.

- event_date:

  The event date (a Date or ISO string). A non-trading date moves to the
  next trading date in `returns`.

- data:

  Optional data frame of static firm characteristics, one row per firm,
  with the `firm` column.

- firm, date:

  Column names in `returns` (and `firm` in `data`).

- window:

  Event window `c(start, end)` in trading days relative to the event;
  returns are summed over it. Default `c(0, 0)`.

- n_placebo:

  Number of placebo windows \\L\\. Default 199.

- method:

  `"ols"` (default) or `"gls"`.

- n_pc:

  Principal components \\K\\ in the GLS covariance.

- cov_days:

  Trading days of returns behind each GLS covariance.

- level:

  Confidence level for the intervals.

## Value

An object of class `es_cross_section_days` with `coef` (tibble, one row
per term: `estimate` \\\hat e\\, `event_coef` \\\hat b\_\tau\\,
`placebo_mean`, `std_error` \\s_b\sqrt{1+1/L}\\, `statistic`, `df`,
`p_value` (placebo rank), `p_value_t`, `conf_low`, `conf_high`,
`n_placebo` (windows estimated), `stars`), `placebo` (tibble of placebo
slopes: `offset` in trading days before the event window, `start`,
`end`, `n_firms`, `n_pc`, `term`, `estimate`), `event` (the event
window's `start`, `end`, `n_firms`, `n_pc`), `n` (firms in the event
regression), `event_date` (the trading date used) and the settings.
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns
`coef`; [`glance()`](https://generics.r-lib.org/reference/glance.html),
[`print()`](https://rdrr.io/r/base/print.html), and
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws each slope's placebo distribution against the event.

## Details

**Inference.** The \\p\\-value is the rank of the event among the
placebo days, \$\$p = \frac{1 + \\\\\ell : \|\hat b\_{\tau-\ell} - \bar
b\| \ge \|\hat e\|\\}{L + 1},\$\$ which assumes only that, absent the
event, the event-day slope would be drawn from the same distribution as
the placebo slopes. It keeps its size when daily slopes are fat-tailed,
as they are; choose \\L\\ so that \\(L+1)(1 - \mathrm{level})\\ is whole
(the default 199 suits 1% and 5%). With few placebo windows it rejects
slightly too often, since the event is measured from a mean that
excludes it: in simulations about 6% at the 5% level with \\L = 19\\, 5%
with \\L = 199\\. Intervals invert this test: \\\hat e \pm\\ the
\\r\\-th largest \\\|\hat b\_{\tau-\ell} - \bar b\|\\, \\r = \lfloor
(1 - \mathrm{level})(L+1) \rfloor\\. For comparison, `statistic` is the
time-series \\t = \hat e / (s_b \sqrt{1 + 1/L})\\, with \\s_b\\ the
standard deviation of the placebo slopes, and `p_value_t` its
\\t\_{L-1}\\ \\p\\-value: in effect the portfolio test of Sefcik and
Thompson (1986; the `portfolio` option of
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)),
which over-rejects slightly because the slopes have fat tails.

**Timing.** A characteristic that is a column of `returns` is read as of
the day before each regression window: the firm's latest non-missing
value on an earlier date, so there is no look-ahead. Supply each date's
value as known at its close (that day's log market value, or an annual
item on the dates it becomes public). Static characteristics come from
`data`, one row per firm.

**Windows.** With `window = c(a, b)` the outcome is the sum of each
firm's returns over trading days \\\tau+a\\ to \\\tau+b\\, regressed on
characteristics as of the day before \\\tau+a\\ (the paper's Appendix
A). Placebo windows have the same length and end on each of the \\L\\
trading days before \\\tau+a\\: they overlap each other but not the
event window. A firm enters a window's regression only with a return on
every day of the window and all its characteristics; windows whose
design is rank deficient are skipped (with a warning for placebo
windows).

**GLS.** `method = "gls"` weights every regression, event and placebo,
by \\\hat\Omega_t^{-1}\\, an APT covariance of the firms' daily returns
over the `cov_days` trading days before the window: \\\hat\Omega_t =
BB' + \mathrm{diag}(d)\\, where the columns of \\B\\ are the first \\K\\
principal components scaled by their standard deviations (each firm's
returns demeaned over the period) and \\d\\ holds the residual
variances. \\\hat\Omega_t^{-1}\\ is applied through the Woodbury
identity, \\D^{-1} - D^{-1}B(I + B'D^{-1}B)^{-1} B'D^{-1}\\, so each
window needs one principal-component decomposition and a \\K \times K\\
solve, never an \\N \times N\\ inverse. Multi-day windows use the same
daily covariance: with serially uncorrelated returns the covariance of
window sums is proportional to it, and GLS is unchanged by the scale.
Firms need returns on all `cov_days` days, and firms whose absolute
returns over them sum to less than 0.01 (stale prices) are dropped, as
in the authors' `csestudy` code. \\K\\ is `n_pc` capped at one less than
the number of firms or of `cov_days`; `n_pc = 0` is WLS on return
variances. Because every window goes through the same procedure, the
placebo test stays valid however rough \\\hat\Omega\\ is; a better
\\\hat\Omega\\ buys power (about twice the detection rate of OLS at 5%
in the paper, with gains flattening after about 20 components). The
defaults \\L = 199\\, \\K = 100\\ and 200 covariance days are the
paper's.

## References

Cohn, J. B., Johnson, T. L., Liu, Z., & Wardlaw, M. I. (2026). Past is
prologue: Inference from the cross section of returns around an event.
*Journal of Financial Economics*, 180, 104278.
[doi:10.1016/j.jfineco.2026.104278](https://doi.org/10.1016/j.jfineco.2026.104278)

Giglio, S., & Xiu, D. (2021). Asset pricing with omitted factors.
*Journal of Political Economy*, 129(7), 1947-1990.

Sefcik, S. E., & Thompson, R. (1986). An approach to statistical
inference in cross-sectional models with security abnormal returns as
dependent variable. *Journal of Accounting Research*, 24(2), 316-334.

## See also

Other analyses:
[`es_adjustment()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_adjustment.md),
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md),
[`es_intraday_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_returns.md),
[`es_intraday_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_test.md),
[`es_market_event()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_event.md),
[`es_market_response()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_response.md),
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
# 40 firms; size is a static characteristic from sim_events
cs <- es_cross_section_days(sim_returns, ret ~ size,
  event_date = "2016-06-24",
  data = sim_events, n_placebo = 99
)
cs
#> <es_cross_section_days> ret on 2016-06-24, window (0,0), 25 firms; OLS against 99 placebo windows
#>  term        effect   event    placebo_mean t     p_t   p_placebo sig
#>  (Intercept) -0.02808 -0.02914 -0.00106     -1.11 0.270 0.270        
#>  size        0.00723  0.00751  0.00028      2.44  0.016 0.030     ** 
#>   95% intervals and p_placebo from the placebo slopes; t uses their standard deviation
autoplot(cs)

es_cross_section_days(sim_returns, ret ~ size + true_beta,
  event_date = "2016-06-24", data = sim_events, window = c(0, 2),
  n_placebo = 99, method = "gls", n_pc = 5, cov_days = 100
)
#> <es_cross_section_days> ret on 2016-06-24, window (0,2), 25 firms; GLS (5 PCs, 100 covariance days) against 99 placebo windows
#>  term        effect   event    placebo_mean t     p_t   p_placebo sig
#>  (Intercept) -0.01705 -0.01671 0.00034      -0.54 0.590 0.600        
#>  size        0.00171  0.00225  0.00054      0.42  0.672 0.670        
#>  true_beta   0.00125  -0.00134 -0.00260     0.04  0.967 0.960        
#>   95% intervals and p_placebo from the placebo slopes; t uses their standard deviation
```
