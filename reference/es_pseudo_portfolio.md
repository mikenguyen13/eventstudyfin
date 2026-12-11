# Pseudo-portfolio (Ikenberry) bootstrap for long-run returns

Ikenberry, Lakonishok and Vermaelen (1995) bootstrap: the mean
buy-and-hold abnormal return of the event firms is compared with the
distribution of means of *pseudo-portfolios*, each formed by replacing
every event firm with a randomly drawn matched firm (from `controls`)
over the same dates. Benchmark problems that affect any firm with those
characteristics (new-listing, rebalancing and skewness biases; Barber
and Lyon 1997) appear in the pseudo-portfolios too, so the comparison
removes them.

## Usage

``` r
es_pseudo_portfolio(x, controls, window = NULL, n_sims = 1000L, seed = NULL)
```

## Arguments

- x:

  An `es_data` object (calendar layout) whose `returns` include the
  control firms.

- controls:

  Per-event control pools: a data frame with `event_id` and `firm`, e.g.
  from
  [`es_match_controls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_match_controls.md).

- window:

  Holding window `c(start, end)` in trading days relative to the event,
  inside the event window. Default: the post-event part.

- n_sims:

  Number of pseudo-portfolios.

- seed:

  Seed (restored afterwards).

## Value

An object of class `es_pseudo`: `estimate` (mean event BHAR),
`pseudo_mean`, `adjusted` (estimate minus pseudo mean), `p_value`
(two-sided, from the pseudo distribution), `draws` (pseudo means),
`events` (per-event BHAR and pool size). Methods: print, tidy, glance,
autoplot. BHARs are against the market role (missing days reinvested in
the market).

## References

Ikenberry, D., Lakonishok, J., & Vermaelen, T. (1995). Market
underreaction to open market share repurchases. *Journal of Financial
Economics*, 39(2-3), 181-208.

Barber, B. M., & Lyon, J. D. (1997). Detecting long-run abnormal stock
returns. *Journal of Financial Economics*, 43(3), 341-372.

## See also

Other robustness:
[`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md),
[`es_mde()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_mde.md),
[`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md),
[`es_power()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_power.md),
[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md),
[`es_sensitivity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sensitivity.md)

## Examples

``` r
set.seed(1)
firms <- unique(sim_returns$firm)
chars <- data.frame(firm = firms, size = rnorm(length(firms)))
d <- es_data(sim_returns, sim_events[1:10, ], market = "mkt", event_window = c(-10, 20))
pool <- es_match_controls(d, chars, vars = "size", n = 5)
ps <- es_pseudo_portfolio(d, pool, window = c(0, 20), n_sims = 200, seed = 1)
ps
#> <es_pseudo> Ikenberry pseudo-portfolio bootstrap, BHAR(0,20), 10 events, 200 draws
#>   Mean BHAR 0.0635; pseudo-portfolio mean -0.0074; adjusted 0.0709; p = 0.005
```
