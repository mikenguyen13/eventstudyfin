# Validation: how eventstudyfin is checked

``` r

library(eventstudyfin)
```

Three independent layers of checks run in the test suite
(`tests/testthat/`). Any disagreement is reported here, not hidden.

## 1. Hand computations

Every model and statistic is recomputed in the tests from scratch with
base R, independently of the package code:

- market and factor models against
  [`lm()`](https://rdrr.io/r/stats/lm.html) (coefficients, $`\sigma`$,
  residuals);
- the prediction-error variance against `predict(lm, se.fit = TRUE)`
  ($`\sigma^2 + \text{se.fit}^2`$, MacKinlay 1997 eq. 8) and the CAR
  variance against $`\sigma^2(L + \iota' X_0 (X'X)^{-1} X_0' \iota)`$
  (MacKinlay 1997 eq. 13);
- the cross-sectional t against
  [`t.test()`](https://rdrr.io/r/stats/t.test.html);
- Patell, BMP, Kolari-Pynnonen, crude dependence, Corrado, sign,
  generalized sign, generalized rank and skewness-adjusted t against
  their published formulas;
- AAR/CAAR bands, BHAR, and the calendar-time alpha against
  [`lm()`](https://rdrr.io/r/stats/lm.html) on the hand-built portfolio.

## 2. A reference implementation: estudy2

The archived CRAN package **estudy2** (version 0.9.3) implements many of
the same tests. `data-raw/estudy2_reference.R` runs it once on a
simulated, fully clustered sample (30 firms, one event date) and stores
its output as a test fixture, so the comparison runs on every check
without estudy2 installed.

| quantity | agreement |
|----|----|
| market-model alpha and beta | exact (machine precision) |
| daily cross-sectional t | exact |
| daily Brown-Warner (1985) | exact |
| daily BMP | exact |
| daily sign and generalized sign | exact |
| daily Corrado rank | exact |
| CAR Brown-Warner (1985) | exact |
| daily Patell | **differs by the constant factor $`\sqrt{(M-1)/(M-2)}`$** |
| CAR rank test | **differs: different ranking sample** |

**Patell.** estudy2 standardises abnormal returns by
[`sd()`](https://rdrr.io/r/stats/sd.html) of the estimation residuals
(divisor $`M-1`$); eventstudyfin uses the regression standard error
(divisor $`M-2`$), as in Patell (1976) and MacKinlay (1997). With
$`M = 240`$ the statistics differ by 0.2%; the test checks the exact
factor.

**CAR rank.** estudy2 ranks abnormal returns over the estimation window
plus the CAR window only; eventstudyfin ranks over the estimation window
plus the whole event window (Corrado 1989; Cowan 1992). Setting
`event_window` equal to the CAR window reproduces estudy2 exactly, which
the test also checks.

**Earlier causalverse code.** The `event_study_finance()` helper in
causalverse 1.1.0, from which this package grew, standardised CARs by
$`\sigma_i\sqrt{L}`$ without the prediction-error correction and used
the plain mean of SCARs times $`\sqrt N`$ for Patell (no $`(M-2)/(M-4)`$
variance factor). eventstudyfin uses the exact formulas, so its Patell
and BMP statistics differ slightly from that helper’s output.

**Published numbers.** MacKinlay (1997) and Kolari and Pynnonen (2010)
report results on CRSP samples that are not public, so their tables
cannot be reproduced exactly. Instead, the simulation below checks the
properties those papers establish.

## 3. Size and power: a Brown-Warner (1985) simulation

[`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md)
repeats Brown and Warner’s experiment on simulated data: 500 samples of
50 events, abnormal return injected on day 0, market model, 5% two-sided
tests. `bw_results` holds the precomputed results
(`data-raw/datasets.R`).

``` r

size <- bw_results[bw_results$abnormal == 0, c("scenario", "test", "rejection_rate", "mc_se")]
size
#> # A tibble: 14 × 4
#>    scenario               test     rejection_rate   mc_se
#>    <chr>                  <chr>             <dbl>   <dbl>
#>  1 normal                 t                 0.04  0.00876
#>  2 normal                 patell            0.046 0.00937
#>  3 normal                 bmp               0.042 0.00897
#>  4 normal                 kp                0.044 0.00917
#>  5 normal                 corrado           0.042 0.00897
#>  6 normal                 gen_sign          0.042 0.00897
#>  7 normal                 grank             0.038 0.00855
#>  8 t4 + 2x event variance t                 0.042 0.00897
#>  9 t4 + 2x event variance patell            0.194 0.0177 
#> 10 t4 + 2x event variance bmp               0.05  0.00975
#> 11 t4 + 2x event variance kp                0.046 0.00937
#> 12 t4 + 2x event variance corrado           0.102 0.0135 
#> 13 t4 + 2x event variance gen_sign          0.06  0.0106 
#> 14 t4 + 2x event variance grank             0.062 0.0108
```

With 500 replications, the Monte Carlo standard error of a 5% rejection
rate is about 1%. Under normal returns every test should reject close to
5% of the time. Under fat tails ($`t_4`$) plus event-induced variance
(variance doubled on the event day), Patell rejects about 19% of the
time, as Boehmer, Musumeci and Poulsen (1991) found, and the Corrado
rank test about 10%: both standardise by estimation-window variance,
which event-induced variance breaks. The cross-sectional tests (t, BMP,
KP), the generalized sign test and the generalized rank test, which
Kolari and Pynnonen (2011) designed for this case, stay within one or
two Monte Carlo standard errors of 5%. Under fat tails the rank tests
keep more power than the parametric cross-sectional tests (at a 1%
abnormal return: grank 86%, BMP 77%, t 68%).

``` r

library(ggplot2)
ggplot(bw_results, aes(abnormal, rejection_rate, colour = test)) +
  geom_hline(yintercept = 0.05, linetype = "dashed", colour = "grey40") +
  geom_line() + geom_point() +
  facet_wrap(~scenario) +
  labs(x = "Abnormal return on day 0", y = "Rejection rate (5% test)",
       title = "Size and power, 500 replications of 50 events") +
  theme_minimal()
```

![](validation_files/figure-html/unnamed-chunk-4-1.png)

Run your own variant, for example with clustered, correlated events:

``` r

es_brown_warner(n_sims = 500, abnormal = c(0, 0.01), clustered = TRUE,
                cross_correlation = 0.1, seed = 1)
```

## References

Boehmer, E., Musumeci, J., and Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.

Brown, S. J., and Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Corrado, C. J. (1989). A nonparametric test for abnormal security-price
performance in event studies. *Journal of Financial Economics*, 23(2),
385-395.

Cowan, A. R. (1992). Nonparametric event study tests. *Review of
Quantitative Finance and Accounting*, 2(4), 343-358.

Kolari, J. W., and Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025.

Kolari, J. W., and Pynnonen, S. (2011). Nonparametric rank tests for
event studies. *Journal of Empirical Finance*, 18(5), 953-971.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

Patell, J. M. (1976). Corporate forecasts of earnings per share and
stock price behavior. *Journal of Accounting Research*, 14(2), 246-276.
