# Brown-Warner style size and power simulation

Repeats the experiment of Brown and Warner (1985): draw samples of
events from
[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md),
inject an abnormal return of each size in `abnormal`, run
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
and
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
and record how often each test rejects. With `abnormal = 0` the
rejection rate estimates the test's **size** (it should be close to
`alpha`); with `abnormal > 0` it estimates **power**. Monte Carlo
standard errors are \\\sqrt{\hat p(1-\hat p)/n\_{sims}}\\.

## Usage

``` r
es_brown_warner(
  n_sims = 250L,
  n_events = 50L,
  abnormal = c(0, 0.005, 0.01),
  model = "market",
  test = NULL,
  measure = c("car", "bhar"),
  window = c(0L, 0L),
  alternative = "two.sided",
  alpha = 0.05,
  estimation_window = c(-250L, -11L),
  event_window = c(-10L, 10L),
  ...,
  seed = NULL
)
```

## Arguments

- n_sims:

  Replications per abnormal-return level.

- n_events:

  Events per sample (Brown and Warner use 50).

- abnormal:

  Numeric vector of abnormal returns to inject.

- model, test, window, alternative, measure:

  Passed to
  [`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
  /
  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).
  `test` defaults to
  [`es_default_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_default_tests.md)
  for `measure`.

- alpha:

  Significance level.

- estimation_window, event_window:

  Passed to
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).

- ...:

  Passed to
  [`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md)
  (e.g. `dist`, `event_variance`, `clustered`, `cross_correlation`,
  `abnormal_window`).

- seed:

  Optional seed; global RNG state is restored afterwards.

## Value

An object of class `es_brown_warner`: a list with `summary` (tibble:
`abnormal`, `test`, `n_sims`, `rejection_rate`, `mc_se`,
`mean_statistic`, `sd_statistic`) and `raw` (one row per replication and
test). [`tidy()`](https://generics.r-lib.org/reference/tidy.html)
returns `summary`;
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws power curves.

## Details

Unlike Brown and Warner, who resampled CRSP securities, returns here are
simulated from a known model; use `dist = "t"`, `event_variance` and
`clustered`/`cross_correlation` (passed via `...`) to stress the tests
the way Boehmer et al. (1991) and Kolari and Pynnonen (2010) do.

## References

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

## See also

Other simulation:
[`es_causal_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_causal_sim.md),
[`es_exclusion_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exclusion_sim.md),
[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md),
[`es_simulate_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate_panel.md)

## Examples

``` r
# \donttest{
bw <- es_brown_warner(
  n_sims = 10, n_events = 20, abnormal = c(0, 0.01),
  test = c("t", "bmp", "corrado"), seed = 42
)
bw
#> <es_brown_warner> 10 replications x 20 events, model `market`, window (0,0), alpha = 0.05
#> Rejection rates (size at AR=0, power otherwise):
#>     test  AR=0 AR=0.01
#>        t 0.000   0.100
#>      bmp 0.000   0.100
#>  corrado 0.000   0.300
# }
```
