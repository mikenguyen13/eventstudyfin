# Bootstrap inference for CAARs and mean BHARs

Resamples events (or event dates) with replacement to test whether the
mean CAR or BHAR is zero without assuming normality.

## Usage

``` r
es_bootstrap(
  fit,
  window = NULL,
  measure = c("car", "bhar"),
  method = c("t", "percentile", "skew_adj", "wild"),
  cluster = c("event", "date"),
  n_boot = 999L,
  level = 0.95,
  subsample = 0.25,
  benchmark = c("model", "market"),
  weights = c("auto", "rademacher", "webb", "mammen"),
  seed = NULL
)
```

## Arguments

- fit:

  An `es_fit`.

- window:

  A window `c(start, end)`, a list of windows, `"daily"` or
  `"cumulative"`, as in
  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).

- measure:

  `"car"` (default) or `"bhar"`.

- method:

  `"t"` (default), `"percentile"`, `"skew_adj"` or `"wild"`.

- cluster:

  `"event"` (default) or `"date"`: the resampling unit.

- n_boot:

  Number of bootstrap draws. Default 999.

- level:

  Confidence level of the interval. Default 0.95.

- subsample:

  For `method = "skew_adj"`, resample size as a share of N. Default
  0.25, as in Lyon, Barber and Tsai (1999).

- benchmark:

  For BHARs: `"model"` or `"market"`, see
  [`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md).

- weights:

  For `method = "wild"`: `"auto"` (default: Rademacher \\\pm 1\\, or
  Webb's six-point weights \\\pm\sqrt{1/2}, \pm 1, \pm\sqrt{3/2}\\ when
  there are fewer than 12 clusters, since two-point weights allow only
  \\2^G\\ distinct draws), `"rademacher"`, `"webb"` or `"mammen"`
  (Mammen 1993: \\-(\sqrt5-1)/2\\ with probability
  \\(\sqrt5+1)/(2\sqrt5)\\, else \\(\sqrt5+1)/2\\; mean 0, variance 1
  and third moment 1, so draws keep the skewness of the measures).

- seed:

  Optional seed; the global RNG state is restored afterwards.

## Value

An object of class `es_bootstrap` with `result` (tibble per window:
`window`, `n`, `n_clusters`, `estimate`, `std_error`, `statistic`,
`p_value`, `conf_low`, `conf_high`, `method`, `cluster`, `n_boot`) and
`draws` (list of bootstrap statistics per window).
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns
`result`;
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the bootstrap distribution.

## Details

- `method = "t"` (default): bootstrap-t. The statistic \\t = \bar x /
  se(\bar x)\\ is compared with the distribution of \\t^\*\_b = (\bar
  x^\*\_b - \bar x)/se^\*\_b\\, which imposes the null by centring; the
  p-value is the share of \\\|t^\*\_b\| \ge \|t\|\\ and the interval is
  \\\[\bar x - q\_{1-a/2} se, \bar x - q\_{a/2} se\]\\ (Efron and
  Tibshirani 1993, ch. 12). Bootstrap-t is more accurate than the
  percentile method for skewed measures.

- `method = "percentile"`: percentile interval of \\\bar x^\*\_b\\; the
  p-value is twice the share of centred draws beyond \\\bar x\\.

- `method = "skew_adj"`: the bootstrapped skewness-adjusted t of Lyon,
  Barber and Tsai (1999) for long-horizon BHARs. Resamples of size \\n_b
  = \\ `subsample` \\\times N\\ give the null distribution of
  Johnson's (1978) statistic; the p-value uses its (asymmetric) tails.
  No interval is reported for this method.

- `method = "wild"`: wild bootstrap-t with the null imposed. Each draw
  multiplies the measures by random weights \\v_g\\, one per cluster
  (see `weights`), and recomputes \\t^\* = \bar x^\*/se^\*\\. Nothing is
  resampled, so every event keeps its own variance: robust to
  event-induced and heterogeneous variance, and with `cluster = "date"`
  the wild cluster bootstrap that stays accurate with few event dates
  (Cameron, Gelbach and Miller 2008; Webb 2023). The p-value is the
  share of \\\|t^\*\| \ge \|t\|\\; the interval is \\\bar x \pm
  q\_{1-a}(\|t^\*\|)\\ se\\.

**Clustering.** With `cluster = "date"`, whole event dates are resampled
(a block bootstrap), so events announced on the same day, which share
market-wide shocks, stay together and the standard error \\se\\ is
clustered by date (Cameron, Gelbach and Miller 2008).

## References

Cameron, A. C., Gelbach, J. B., & Miller, D. L. (2008). Bootstrap-based
improvements for inference with clustered errors. *Review of Economics
and Statistics*, 90(3), 414-427.

Davison, A. C., & Hinkley, D. V. (1997). *Bootstrap Methods and Their
Application*. Cambridge University Press.

Efron, B., & Tibshirani, R. J. (1993). *An Introduction to the
Bootstrap*. Chapman & Hall.

Johnson, N. J. (1978). Modified t tests and confidence intervals for
asymmetrical populations. *Journal of the American Statistical
Association*, 73(363), 536-544.

Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
165-201.

Mammen, E. (1993). Bootstrap and wild bootstrap for high dimensional
linear models. *Annals of Statistics*, 21(1), 255-285.

Webb, M. D. (2023). Reworking wild bootstrap-based inference for
clustered errors. *Canadian Journal of Economics*, 56(3), 839-858.

## See also

Other robustness:
[`es_mde()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_mde.md),
[`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md),
[`es_power()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_power.md),
[`es_pseudo_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pseudo_portfolio.md),
[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md),
[`es_sensitivity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sensitivity.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
es_bootstrap(fit, window = list(c(0, 0), c(-1, 1)), n_boot = 499, seed = 1)
#> <es_bootstrap> Bootstrap-t of the mean CAR, 499 draws, resampling events
#>  window n  clusters estimate statistic p_boot ci                
#>  (0,0)  40 40       0.01659  5.91      0.002  [0.01146, 0.02245]
#>  (-1,1) 40 40       0.01855  3.14      0.008  [0.00638, 0.03065]
es_bootstrap(fit,
  window = c(0, 10), measure = "bhar", method = "skew_adj",
  n_boot = 499, seed = 1
)
#> <es_bootstrap> Skewness-adjusted bootstrap of the mean BHAR, 499 draws, resampling events
#>  window n  clusters estimate statistic p_boot ci      
#>  (0,10) 40 40       0.02742  2.05      0.064  [NA, NA]
```
