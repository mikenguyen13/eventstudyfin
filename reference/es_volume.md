# Abnormal trading volume

Runs the event-study pipeline on trading volume instead of returns.
Volume is measured as log turnover, \\v\_{it} = \log(TO\_{it} + c)\\,
where \\TO\\ is share turnover (shares traded over shares outstanding)
and the small constant \\c\\ (default 0.000255) keeps zero-volume days
finite. The log makes daily volume close to normal, so standard
event-study tests are well specified (Ajinkya and Jain 1989; Campbell
and Wasley 1996).

## Usage

``` r
es_volume(
  x,
  model = c("mean", "market"),
  constant = 0.000255,
  market_volume = NULL,
  quiet = FALSE
)
```

## Arguments

- x:

  An `es_data` object built with `volume =` (turnover column).

- model:

  `"mean"` (default) or `"market"`.

- constant:

  Constant \\c\\ added before taking logs.

- market_volume:

  Optional numeric vector of market turnover, one value per date of
  `x$market`; `NULL` (default) uses the cross-sectional average of
  demeaned log turnover.

- quiet:

  Suppress the message about dropped events.

## Value

An `es_fit` for abnormal log turnover, with `spec$outcome = "volume"`.

## Details

Expected (normal) volume comes from the estimation window, as for
returns:

- `model = "mean"`: mean-adjusted, \\AV\_{it} = v\_{it} - \bar v_i\\;

- `model = "market"`: market model in volume, \\v\_{it} = \alpha_i +
  \beta_i v\_{mt} + \varepsilon\_{it}\\, where \\v\_{mt}\\ is the
  equal-weighted average across all firms in the data on date \\t\\ of
  log turnover in deviation from each firm's mean, or the log of a
  series you supply as `market_volume`. It needs calendar dates: in the
  event-time layout every event shares relative day 0, so an index built
  from the events would absorb the event effect.

The result is an ordinary `es_fit`, so
[`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md),
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md)
and
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
all work: the "abnormal returns" are abnormal log turnover and the "CAR"
is cumulative abnormal log volume. Buy-and-hold measures do not apply.

## References

Ajinkya, B. B., & Jain, P. C. (1989). The behavior of daily stock market
trading volume. *Journal of Accounting and Economics*, 11(4), 331-359.

Campbell, C. J., & Wasley, C. E. (1996). Measuring abnormal daily
trading volume for samples of NYSE/ASE and NASDAQ securities using
parametric and nonparametric test statistics. *Review of Quantitative
Finance and Accounting*, 6(3), 309-326.

Landsman, W. R., & Maydew, E. L. (2002). Has the information content of
quarterly earnings announcements declined in the past three decades?
*Journal of Accounting Research*, 40(3), 797-808.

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
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md),
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md)

## Examples

``` r
sim <- es_simulate(
  n_events = 30, abnormal = 0.02, volume = TRUE,
  abnormal_volume = 0.8, seed = 1
)
d <- es_data(sim$returns, sim$events, market = "mkt", volume = "turnover")
av <- es_volume(d, model = "market")
es_test(av, test = c("t", "bmp", "corrado"), window = list(c(0, 0), c(-1, 1)))
#> # A tibble: 6 × 16
#>   test    window     n estimate statistic  p_value stars label           measure
#>   <chr>   <chr>  <int>    <dbl>     <dbl>    <dbl> <chr> <chr>           <chr>  
#> 1 t       (0,0)     30    0.721     12.6  2.66e-13 ***   Cross-sectiona… car    
#> 2 bmp     (0,0)     30    0.721     12.9  1.52e-13 ***   Boehmer-Musume… car    
#> 3 corrado (0,0)     30    0.721      7.54 4.61e-14 ***   Corrado rank    car    
#> 4 t       (-1,1)    30    0.764      6.99 1.10e- 7 ***   Cross-sectiona… car    
#> 5 bmp     (-1,1)    30    0.764      6.95 1.22e- 7 ***   Boehmer-Musume… car    
#> 6 corrado (-1,1)    30    0.764      4.60 4.28e- 6 ***   Corrado rank    car    
#> # ℹ 7 more variables: window_start <int>, window_end <int>, df <dbl>,
#> #   distribution <chr>, alternative <chr>, median <dbl>, pct_positive <dbl>
```
