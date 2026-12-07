# In-time placebo for a synthetic control

Re-estimates an
[`es_synth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth.md)
fit as if treatment had started at `fake_time`, a pre-treatment period,
using only the data before the real `treat_time` (Abadie et al. 2015). A
synthetic control that tracks the treated unit from `fake_time` up to
the real treatment supports the design; a large fake effect warns that
the post-treatment gap may not be caused by the treatment.

## Usage

``` r
es_synth_in_time(x, fake_time, ...)
```

## Arguments

- x:

  An `es_synth` object.

- fake_time:

  The placebo treatment period: after the first period of the data and
  before `treat_time`.

- ...:

  Further
  [`es_synth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth.md)
  arguments that replace those of `x`, such as `special`, `v` or
  `inference` (default `"none"`).

## Value

An `es_synth` object for the placebo date, whose `att` is the mean gap
from `fake_time` to the period before the real treatment.

## Details

Predictors are recomputed over the periods before `fake_time`, and
`pre_period` is cut to them. `special` predictors must lie before
`fake_time`; pass new ones through `...` if they do not.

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
[`es_synth_loo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_loo.md)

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
fake <- es_synth_in_time(sc, fake_time = 2007)
fake$att
#> [1] -0.2798368
autoplot(fake)
```
