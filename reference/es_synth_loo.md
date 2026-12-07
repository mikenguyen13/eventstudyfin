# Leave-one-out synthetic controls

Re-estimates an
[`es_synth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth.md)
fit once for every donor with a positive weight, leaving that donor out
of the pool (Abadie et al. 2015). If the estimated effect rests on one
donor, the leave-one-out paths fan out after treatment.

## Usage

``` r
es_synth_loo(x)
```

## Arguments

- x:

  An `es_synth` object.

## Value

A tibble with one row per left-out donor and period: `dropped` (the
donor left out), `time`, `treated`, `synthetic` and `gap`.

## References

Abadie, A., Diamond, A., & Hainmueller, J. (2015). Comparative politics
and the synthetic control method. *American Journal of Political
Science*, 59(2), 495-510.

## See also

Other causal:
[`es_bacon()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bacon.md),
[`es_conformal()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md),
[`es_honest()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_honest.md),
[`es_match_controls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_match_controls.md),
[`es_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_panel.md),
[`es_synth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth.md),
[`es_synth_in_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_in_time.md)

## Examples

``` r
set.seed(1)
panel <- expand.grid(unit = LETTERS[1:8], year = 2001:2015, stringsAsFactors = FALSE)
load <- c(A = 1, setNames(seq(0.4, 1.6, length.out = 7), LETTERS[2:8]))
trend <- cumsum(rnorm(15))
panel$y <- 10 + load[panel$unit] * trend[panel$year - 2000] + rnorm(nrow(panel), 0, 0.2)
sc <- es_synth(panel, "unit", "year", "y",
  treated = "A", treat_time = 2011,
  inference = "none"
)
loo <- es_synth_loo(sc)
unique(loo$dropped)
#> [1] "E" "D" "F" "B"
```
