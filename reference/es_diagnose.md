# Check the assumptions behind the test statistics

Every test in
[es_tests](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md)
is valid only under some assumptions: events independent, no
event-induced variance, roughly symmetric CARs, enough events.
`es_diagnose()` measures each assumption on the fitted sample, flags
those that fail, names the tests a failure invalidates and lists the
built-in tests that survive every flagged problem.

## Usage

``` r
es_diagnose(
  fit,
  window = NULL,
  measure = c("car", "bhar"),
  benchmark = c("model", "market"),
  alpha = 0.05
)
```

## Arguments

- fit:

  An `es_fit` or `event_study` object.

- window, measure, benchmark:

  Test window, `"car"` or `"bhar"`, and BHAR benchmark, as in
  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).

- alpha:

  Significance level of the tests being checked.

## Value

An object of class `es_diagnose`: a list with `checks` (tibble: `check`,
`statistic`, `value`, `size` (implied rejection rate of a
nominal-`alpha` test that ignores the problem, `NA` for rules of thumb),
`flagged`, `affects` (tests the problem invalidates, comma separated),
`detail`), `recommended` (built-in tests for `measure` that no flagged
check invalidates), `n`, `window`, `measure`, `alpha` and `model`.
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns
`checks`.

## Details

Where a problem inflates the variance of the mean CAR by a factor \\v\\,
a test that ignores it rejects a true null with probability
\\2\Phi(-z\_{1-\alpha/2}/\sqrt v)\\ (column `size`). Such checks are
flagged when this implied size exceeds \\2\alpha\\:

