# Value created or destroyed by events, in money

Turns each event's abnormal return into a change in shareholder wealth,
\\\Delta V_i = AR_i \times MV_i\\, the abnormal return over `window`
times the firm's market value just before the window (Malatesta 1983;
Moeller, Schlingemann and Stulz 2004, 2005). Values can be converted
from local currencies into one reporting currency and expressed in
constant prices, then aggregated by group with confidence intervals.

## Usage

``` r
es_value(
  fit,
  window = c(-1L, 1L),
  mcap,
  measure = c("bhar", "car"),
  benchmark = c("model", "market"),
  mcap_day = NULL,
  currency = NULL,
  to = NULL,
  fx = NULL,
  fx_quote = c("local_per_target", "target_per_local"),
  deflator = NULL,
  base_date = NULL,
  by = NULL,
  ci = c("t", "percentile"),
  n_boot = 999L,
  cluster = c("event", "date"),
  level = 0.95,
  trim = 0.05,
  seed = NULL,
  quiet = FALSE
)
```

## Arguments

- fit:

  An `es_fit` object.

- window:

  Test window in event time, inside the event window.

- mcap:

  Market value before the event: the name of a numeric event column, or
  a data frame with columns `firm`, `date` and `mcap` (daily or less
  frequent market values, in the units of `currency`).

- measure:

  `"bhar"` (default) or `"car"`.

- benchmark:

  For `measure = "bhar"`: the model's expected return (`"model"`) or the
  market return (`"market"`).

- mcap_day:

  Event day on which market value is measured. Default `window[1] - 1`.

- currency:

  Currency of the market values: a single code, or the name of an event
  column holding codes. `NULL` leaves values unlabelled.

- to:

  Reporting currency code. `NULL` reports in local currency.

- fx:

  Exchange rates: a single number (one local currency), or a data frame
  with columns `date`, `rate` and, for several currencies, `currency`.

- fx_quote:

  How `fx` rates are quoted: `"local_per_target"` (default) or
  `"target_per_local"`.

- deflator:

  Optional data frame with columns `date` and `index`, a price index for
  the reporting currency.

- base_date:

  Date whose prices values are expressed in. Default the last date of
  `deflator`.

- by:

  Optional event column to summarise by (e.g. good versus bad news). An
  `"All"` group is always included.

- ci:

  Confidence intervals: `"t"` (default) from the clustered standard
  errors, or `"percentile"` bootstrap.

- n_boot:

  Bootstrap draws for `ci = "percentile"`.

- cluster:

  Cluster standard errors and bootstrap resamples by `"event"` (default)
  or event `"date"`, which keeps same-day events together.

- level:

  Confidence level.

- trim:

  Fraction trimmed from each tail for the trimmed mean.

- seed:

  Optional random seed; the global seed is restored afterwards.

- quiet:

  Suppress the message listing events without a value.

## Value

An object of class `es_value` with

- `events`: one row per event: `event_id`, `firm`, `value_date`,
  `mcap_local`, `currency`, `fx_rate` (units of `to` per local unit),
  `price_factor`, `mcap` (reporting units), `abnormal_return` and
  `value`, plus the event columns;

- `summary`: one row per group: `n`, `n_clusters`, `total`, `mean`,
  `median`, `trimmed_mean`, `share_positive`, `top5_share`, `ew_return`,
  `vw_return`, `total_mcap`, with `*_se`, `*_low`, `*_high` for the
  total and the mean;

- `settings`: the choices above, including `unit`.

