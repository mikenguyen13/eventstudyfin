# Abnormal outcomes: event studies of any firm-level variable

Runs the event-study pipeline on any numeric outcome observed per firm
and trading day (or per period) instead of returns: bid-ask spreads,
illiquidity, order imbalance, number of trades, short interest, fund or
foreign-investor flows, implied volatility, CDS or bond yield spreads,
analyst coverage, search volume, ownership breadth and so on. Normal
levels come from the estimation window, exactly as for returns, and the
result is an ordinary `es_fit`:
[`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md),
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md)
and
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
all work, with "abnormal return" read as "abnormal outcome".

## Usage

``` r
es_outcome(
  x,
  outcome,
  data = NULL,
  firm = "firm",
  date = "date",
  transform = c("none", "log", "asinh", "diff"),
  constant = 0,
  model = c("mean", "market", "market_adjusted", "zero"),
  market = NULL,
  label = outcome,
  quiet = FALSE
)
```

## Arguments

- x:

  An `es_data` object; its events, windows and calendar are used.

- outcome:

  Column of `data` holding the outcome.

- data:

  Data frame with the outcome: one row per firm and date (columns
  `firm`, `date`), or per event and relative day (columns `event_id`,
  `event_time`). `NULL` (default) uses the firm data stored in `x`
  (calendar layout: `ret` and `volume`), or `x$panel` in the event-time
  layout.

- firm, date:

  Column names in `data`.

- transform:

  `"none"`, `"log"`, `"asinh"`, `"diff"` or a function.

- constant:

  Constant \\c\\ added before the log.

- model:

  `"mean"`, `"market"`, `"market_adjusted"`, `"zero"` or an `es_model`.

- market:

  Market-wide series for `"market"`/`"market_adjusted"`: a column of
  `data` with one value per date, a numeric vector with one value per
  date of `x$market`, or `NULL` for the cross-sectional mean.

- label:

  Name of the outcome in labels and `spec$outcome`.

- quiet:

  Suppress messages about dropped events and missing values.

## Value

An `es_fit` for the abnormal (transformed) outcome, with `spec$outcome`
set to `label`. Buy-and-hold and money measures
([`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md))
refuse it.

## Transform

Outcomes other than returns are rarely close to normal, so the transform
matters more than the test (Ajinkya and Jain 1989; Campbell and Wasley
1996):

- `"none"`: the level, for outcomes that are already roughly symmetric
  (order imbalance in \\\[-1, 1\]\\, net flows scaled by size).

- `"log"`: \\\log(v + c)\\ for positive, right-skewed outcomes (spreads,
  Amihud illiquidity, volume, trade counts, implied volatility, search
  volume). Abnormal values are then approximately percentage deviations
  from normal. Set `constant` when zeros occur.

- `"asinh"`: \\\sinh^{-1}(v)\\, log-like for large \\\|v\|\\ but defined
  at zero and for negative values (net flows in money).

- `"diff"`: the change from the previous observation of the same firm,
  for persistent levels where the event moves the level once (CDS and
  yield spreads, short interest, ownership; Hull, Predescu and White
  2004).

- any function of one numeric vector.

Values that are not finite after the transform are treated as missing,
with a message, so the minimum-data rules of
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
apply.

## Normal model

- `"mean"` (default): the estimation-window mean of the transformed
  outcome.

- `"market"`: a regression on a market-wide series of the same outcome,
  \\v\_{it} = \alpha_i + \beta_i v\_{mt} + \varepsilon\_{it}\\. The
  series is `market` (a date-level column of `data`, e.g. a CDS index or
  the market-wide spread, transformed like the outcome) or, when
  `market = NULL`, the equal-weighted mean across all firms in `data` of
  the transformed outcome in deviation from each firm's mean. Calendar
  dates only: in event time every event shares day 0, so an index built
  from the events would remove the event effect itself.

- `"market_adjusted"`: \\v\_{it} - v\_{mt}\\, the index-adjusted change
  used for CDS spreads (Norden and Weber 2004).

- `"zero"`: normal value zero, for outcomes that are deviations already
  (imbalances, flows, surprises). Its \\\sigma_i\\ is the root mean
  square of the estimation-window values.

- an `es_model` object, fitted with the outcome in place of `ret`.

## Low-frequency outcomes

Event time counts the dates of `x`'s calendar. For monthly, quarterly or
annual outcomes (fund flows, institutional ownership, analyst coverage)
build `x` from a table on that frequency: pass any numeric column as
`ret` (e.g. a column of zeros), the outcome dates as `calendar`, and
windows in periods, then call `es_outcome()` with the outcome table.
Accounting performance has its own matched-firm design in
[`es_operating()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_operating.md).

## References

Ajinkya, B. B., & Jain, P. C. (1989). The behavior of daily stock market
trading volume. *Journal of Accounting and Economics*, 11(4), 331-359.

Campbell, C. J., & Wasley, C. E. (1996). Measuring abnormal daily
trading volume for samples of NYSE/ASE and NASDAQ securities using
parametric and nonparametric test statistics. *Review of Quantitative
Finance and Accounting*, 6(3), 309-326.

Hull, J., Predescu, M., & White, A. (2004). The relationship between
credit default swap spreads, bond yields, and credit rating
announcements. *Journal of Banking & Finance*, 28(11), 2789-2811.

Norden, L., & Weber, M. (2004). Informational efficiency of credit
default swap and stock markets: The impact of credit rating
announcements. *Journal of Banking & Finance*, 28(11), 2813-2843.

## See also

[`es_liquidity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_liquidity.md),
[`es_microstructure()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_microstructure.md),
[`es_flows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_flows.md),
[`es_consensus()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_consensus.md)
to build outcomes;
[`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)
for turnover.

Other analyses:
[`es_adjustment()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_adjustment.md),
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md),
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md),
[`es_intraday_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_returns.md),
[`es_intraday_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_test.md),
[`es_market_event()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_event.md),
[`es_market_response()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_response.md),
[`es_model_check()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_check.md),
[`es_operating()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_operating.md),
[`es_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_portfolio.md),
[`es_spillover()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spillover.md),
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md),
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md),
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md),
[`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)

## Examples

``` r
sim <- es_simulate(n_events = 30, volume = TRUE, abnormal_volume = 0.8, seed = 1)
d <- es_data(sim$returns, sim$events, market = "mkt")
# any firm-date column works; here the simulated turnover
ao <- es_outcome(d, "turnover",
  data = sim$returns, transform = "log",
  constant = 1e-4, model = "market"
)
es_test(ao, test = c("t", "corrado"), window = c(0, 1))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (0,1)     30    0.723      7.93 9.60e-9 ***   Cros… car                0
#> 2 corr… (0,1)     30    0.723      4.87 1.14e-6 ***   Corr… car                0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