- **correlation**: events whose windows share calendar days share
  shocks. With \\r\_{ij}\\ the estimation-window residual correlation
  (as in
  [`residual_correlation()`](https://mikenguyen13.github.io/eventstudyfin/reference/residual_correlation.md))
  and \\o\_{ij}\\ the share of event days the two windows have in
  common, \\\bar\rho = \overline{r\_{ij} o\_{ij}}\\ and \\v = (1 +
  (N-1)\bar\rho)/(1-\bar\rho)\\ (Kolari and Pynnonen 2010). Invalidates
  tests that treat events as independent. Without calendar dates
  (event-time layout) every pair is assumed to overlap.

- **kp_calibration** (CARs): the KP test divides by the same factor but
  with the average correlation of *all* pairs, overlapping or not. When
  events are spread over time and residuals are correlated (a mean or
  market-adjusted model leaves the market in the residuals), it
  over-corrects and almost never rejects. Flagged when its implied size
  is below \\\alpha/2\\ or above \\2\alpha\\.

- **event_variance** (CARs): \\v\\ is the cross-sectional variance of
  SCAR over its null value \\\overline{df/(df-2)}\\ (Boehmer, Musumeci
  and Poulsen 1991). Invalidates tests that take the variance from the
  estimation window.

- **autocorrelation** (CARs over more than one day): \\\bar\rho_1\\ is
  the mean lag-1 autocorrelation of estimation residuals, and \\v = 1 +
  2\sum\_{k=1}^{L-1}(1-k/L)\bar\rho_1^k\\ the error in a variance summed
  over \\L\\ days as if they were independent.

The other checks are rules of thumb:

- **skewness**: sample skewness of the CARs (BHARs) beyond \\\pm 1\\
  biases mean-based tests (Lyon, Barber and Tsai 1999) and the plain
  sign test, whose null assumes half the measures are positive (Cowan
  1992).

- **tails**: excess kurtosis above 3. One outlier then moves the mean
  and the sample skewness together, so `skew_adj_t` over-rejects.

- **sample_size**: fewer than 30 events, where tests with a normal
  reference distribution are approximate (sign tests turn conservative).

- **event_dates**: fewer than 20 distinct event dates, too few clusters
  for the event-date clustered test; with \\G\\ dates and \\2/2^G \>
  \alpha\\, also too few for the CRS test to reject.

- **thin_trading**: more than 10% zero returns in the estimation window
  bias betas and variances (Scholes and Williams 1977; Maynes and Rumsey
  1993). It names no test; screen with `es_data(max_zero_returns = )`.

These are diagnostics, not guarantees: thresholds are conventions and
the statistics are estimated.
[`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md)
measures the actual size of each test on your own data.

## References

Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.

Cowan, A. R. (1992). Nonparametric event study tests. *Review of
Quantitative Finance and Accounting*, 2(4), 343-358.

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025.

Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
165-201.

Maynes, E., & Rumsey, J. (1993). Conducting event studies with thinly
traded stocks. *Journal of Banking & Finance*, 17(1), 145-157.

Scholes, M., & Williams, J. (1977). Estimating betas from nonsynchronous
data. *Journal of Financial Economics*, 5(3), 309-327.

## See also

[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
[`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md),
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md).

Other tests:
[`es_default_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_default_tests.md),
[`es_joint`](https://mikenguyen13.github.io/eventstudyfin/reference/es_joint.md),
[`es_list_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_tests.md),
[`es_tests`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md),
[`residual_correlation()`](https://mikenguyen13.github.io/eventstudyfin/reference/residual_correlation.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
es_diagnose(fit)
#> <es_diagnose> Market model, CAR (-1,1), 40 events, checked for 5% tests
#>   ok correlation      variance inflation                 1.001  size 5.0%
#>   ok kp_calibration   KP / actual variance factor        1.005  size 4.9%
#>   ok event_variance   SCAR variance ratio                1.164  size 6.9%
#>   ok autocorrelation  residual lag-1 autocorrelation    -0.010  size 4.9%
#>   ok skewness         skewness                          -0.133
#>   ok tails            excess kurtosis                    0.345
#>   ok sample_size      events                                40
#>   ok event_dates      distinct event dates                  34
#>   ok thin_trading     share of zero returns              0.000
#> Tests robust to every flagged problem: t, crude, patell, cluster, bmp, kp, adj_patell, corrado, cz_sign, sign, gen_sign, grank, wilcoxon, skew_adj_t, hall, permutation, dutta, date_portfolio, kp_overlap, pw, sq, grank_z, egls, egls_z, lamb, crs, pooled, fama_macbeth
#> Rules of thumb, not guarantees: es_placebo() measures each test's size on your data.

# Same-date events with correlated returns
sim <- es_simulate(n_events = 40, clustered = TRUE, cross_correlation = 0.3, seed = 1)
d <- es_data(sim$returns, sim$events, market = "mkt", quiet = TRUE)
dg <- es_diagnose(es_fit(d))
dg
#> <es_diagnose> Market model, CAR (-1,1), 40 events, checked for 5% tests
#>   !! correlation      variance inflation                21.808  size 67.5%
#>       Event windows share calendar days and their residuals are correlated (mean 0.342
#>       over shared days); tests that treat events as independent reject a true null 67% of
#>       the time.
#>       Unreliable: t, patell, bmp, sign, gen_sign, skew_adj_t, wilcoxon, hall, permutation, pw, egls, egls_z
#>   ok kp_calibration   KP / actual variance factor            1  size 5.0%
#>   ok event_variance   SCAR variance ratio                0.642  size 1.4%
#>   ok autocorrelation  residual lag-1 autocorrelation    -0.009  size 4.9%
#>   ok skewness         skewness                          -0.003
#>   ok tails            excess kurtosis                   -0.610
#>   ok sample_size      events                                40
#>   !! event_dates      distinct event dates                   1
#>       1 distinct event date: too few clusters for the event-date clustered test and for
#>       the CRS test to reject.
#>       Unreliable: cluster, crs
#>   ok thin_trading     share of zero returns              0.000
#> Tests robust to every flagged problem: crude, kp, adj_patell, corrado, cz_sign, grank, dutta, date_portfolio, kp_overlap, sq, grank_z, lamb, pooled, fama_macbeth
#> Rules of thumb, not guarantees: es_placebo() measures each test's size on your data.
es_test(es_fit(d), test = dg$recommended)
#> # A tibble: 14 × 16
#>    test           window     n estimate statistic p_value stars label    measure
#>    <chr>          <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr>    <chr>  
#>  1 crude          (-1,1)    40 -0.00587    -0.267   0.790 ""    Crude d… car    
#>  2 kp             (-1,1)    40 -0.00587    -0.308   0.760 ""    Kolari-… car    
#>  3 adj_patell     (-1,1)    40 -0.00587    -0.304   0.761 ""    Kolari-… car    
#>  4 corrado        (-1,1)    40 -0.00587    -0.310   0.757 ""    Corrado… car    
#>  5 cz_sign        (-1,1)    40 -0.00587    -0.178   0.859 ""    Corrado… car    
#>  6 grank          (-1,1)    40 -0.00587    -0.352   0.725 ""    Kolari-… car    
#>  7 dutta          (-1,1)    40 -0.199      -0.461   0.690 ""    Dutta-K… car    
#>  8 date_portfolio (-1,1)    40 -0.00587    -0.267   0.790 ""    Event-d… car    
#>  9 kp_overlap     (-1,1)    40 -0.00587    -0.308   0.760 ""    Kolari-… car    
#> 10 sq             (-1,1)    40 -0.00587    -0.260   0.795 ""    Sample-… car    
#> 11 grank_z        (-1,1)    40 -0.00587    -0.352   0.725 ""    Kolari-… car    
#> 12 lamb           (-1,1)    40 -0.00587    -0.267   0.790 ""    Lamb po… car    
#> 13 pooled         (-1,1)    40 -0.00196    -0.326   0.775 ""    Pooled … car    
#> 14 fama_macbeth   (-1,1)    40 -0.00196    -0.326   0.775 ""    Fama-Ma… car    
#> # ℹ 7 more variables: window_start <int>, window_end <int>, df <dbl>,
#> #   distribution <chr>, alternative <chr>, median <dbl>, pct_positive <dbl>
```
