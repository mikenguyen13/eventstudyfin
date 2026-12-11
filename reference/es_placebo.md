# Placebo (pseudo-event) tests: size and power on your own data

Draws random event dates for the same firms, reruns the event study on
these pseudo-events, and records how often each test rejects. With no
injected abnormal return the rejection rate estimates each test's
**size** on your data (it should be close to `alpha`); with
`abnormal > 0` added on the pseudo-event days it estimates **power**.
This is the design of Brown and Warner (1980, 1985), who drew random
securities and dates from CRSP; here the securities are your sample, so
the check reflects your market, period and data quality.

## Usage

``` r
es_placebo(
  x,
  n_sims = 100L,
  abnormal = 0,
  abnormal_window = c(0L, 0L),
  model = "market",
  test = c("t", "bmp", "corrado"),
  window = NULL,
  alternative = "two.sided",
  measure = "car",
  alpha = 0.05,
  exclude = NULL,
  cluster = c("event", "date"),
  seed = NULL
)
```

## Arguments

- x:

  An `es_data` object (calendar layout).

- n_sims:

  Number of placebo samples per abnormal-return level.

- abnormal:

  Abnormal returns to inject (0 = size).

- abnormal_window:

  Relative days receiving the abnormal return (spread evenly).

- model, test, window, alternative, measure:

  Passed to
  [`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
  and
  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).

- alpha:

  Significance level for rejection rates.

- exclude:

  Minimum distance in trading days between a pseudo-event and any actual
  event of the same firm. Default: the event-window length.

- cluster:

  `"event"` (default): one pseudo-date per event. `"date"`: one
  pseudo-date per actual event date, shared by its events.

- seed:

  Optional seed; the global RNG state is restored afterwards.

## Value

An object of class `es_placebo` (also `es_brown_warner`, so
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws power curves): `summary` (rejection rates by `abnormal` and
`test`, with Monte Carlo standard errors), `raw` (one row per sample and
test), `actual` (the
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
result on the real events, with `empirical_p` from the placebo
distribution) and `settings`.

## Details

The placebo distribution also gives an empirical p-value for the actual
result: the share of placebo samples (with `abnormal = 0`) whose
statistic is at least as extreme as the actual one. Pseudo-event dates
are drawn so that the event window and at least `min_estimation` days of
a pre-event estimation window fit in the firm's return history, and are
at least `exclude` trading days from any actual event of the firm.
Events of other samples, such as other announcements in the same study,
are not known here: drop their dates by giving `x` all events, or check
the pseudo-dates the history allows.

**Clustered events.** When events share a date (a market-wide shock, an
index change, a regulation), their abnormal returns are correlated, and
pseudo-events drawn independently per firm lose that correlation, so the
placebo distribution is too narrow and the empirical p-values too small.
With `cluster = "date"`, all events of one actual date move together to
one pseudo-date, drawn from the days that suit every firm of the group,
so each placebo sample keeps the clustering of the real one.

## References

Brown, S. J., & Warner, J. B. (1980). Measuring security price
performance. *Journal of Financial Economics*, 8(3), 205-258.

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

## See also

Other robustness:
[`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md),
[`es_mde()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_mde.md),
[`es_power()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_power.md),
[`es_pseudo_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pseudo_portfolio.md),
[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md),
[`es_sensitivity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sensitivity.md)

## Examples

``` r
# \donttest{
d <- es_data(sim_returns, sim_events,
  market = "mkt",
  estimation_window = c(-120, -11)
)
pl <- es_placebo(d,
  n_sims = 10, abnormal = c(0, 0.01),
  test = c("t", "bmp"), seed = 1
)
pl
#> <es_placebo> 10 placebo samples (same firms, random dates) x 40 events, model `market`, window (-1,1), alpha = 0.05
#> Rejection rates (size at AR=0, power otherwise):
#>  test  AR=0 AR=0.01
#>     t 0.000   0.700
#>   bmp 0.100   0.700
#> Actual events, with empirical p-values from the placebo distribution:
#>  test window statistic p_value empirical_p
#>  t    (-1,1) 2.89      0.006   0.091      
#>  bmp  (-1,1) 3.10      0.004   0.091      
# }
```
