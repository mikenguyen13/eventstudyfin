# Simulate what keeping or excluding events does

Monte Carlo check of the two exclusion choices that the literature has
not settled, on data with a known effect: what each choice estimates,
and its bias, RMSE, size and power.

## Usage

``` r
es_exclusion_sim(
  n_sims = 100L,
  n_events = 200L,
  abnormal = 0.01,
  events_per_firm = 1L,
  event_spacing = 63L,
  confounded = 0,
  confound_return = 0,
  confound_sd = 0.02,
  confound_abnormal = NULL,
  model = "market",
  test = c("t", "bmp"),
  window = c(0L, 0L),
  alpha = 0.05,
  estimation_window = c(-250L, -11L),
  event_window = c(-10L, 10L),
  ...,
  seed = NULL
)
```

## Arguments

- n_sims:

  Number of simulated samples.

- n_events:

  Events per sample.

- abnormal:

  Event effect, one number or one per event order (first, second, ...
  event of a firm; the last value repeats).

- events_per_firm, event_spacing:

  Passed to
  [`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md).

- confounded:

  Share of events with confounding news.

- confound_return, confound_sd:

  Mean and standard deviation of the news's abnormal return.

- confound_abnormal:

  Event effect of confounded events; `NULL` (the default) uses
  `abnormal`.

- model, test, window:

  Passed to
  [`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
  and
  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).
  The true effect is the part of each event's effect that falls in
  `window`.

- alpha:

  Significance level.

- estimation_window, event_window:

  Passed to
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).

- ...:

  Further arguments for
  [`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md)
  (e.g. `event_variance`, `abnormal_window`, `dist`,
  `cross_correlation`).

- seed:

  Optional seed; the global random-number state is restored.

## Value

An object of class `es_exclusion_sim`: a list with `summary` (one row
per `overlap` action, `confounded` action and test: `n_sims`, `n_events`
kept, `truth`, `truth_kept`, `mean_estimate`, `bias` and `rmse` against
`truth`, `rejection_rate`, `mc_se`), `raw` (one row per simulation,
action and test) and `settings`.

## Details

- **Repeated events of a firm** (`events_per_firm > 1`): the
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
  `overlap` actions `"mask"`, `"flag"` and `"drop"`. With events closer
  together than the estimation window, `"drop"` keeps only each firm's
  first event; if the effect changes with the event's order (`abnormal`
  with one value per order), it then estimates the first-event effect,
  not the average.

- **Confounding news** (`confounded > 0`): that share of events also
  carries other news, with abnormal return \\N(\mu_c, \sigma_c^2)\\
  (`confound_return`, `confound_sd`) over the same days. `"keep"` is
  unbiased for the average effect only if the news averages zero;
  `"exclude"` only if confounded events have the same effect as the
  others (`confound_abnormal`). Neither condition can be checked in the
  data, which is why McWilliams and Siegel (1997)'s advice to exclude
  remains contested: report both.

`truth` is the average effect over all simulated events, the usual
target; `truth_kept` is the average over the events an action keeps. An
action with `mean_estimate` near `truth_kept` but not `truth` has
changed the population rather than the estimate. With `abnormal = 0` the
rejection rate is the test's size, otherwise its power.

## References

Aktas, N., de Bodt, E., & Cousin, J.-G. (2007). Event studies with a
contaminated estimation period. *Journal of Corporate Finance*, 13(1),
129-145.

Fuller, K., Netter, J., & Stegemoller, M. (2002). What do returns to
acquiring firms tell us? Evidence from firms that make many
acquisitions. *Journal of Finance*, 57(4), 1763-1793.

Karafiath, I. (1988). Using dummy variables in the event methodology.
*Financial Review*, 23(3), 351-357.

McWilliams, A., & Siegel, D. (1997). Event studies in management
research: Theoretical and empirical issues. *Academy of Management
Journal*, 40(3), 626-657.

## See also

Other simulation:
[`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md),
[`es_causal_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_causal_sim.md),
[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md),
[`es_simulate_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate_panel.md)

## Examples

``` r
# \donttest{
# Quarterly events whose effect fades after a firm's first one
s <- es_exclusion_sim(
  n_sims = 2, n_events = 40, abnormal = c(0.02, 0.005),
  events_per_firm = 4, test = "t", seed = 1
)
s
#> <es_exclusion_sim> 2 simulations of 40 events (4 per firm, 0% confounded), CAR(0,0)
#>  overlap confounded test n_sims n_events   truth truth_kept mean_estimate
#>     mask       keep    t      2       40 0.00875    0.00875       0.00471
#>     flag       keep    t      2       40 0.00875    0.00875       0.00481
#>     drop       keep    t      2       10 0.00875    0.02000       0.01322
#>      bias    rmse rejection_rate mc_se
#>  -0.00404 0.00639            0.5 0.354
#>  -0.00394 0.00622            0.5 0.354
#>   0.00447 0.00781            0.5 0.354

# News on 30% of events that moves the price by +1% on average
es_exclusion_sim(
  n_sims = 2, n_events = 40, confounded = 0.3,
  confound_return = 0.01, test = "t", seed = 1
)
#> <es_exclusion_sim> 2 simulations of 40 events (1 per firm, 30% confounded), CAR(0,0)
#>  overlap confounded test n_sims n_events truth truth_kept mean_estimate
#>     mask       keep    t      2     40.0  0.01       0.01       0.01008
#>     mask    exclude    t      2     27.5  0.01       0.01       0.00799
#>       bias     rmse rejection_rate mc_se
#>   8.16e-05 0.000864            1.0 0.000
#>  -2.01e-03 0.002191            0.5 0.354
# }
```
