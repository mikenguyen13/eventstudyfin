# Minimum detectable effect

The smallest mean CAR that a cross-sectional t test at level `alpha`
detects with probability `power`, for the sample at hand and for other
sample sizes, so a null result can be read as "no effect larger than
..." (Bloom 1995). It answers the design question behind
[`es_power()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_power.md)
analytically, from the dispersion of your own CARs.

## Usage

``` r
es_mde(
  fit,
  window = c(-1L, 1L),
  n = NULL,
  alpha = 0.05,
  power = 0.8,
  alternative = c("two.sided", "one.sided"),
  variance = c("cross_section", "model"),
  correlation = FALSE
)
```

## Arguments

- fit:

  An `es_fit` or `event_study` object.

- window:

  CAR window. Default `c(-1, 1)`.

- n:

  Sample sizes to evaluate. Default: the number of events.

- alpha:

  Significance level.

- power:

  Target power.

- alternative:

  `"two.sided"` (default) or `"one.sided"`.

- variance:

  `"cross_section"` (default) or `"model"`.

- correlation:

  Inflate the variance for cross-correlation of overlapping event
  windows? Default `FALSE`.

## Value

A tibble with one row per sample size: `n`, `mde` (in the units of the
CAR), `sd` (\\s_e\\), `alpha`, `power`, `window`.

## Details

With \\s\\ the standard deviation of a CAR over `window`, the minimum
detectable effect for \\N\\ events solves \\P(t\_{N-1}(\delta\sqrt
N/s_e) \> q) = \\ `power` exactly (noncentral t, as
[`stats::power.t.test()`](https://rdrr.io/r/stats/power.t.test.html));
approximately \\(q\_{1-\alpha/2} + q\_{power})\\ s_e/\sqrt N\\. Here
\\s_e = s\sqrt{v}\\, where \\v = (1 + (N-1)\bar\rho)/(1-\bar\rho)\\
inflates the variance for the correlation \\\bar\rho\\ of events whose
windows share calendar days (as in
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md))
when `correlation = TRUE`, and \\v = 1\\ otherwise.

`variance = "cross_section"` takes \\s\\ from the observed CARs, which
includes any event-induced variance and any true effect heterogeneity;
`"model"` takes \\s^2\\ as the mean prediction-error variance of the
CARs (what the estimation window implies under the null).

## References

Bloom, H. S. (1995). Minimum detectable effects: A simple way to report
the statistical power of experimental designs. *Evaluation Review*,
19(5), 547-556.

## See also

Other robustness:
[`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md),
[`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md),
[`es_power()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_power.md),
[`es_pseudo_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pseudo_portfolio.md),
[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md),
[`es_sensitivity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sensitivity.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
es_mde(fit, n = c(20, 40, 100, 400))
#> # A tibble: 4 × 6
#>       n     mde     sd alpha power window
#>   <int>   <dbl>  <dbl> <dbl> <dbl> <chr> 
#> 1    20 0.0247  0.0374  0.05   0.8 (-1,1)
#> 2    40 0.0170  0.0374  0.05   0.8 (-1,1)
#> 3   100 0.0106  0.0374  0.05   0.8 (-1,1)
#> 4   400 0.00525 0.0374  0.05   0.8 (-1,1)
```
