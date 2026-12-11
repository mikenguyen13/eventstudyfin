# Power and size curves by sample size

Runs
[`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md)
for several sample sizes, so you can see how many events a study needs
to detect an effect of a given size, and whether each test keeps its
nominal size. For power on your own data, use
[`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md)
with `abnormal > 0`.

## Usage

``` r
es_power(
  n_events = c(25L, 50L, 100L),
  abnormal = c(0, 0.0025, 0.005, 0.01),
  n_sims = 100L,
  ...,
  seed = NULL
)
```

## Arguments

- n_events:

  Sample sizes (events per sample).

- abnormal:

  Abnormal returns to inject (0 = size).

- n_sims:

  Replications per cell.

- ...:

  Passed to
  [`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md)
  (`test`, `model`, `window`, `dist`, `event_variance`, `clustered`,
  ...).

- seed:

  Optional seed.

## Value

An object of class `es_power`: `summary` (the
[`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md)
summaries with an `n_events` column) and `settings`.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws power curves by test, one line per sample size.

## References

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

## See also

Other robustness:
[`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md),
[`es_mde()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_mde.md),
[`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md),
[`es_pseudo_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pseudo_portfolio.md),
[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md),
[`es_sensitivity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sensitivity.md)

## Examples

``` r
# \donttest{
pw <- es_power(
  n_events = c(10, 30), abnormal = c(0, 0.01),
  n_sims = 5, test = c("t", "bmp"), seed = 1
)
pw
#> <es_power> 5 replications per cell; rejection rates (size at AR=0)
#>  n_events test  AR=0 AR=0.01
#>        10    t 0.000   0.400
#>        10  bmp 0.000   0.400
#>        30    t 0.200   0.600
#>        30  bmp 0.200   0.800
autoplot(pw)

# }
```
