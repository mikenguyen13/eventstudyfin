# Goodman-Bacon decomposition of the two-way fixed-effects estimator

With staggered adoption, the static TWFE coefficient
(`es_panel(method = "twfe")`) is a weighted average of every 2x2
difference in differences that the panel contains (Goodman-Bacon 2021,
Theorem 1):

- **treated vs never treated**: cohort \\k\\ against never-treated units
  over the whole panel;

- **earlier vs later treated**: cohort \\k\\ against a later cohort
  \\l\\ that is not yet treated, before \\l\\ adopts;

- **later vs earlier treated**: cohort \\l\\ against the earlier,
  already treated cohort \\k\\, after \\k\\ adopts. When effects change
  over time this comparison subtracts \\k\\'s changing effect, which can
  push the TWFE coefficient away from every unit's effect, even to the
  opposite sign.

## Usage

``` r
es_bacon(data, unit, time, outcome, treat_time)
```

## Arguments

- data:

  A data frame with one row per unit and period.

- unit, time, outcome, treat_time:

  Column names (strings): unit identifier, period (whole numbers),
  outcome, and the unit's first treated period (`NA`, `0` or `Inf` if
  never treated).

## Value

A tibble of class `es_bacon`, one row per 2x2 comparison, with `type`,
`treated` and `control` (cohorts, `Inf` for never treated), `estimate`
and `weight`; attribute `"twfe"` holds the TWFE coefficient.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
plots estimates against weights.

## Details

Weights are proportional to each pair's share of units squared times the
variance of treatment within the pair, so cohorts treated in the middle
of the panel weigh most. They sum to one and \\\sum_j s_j \hat\beta_j\\
equals the TWFE coefficient exactly.

Needs a balanced panel (the decomposition is an identity of the balanced
design). Units treated in or before the first period are dropped, as in
[`es_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_panel.md).

## References

Goodman-Bacon, A. (2021). Difference-in-differences with variation in
treatment timing. *Journal of Econometrics*, 225(2), 254-277.

## See also

Other causal:
[`es_conformal()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md),
[`es_honest()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_honest.md),
[`es_match_controls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_match_controls.md),
[`es_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_panel.md),
[`es_synth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth.md),
[`es_synth_in_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_in_time.md),
[`es_synth_loo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_loo.md)

## Examples

``` r
set.seed(1)
panel <- expand.grid(unit = 1:30, year = 1:10)
panel$first <- c(3, 6, NA)[panel$unit %% 3 + 1]
e <- panel$year - panel$first
panel$y <- rnorm(nrow(panel)) + ifelse(!is.na(e) & e >= 0, e, 0)
b <- es_bacon(panel, "unit", "year", "y", "first")
b
#> <es_bacon> Goodman-Bacon decomposition: TWFE = 1.337 = sum of weight x estimate over 4 2x2 comparisons
#>                      type n weight avg_estimate
#>  Treated vs never treated 2 0.6613        2.606
#>  Earlier vs later treated 1 0.0968        0.931
#>  Later vs earlier treated 1 0.2419       -1.970
#> 
#> # A tibble: 4 × 5
#>   type                     treated control estimate weight
#>   <chr>                      <dbl>   <dbl>    <dbl>  <dbl>
#> 1 Treated vs never treated       3     Inf    3.44  0.258 
#> 2 Earlier vs later treated       3       6    0.931 0.0968
#> 3 Later vs earlier treated       6       3   -1.97  0.242 
#> 4 Treated vs never treated       6     Inf    2.07  0.403 
sum(b$weight * b$estimate)
#> [1] 1.336586
autoplot(b)
```
