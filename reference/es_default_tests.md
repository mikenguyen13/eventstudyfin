# Default test batteries

The tests
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
and
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
run when `test` is not given. For CARs: the cross-sectional t, Patell,
BMP, Kolari-Pynnonen adjusted BMP, Corrado rank, generalized sign and
generalized rank tests, a battery that covers parametric/nonparametric
and the main robustness concerns (event-induced variance: BMP, Boehmer
et al. 1991; cross- correlation: Kolari and Pynnonen 2010;
non-normality: Corrado 1989, Cowan 1992, Kolari and Pynnonen 2011). For
BHARs: t, skewness-adjusted t and sign tests (Lyon, Barber and Tsai
1999).

## Usage

``` r
es_default_tests(measure = "car")
```

## Arguments

- measure:

  `"car"` or `"bhar"`.

## Value

Character vector of test names.

## See also

Other tests:
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md),
[`es_joint`](https://mikenguyen13.github.io/eventstudyfin/reference/es_joint.md),
[`es_list_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_tests.md),
[`es_tests`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md),
[`residual_correlation()`](https://mikenguyen13.github.io/eventstudyfin/reference/residual_correlation.md)

## Examples

``` r
es_default_tests()
#> [1] "t"        "patell"   "bmp"      "kp"       "corrado"  "gen_sign" "grank"   
```