[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns the
total and mean per group in the long
`term`/`estimate`/`std_error`/`statistic`/`p_value`/`conf_low`/
`conf_high` shape that table packages expect;
[`glance()`](https://generics.r-lib.org/reference/glance.html) returns
`summary`.

## Details

**Timing.** Market value is taken on event day `mcap_day` (default the
day before the window opens), so the event's own price move does not
inflate it. If that day has no row (it falls in the gap between the
estimation and event windows), the latest earlier day is used. When
`mcap` is an event column it is used as given; measure it before the
window yourself.

**Currencies.** `currency` gives the currency of the market values: one
code for all events (`"VND"`) or the name of an event column, so a
multi-country sample can mix currencies. With `to` and `fx`, each value
is converted at the exchange rate on its market-value date (the latest
rate on or before it). Rates are quoted as units of local currency per
unit of `to` (`fx_quote = "local_per_target"`, e.g. 25,000 VND per USD)
or the reverse. Mixed currencies cannot be summed without `to`.

**Constant prices.** With `deflator`, a price index of the reporting
currency (e.g. CPI), each value is multiplied by \\I\_{base} / I_t\\,
where \\t\\ is its market-value date.

**Measures.** The BHAR (default) compounds over the window, so it is the
exact percentage change in wealth beyond the benchmark; the CAR sums
daily abnormal returns (with log returns, \\e^{CAR} - 1\\ is used).

**Inference.** Dollar effects are skewed: a few large firms dominate the
total. The summary reports the total, mean, median, trimmed mean, the
share of gross value from the five largest events, and the equal- and
value-weighted abnormal returns. Standard errors are cross-sectional
(clustered by date with `cluster = "date"`). Confidence intervals are
\\t\_{G-1}\\ intervals from those standard errors, with \\G\\ the number
of clusters, so they agree with the p-values from
[`tidy()`](https://generics.r-lib.org/reference/tidy.html). The
percentile bootstrap (`ci = "percentile"`) undercovers with skewed
values: with 40 events and log-normal market values it misses a zero
total about twice as often as it should.

## References

Kogan, L., Papanikolaou, D., Seru, A., & Stoffman, N. (2017).
Technological innovation, resource allocation, and growth. *Quarterly
Journal of Economics*, 132(2), 665-712.

Malatesta, P. H. (1983). The wealth effect of merger activity and the
objective functions of merging firms. *Journal of Financial Economics*,
11(1-4), 155-181.

Moeller, S. B., Schlingemann, F. P., & Stulz, R. M. (2004). Firm size
and the gains from acquisitions. *Journal of Financial Economics*,
73(2), 201-228.

Moeller, S. B., Schlingemann, F. P., & Stulz, R. M. (2005). Wealth
destruction on a massive scale? A study of acquiring-firm returns in the
recent merger wave. *Journal of Finance*, 60(2), 757-782.

## See also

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
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md),
[`es_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_portfolio.md),
[`es_spillover()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spillover.md),
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md),
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md),
[`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt", quiet = TRUE))
fit$events$mcap <- exp(fit$events$size) * 1e6 # size is log market value
v <- es_value(fit, window = c(-1, 1), mcap = "mcap", currency = "USD")
v
#> <es_value> BHAR(-1,1) x market value on day -2, in USD
#>  group n  total ci              mean  median top5 ew_ar vw_ar
#>  All   40 3.72B [-1.15B, 8.58B] 92.9M 13.8M  73%  1.86% 3.11%
#>   95% t intervals, standard errors clustered by event.
tidy(v)
#> # A tibble: 2 × 11
#>   group term     estimate   std.error statistic p.value conf.low conf.high     n
#>   <chr> <chr>       <dbl>       <dbl>     <dbl>   <dbl>    <dbl>     <dbl> <int>
#> 1 All   total 3716251830. 2403559263.      1.55   0.130  -1.15e9    8.58e9    40
#> 2 All   mean    92906296.   60088982.      1.55   0.130  -2.86e7    2.14e8    40
#> # ℹ 2 more variables: n_clusters <int>, unit <chr>

# Market values in Vietnamese dong, reported in constant US dollars
fx <- data.frame(date = as.Date("2015-01-01"), rate = 25000)
cpi <- data.frame(
  date = as.Date(c("2015-01-01", "2024-01-01")),
  index = c(100, 130)
)
fit$events$mcap_vnd <- fit$events$mcap * 25000
es_value(fit,
  window = c(-1, 1), mcap = "mcap_vnd", currency = "VND",
  to = "USD", fx = fx, deflator = cpi
)
#> <es_value> BHAR(-1,1) x market value on day -2, in USD at 2024-01-01 prices
#>  group n  total ci              mean  median top5 ew_ar vw_ar
#>  All   40 4.83B [-1.49B, 11.2B]  121M 17.9M  73%  1.86% 3.11%
#>   95% t intervals, standard errors clustered by event.
```
