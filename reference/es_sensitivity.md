# Sensitivity to the estimation window

Re-runs the study with estimation windows of different lengths and
different gaps before the event window, and stacks the results with
[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md).
Short windows give noisy normal-return estimates; long ones risk
parameter drift; a gap keeps pre-event leakage out of the benchmark
(MacKinlay 1997; Brown and Warner 1985). A result that moves with these
choices is fragile.

## Usage

``` r
es_sensitivity(
  x,
  lengths = c(60L, 120L, 240L),
  gaps = c(0L, 10L, 30L),
  model = "market",
  test = c("t", "bmp"),
  windows = NULL,
  measure = "car",
  common_events = TRUE,
  ...
)
```

## Arguments

- x:

  An `es_data` object (calendar layout).

- lengths:

  Estimation-window lengths in trading days.

- gaps:

  Gaps in trading days between the estimation and event windows.

- model, test, windows, measure:

  Passed to
  [`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md).

- common_events:

  Evaluate every specification on the same events? Default `TRUE`.

- ...:

  Further arguments for
  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).

## Value

An
[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md)
object whose `model` column names the specification, e.g.
`"L=120, gap=10"`.

## Details

The estimation window for length \\L\\ and gap \\g\\ ends \\g\\ trading
days before the event window starts:
`c(event_window[1] - g - L, event_window[1] - g - 1)`. `min_estimation`
becomes the smaller of its current value and 80% of \\L\\.

## References

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

## See also

Other robustness:
[`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md),
[`es_mde()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_mde.md),
[`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md),
[`es_power()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_power.md),
[`es_pseudo_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pseudo_portfolio.md),
[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)

## Examples

``` r
d <- es_data(sim_returns, sim_events, market = "mkt")
s <- es_sensitivity(d,
  lengths = c(100, 200), gaps = c(0, 20),
  test = c("t", "bmp"), windows = list(c(-1, 1))
)
es_table(s)
#>  Model         Window N  CAAR (%) Median (%) % positive t       BMP t  
#>  L=100, gap=0  (-1,1) 40 1.748    1.391      70.0       2.89*** 3.03***
#>  L=200, gap=0  (-1,1) 40 1.793    1.554      70.0       3.05*** 3.40***
#>  L=100, gap=20 (-1,1) 40 1.735    1.575      70.0       2.87*** 3.15***
#>  L=200, gap=20 (-1,1) 40 1.782    1.560      72.5       3.06*** 3.41***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided). 
```
