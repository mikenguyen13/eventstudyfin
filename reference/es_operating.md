# Abnormal operating performance

Event study of accounting performance (return on assets, margins, sales
growth, leverage, investment) around an event, against control firms
matched on pre-event performance and industry, the design Barber and
Lyon (1996) found well specified and powerful. Performance is persistent
and mean-reverting, so firms that run into events after unusual years
need controls with similar pre-event levels; industry matching alone is
misspecified.

## Usage

``` r
es_operating(
  data,
  events,
  outcome,
  firm = "firm",
  period = "period",
  event_period = "event_period",
  industry = NULL,
  base = -1L,
  window = c(-3L, 3L),
  tolerance = 0.1,
  exclude_events = TRUE
)
```

## Arguments

- data:

  Data frame with one row per firm and period (fiscal year or quarter),
  with the outcome and industry columns.

- events:

  Data frame with one row per event: `firm` and the event period.

- outcome:

  Column of `data` with the performance measure.

- firm, period:

  Column names of the firm id and the period (a whole number, e.g.
  fiscal year or a running quarter index) in `data`.

- event_period:

  Column of `events` with the event period.

- industry:

  Optional industry column(s) of `data`, finest first.

- base:

  Relative period that defines the match (default -1, the last year
  before the event).

- window:

  Relative periods to report, `c(start, end)`.

- tolerance:

  Proportional matching band on base performance.

- exclude_events:

  If `TRUE`, firms with an event within `window` of the event are not
  used as its controls.

## Value

An object of class `es_operating` with `events` (one row per event and
relative period: `event_id`, `firm`, `rel_period`, `value`, `control`,
`n_controls`, `abnormal`, `abnormal_change`, `match`) and `summary` (per
relative period and measure: `n`, `mean`, `t`, `p_t`, `median`,
`p_wilcoxon`, `share_positive`, `p_sign`).
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns
`summary`;
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
plots the median abnormal value.

## Details

For each event, controls are firms (other than the event firm) with
performance in the `base` period within `tolerance` of the event firm's
(90-110% with the default 0.1), taken from the first of:

1.  the same `industry` value, trying each column of `industry` from the
    finest to the coarsest (e.g. `c("sic2", "sic1")`);

2.  all firms;

3.  the single firm in the finest industry (or overall) with the closest
    base-period performance.

The control value is the median over controls. For relative period
\\k\\, `abnormal` is \\P\_{ik} - \mathrm{med}\_c P\_{ck}\\ and
`abnormal_change` is \\(P\_{ik} - P\_{i,base}) - \mathrm{med}\_c
(P\_{ck} - P\_{c,base})\\. Accounting ratios are skewed, so the summary
reports medians with the Wilcoxon signed-rank test and the sign test
next to the mean and its t test; Barber and Lyon recommend the
nonparametric tests.

## References

Barber, B. M., & Lyon, J. D. (1996). Detecting abnormal operating
performance: The empirical power and specification of test statistics.
*Journal of Financial Economics*, 41(3), 359-399.

Loughran, T., & Ritter, J. R. (1997). The operating performance of firms
conducting seasoned equity offerings. *Journal of Finance*, 52(5),
1823-1850.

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
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md),
[`es_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_portfolio.md),
[`es_spillover()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spillover.md),
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md),
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md),
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md),
[`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)

## Examples

``` r
set.seed(1)
firms <- sprintf("f%02d", 1:60)
acc <- expand.grid(firm = firms, year = 2010:2020, stringsAsFactors = FALSE)
acc$sic2 <- as.integer(factor(acc$firm)) %% 4
acc$roa <- 0.05 + rnorm(nrow(acc), 0, 0.02)
ev <- data.frame(firm = firms[1:15], year = 2015)
hit <- acc$firm %in% ev$firm & acc$year >= 2015
acc$roa[hit] <- acc$roa[hit] - 0.02
op <- es_operating(acc, ev, "roa",
  period = "year", event_period = "year",
  industry = "sic2"
)
op
#> <es_operating> roa, 15 events (0 without base-period data or controls), matched in period -1
#>   Abnormal level by relative period (median, Wilcoxon p; mean, t p):
#>      -3  n=15   median    0.0065 (p 0.712)   mean    0.0003 (p 0.965)
#>      -2  n=15   median   -0.0096 (p 0.244)   mean   -0.0055 (p 0.364)
#>      -1  n=15   median    0.0013 (p 0.182)   mean    0.0003 (p 0.747)
#>      +0  n=15   median   -0.0183 (p 0.057)   mean   -0.0140 (p 0.032)
#>      +1  n=15   median   -0.0300 (p 0.005)   mean   -0.0293 (p 0.001)
#>      +2  n=15   median   -0.0376 (p 0.010)   mean   -0.0250 (p 0.002)
#>      +3  n=15   median   -0.0177 (p 0.268)   mean   -0.0122 (p 0.231)
#>   Matches: closest 1, industry1 11, performance 3
```
