# Characteristic-matched control firms

Builds the per-event control sets used by the control-firm models
([`es_model_control()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md),
`"synth"`, ...) and by
[`es_pseudo_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pseudo_portfolio.md):
for each event, the `n` firms closest to the event firm on firm
characteristics, optionally within exact-match cells (industry,
exchange).

## Usage

``` r
es_match_controls(
  x,
  chars,
  vars,
  exact = NULL,
  n = 10L,
  method = c("distance", "lbt"),
  exclude_events = FALSE
)
```

## Arguments

- x:

  An `es_data` object (its events and trading dates are used).

- chars:

  Data frame of firm characteristics with a `firm` column, the `vars`,
  any `exact` columns, and optionally `date`.

- vars:

  Matching variables (columns of `chars`).

- exact:

  Columns that must match exactly (e.g. `"industry"`).

- n:

  Controls per event.

- method:

  `"distance"` or `"lbt"`.

- exclude_events:

  Drop firms that have an event in `x` (any date)?
  [`es_model_control()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md)
  separately removes firms treated near each event.

## Value

A tibble with `event_id`, `firm` (the control), `rank` and `distance`,
ready for `es_model_control(controls = )`.

## Details

- `method = "lbt"`: Lyon, Barber and Tsai (1999) / Barber and Lyon
  (1997): candidates with the first variable (size, in levels) within
  70%-130% of the event firm's, ranked by the absolute difference in the
  second (book-to-market).

- `method = "distance"` (default): rank-based Euclidean distance on all
  `vars`, each converted to cross-sectional percentile ranks on the
  matching date, so variables on different scales count equally.

Characteristics are taken point in time: with a `date` column, each
firm's latest observation on or before the event's trading date.

## References

Barber, B. M., & Lyon, J. D. (1997). Detecting long-run abnormal stock
returns: The empirical power and specification of test statistics.
*Journal of Financial Economics*, 43(3), 341-372.

Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
165-201.

## See also

Other causal:
[`es_bacon()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bacon.md),
[`es_conformal()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md),
[`es_honest()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_honest.md),
[`es_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_panel.md),
[`es_synth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth.md),
[`es_synth_in_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_in_time.md),
[`es_synth_loo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_loo.md)

## Examples

``` r
set.seed(1)
firms <- unique(sim_returns$firm)
chars <- data.frame(
  firm = firms, size = exp(rnorm(length(firms), 6)),
  btm = runif(length(firms))
)
d <- es_data(sim_returns, sim_events[1:5, ], market = "mkt")
m <- es_match_controls(d, chars, vars = c("size", "btm"), n = 3)
head(m)
#> # A tibble: 6 × 4
#>   event_id        firm   rank distance
#>   <chr>           <chr> <int>    <dbl>
#> 1 F001_2016-11-25 F003      1   0.0925
#> 2 F001_2016-11-25 F028      2   0.128 
#> 3 F001_2016-11-25 F013      3   0.207 
#> 4 F002_2016-02-05 F005      1   0.0811
#> 5 F002_2016-02-05 F007      2   0.131 
#> 6 F002_2016-02-05 F016      3   0.150 
```
