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
tests, for every CAR test in the package. `bw_results` holds the
precomputed results for three scenarios (`data-raw/datasets.R`):

- **normal**: normal returns, events on dispersed dates;
- **t4 + 2x event variance**: fat-tailed ($`t_4`$) returns, and the
  variance doubles on the event day;
- **clustered, correlation 0.2**: all events on one date, with residual
  correlation 0.2 across firms.

The size of each test (rejection rate when there is no abnormal return):

``` r

size <- as.data.frame(bw_results[bw_results$abnormal == 0,
                                 c("scenario", "test", "rejection_rate")])
size <- stats::reshape(size, idvar = "test", timevar = "scenario",
                       direction = "wide")
names(size) <- sub("rejection_rate.", "", names(size), fixed = TRUE)
size
#>          test normal t4 + 2x event variance clustered, correlation 0.2
#> 1           t  0.040                  0.042                      0.576
#> 2      patell  0.046                  0.194                      0.540
#> 3         bmp  0.042                  0.050                      0.574
#> 4          kp  0.044                  0.046                      0.054
#> 5     corrado  0.042                  0.102                      0.044
#> 6    gen_sign  0.042                  0.060                      0.504
#> 7       grank  0.038                  0.062                      0.068
#> 8       crude  0.046                  0.178                      0.046
#> 9        sign  0.058                  0.074                      0.528
#> 10 skew_adj_t  0.048                  0.080                      0.590
```

With 500 replications, the Monte Carlo standard error of a 5% rejection
rate is about 1%, so rates between 3% and 7% are consistent with correct
size.

- **Normal returns.** Every test is close to 5%.
- **Event-induced variance and fat tails.** Patell (19%) and the crude
  dependence adjustment (18%) over-reject, as Boehmer, Musumeci and
  Poulsen
  1991. found, because both use only estimation-window variance; Corrado
        rejects 10%. The cross-sectional tests (t, BMP, KP), the
        generalized sign test and the generalized rank test, which
        Kolari and Pynnonen (2011) designed for this case, stay within
        about two Monte Carlo standard errors of 5%.
- **Clustered, correlated events.** Every test that ignores
  cross-correlation over-rejects badly: t, Patell, BMP, sign,
  generalized sign and the skewness-adjusted t reject 50% to 60% of the
  time. KP (5.4%), crude (4.6%), Corrado (4.4%) and generalized rank
  (6.8%) are close to nominal, as claimed in
  [`vignette("choosing-a-test")`](https://mikenguyen13.github.io/eventstudyfin/articles/choosing-a-test.md).

Power (rejection rates with an abnormal return) is in the plot. Under
fat tails, the rank tests keep more power than the parametric
cross-sectional tests: at a 1% abnormal return, grank rejects 86% of the
time, BMP 77% and t 68%.

``` r

library(ggplot2)
ggplot(bw_results, aes(abnormal, rejection_rate, colour = test)) +
  geom_hline(yintercept = 0.05, linetype = "dashed", colour = "grey40") +
  geom_line() + geom_point() +
  facet_wrap(~scenario, ncol = 2) +
  labs(x = "Abnormal return on day 0", y = "Rejection rate (5% test)",
       title = "Size and power, 500 replications of 50 events") +
  theme_minimal()
```

![Rejection rates of each test against the injected abnormal return, one
panel per scenario, with the 5% nominal size
marked.](validation_files/figure-html/unnamed-chunk-4-1.png)

The test suite repeats smaller versions of these checks on every build
(`tests/testthat/test-review-fixes.R`): under clustering with
correlation 0.2, KP, crude, Corrado and generalized rank must reject at
most 11% and BMP more than 15%; with event-day variance tripled, BMP, t
and generalized rank must stay at most 11% and Patell above 15%.

Run your own variant, for example with weaker correlation:

``` r

es_brown_warner(n_sims = 500, abnormal = c(0, 0.01), clustered = TRUE,
                cross_correlation = 0.1, seed = 1)
```

## 4. Control-firm estimators against reference packages

The control-firm models of Goldsmith-Pinkham and Lyu (2025) are checked
against independent implementations, for one treated firm and the same
control panel (`tests/testthat/test-causal.R`):

- `"synth"` against non-negative least squares from the `nnls` package
  (Lawson-Hanson active set): event-window abnormal returns agree to
  $`10^{-6}`$;
- `"sdid"` against `synthdid::synthdid_estimate()` (Arkhangelsky et al.
  2021): the average event-window abnormal return equals the SDID
  estimate to $`10^{-5}`$, including the Frank-Wolfe solver, its
  sparsification step and the default regularisation;
- `"gsynth"` against `gsynth::gsynth()` with a fixed number of factors
  (0 and 2): abnormal returns agree to $`10^{-8}`$;
- `"control"`, `"did"`, the event-date clustered test and the cohort
  weights of
  [`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md)
  against hand computations.

Bias and coverage of every model under factor-model misspecification are
in
[`vignette("causal-event-studies")`](https://mikenguyen13.github.io/eventstudyfin/articles/causal-event-studies.md).

## References

Arkhangelsky, D., Athey, S., Hirshberg, D. A., Imbens, G. W., and Wager,
S. (2021). Synthetic difference-in-differences. *American Economic
Review*, 111(12), 4088-4118.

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

Goldsmith-Pinkham, P., and Lyu, T. (2025). Causal inference in financial
event studies. arXiv:2511.15123.

Kolari, J. W., and Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025.

Kolari, J. W., and Pynnonen, S. (2011). Nonparametric rank tests for
event studies. *Journal of Empirical Finance*, 18(5), 953-971.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

Patell, J. M. (1976). Corporate forecasts of earnings per share and
stock price behavior. *Journal of Accounting Research*, 14(2), 246-276.
