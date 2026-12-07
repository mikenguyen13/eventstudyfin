# Event-study test statistics

Test statistics are objects of class `es_test_method`, passed to
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
by name (`test = "bmp"`) or as objects. Each returns a statistic and its
reference distribution;
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
computes the p-value for the requested alternative. Write your own with
[`es_test_method()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_method.md).

## Usage

``` r
es_test_t()

es_test_crude()

es_test_patell()

es_test_bmp()

es_test_kp(overlap = FALSE)

es_test_pw()

es_test_egls(type = c("t", "z"))

es_test_lamb()

es_test_sq()

es_test_corrado()

es_test_sign()

es_test_gen_sign()

es_test_grank(type = c("t", "z"))

es_test_skew_adj_t()

es_test_cluster()

es_test_adj_patell()

es_test_wilcoxon()

es_test_cz_sign()

es_test_hall()

es_test_permutation(n_perm = 9999L, seed = 1L, B = deprecated())

es_test_crs(n_perm = 9999L, seed = 1L)

es_test_dutta()

es_test_pooled()

es_test_fama_macbeth()
```

## Arguments

- overlap:

  For `es_test_kp()`: weight each pair's correlation by the overlap of
  the two test windows (`"kp_overlap"`, Kolari, Pape and Pynnonen 2018)?
  Default `FALSE` (`"kp"`).

- type:

  For `es_test_grank()`: `"t"` (GRANK-T, default, `"grank"`) or `"z"`
  (GRANK-Z, `"grank_z"`). For `es_test_egls()`: `"t"` (unconditional,
  default, `"egls"`) or `"z"` (conditional, `"egls_z"`).

- n_perm:

  Number of sign-flip draws for `es_test_permutation()` and
  `es_test_crs()` (which enumerates all sign changes when there are no
  more than `n_perm`).

- seed:

  Seed for the draws (restored afterwards), so results are reproducible.

- B:

  **\[deprecated\]** Use `n_perm`.

## Value

An `es_test_method` object.

## Details

Notation: \\N\\ events, \\CAR_i\\ over a window of \\L\\ days, \\SCAR_i
= CAR_i/\hat\sigma(CAR_i)\\ using the exact prediction-error variance
(see
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)),
\\df_i\\ residual degrees of freedom of the event's estimation
regression, \\T\\ the estimation-window length.

|  |  |  |  |
|----|----|----|----|
| name | statistic | null distribution | robust to |
| `"t"` | \\\overline{CAR}/(s\_{CAR}/\sqrt N)\\ | \\t\_{N-1}\\ | event-induced variance |
| `"crude"` | \\\overline{CAR}/(\sqrt L\\ s\_{AAR})\\, \\s\_{AAR}\\ from estimation-window AARs | \\t\_{T-1}\\ | cross-correlation (same-date events) |
| `"patell"` | \\\sum_i SCAR_i / \sqrt{\sum_i df_i/(df_i-2)}\\ | \\N(0,1)\\ | heteroskedasticity across firms |
| `"bmp"` | \\\overline{SCAR}/(s\_{SCAR}/\sqrt N)\\ | \\t\_{N-1}\\ | \+ event-induced variance |
| `"kp"` | BMP \\\times\sqrt{(1-\bar r)/(1+(N-1)\bar r)}\\ | \\t\_{N-1}\\ | \+ cross-correlation |
| `"kp_overlap"` | as `"kp"`, \\\bar r\\ over the days event windows share | \\t\_{N-1}\\ | \+ partially overlapping windows |
| `"pw"` | precision-weighted CAAR over its cross-sectional standard error | \\t\_{N-1}\\ | heteroskedasticity across firms, event-induced variance |
| `"egls"` | EGLS mean \\\widehat{CAR}\\ over \\\sqrt{\sum_i w_i(CAR_i-\widehat{CAR})^2/((N-1)\sum_i w_i)}\\, \\w_i = 1/\hat\sigma^2(CAR_i)\\ | \\t\_{N-1}\\ | heteroskedasticity across firms, event-induced variance |
| `"egls_z"` | \\\widehat{CAR}\sqrt{\sum_i w_i}\\ | \\N(0,1)\\ | heteroskedasticity across firms |
| `"lamb"` | \\\sum\_{t\in w} z_t/\sqrt L\\, \\z_t = \overline{AR}\_t/(s\_{AAR}\sqrt{\bar c_t})\\ | \\N(0,1)\\ | cross-correlation (same-date events) |
| `"corrado"` | \\\sum\_{t\in w}\bar U_t/(\sqrt L\\ S_U)\\ | \\N(0,1)\\ | non-normality |
| `"sign"` | \\(w - N/2)/\sqrt{N/4}\\ | \\N(0,1)\\ | non-normality |
| `"gen_sign"` | \\(w - N\hat p)/\sqrt{N\hat p(1-\hat p)}\\ | \\N(0,1)\\ | non-normality, skewness |
| `"grank"` | \\Z\sqrt{(T-2)/(T-1-Z^2)}\\ | \\t\_{T-2}\\ | non-normality, event-induced variance, multi-day CARs |
| `"grank_z"` | \\Z\\ of `"grank"` | \\N(0,1)\\ | as `"grank"` |
| `"sq"` | rank of \\\overline{CAR}\\ among estimation-window portfolio CARs of the same length | empirical (as normal z) | non-normality, few events, a single event |
| `"cluster"` | \\\overline{CAR}/se\_{CR}\\, \\se\_{CR}\\ clustered by event date | \\t\_{G-1}\\ | cross-correlation of same-date events |
| `"skew_adj_t"` | \\\sqrt N (S + \hat\gamma S^2/3 + \hat\gamma/(6N))\\ | \\N(0,1)\\ | skewness (BHAR) |
| `"adj_patell"` | Patell \\/\sqrt{1+(N-1)\bar r}\\ | \\N(0,1)\\ | heteroskedasticity + cross-correlation |
| `"cz_sign"` | \\\sum\_{t\in w}\bar G_t/(\sqrt L\\ S_G)\\, \\G\_{it}=\mathrm{sign}(U\_{it})\\ | \\N(0,1)\\ | non-normality, outliers |
| `"wilcoxon"` | signed-rank \\(W^+ - N(N+1)/4)/\sigma_W\\ | \\N(0,1)\\ | non-normality (symmetric) |
| `"hall"` | \\\sqrt N (S + \hat\gamma S^2/3 + \hat\gamma^2 S^3/27 + \hat\gamma/(6N))\\ | \\N(0,1)\\ | skewness |
| `"permutation"` | sign-flip permutation of the t statistic | exact (as normal z) | non-normality (symmetric) |
| `"dutta"` | pooled mean abnormal standardised return, two-way (date, firm) clustered | \\t\_{G-1}\\ | cross-correlation, volatility clustering (long horizons) |
| `"date_portfolio"` | \\\sum_g SCAR_g/\sqrt{\sum_g df_g/(df_g-2)}\\, one portfolio per event date | \\N(0,1)\\; \\t\_{T-1}\\ for one date | cross-correlation of same-date events, heteroskedasticity across dates |
| `"crs"` | t statistic of the \\q\\ event-date mean CARs, against its \\2^q\\ sign changes | exact randomization (as normal z) | cross-correlation of same-date events, few event dates, heteroskedasticity across dates |
| `"pooled"` | mean of the event-period ARs in the window over its standard error clustered by calendar date | \\t\_{G-1}\\ | cross-correlation, heteroskedasticity (long horizons) |
| `"fama_macbeth"` | \\\bar a/(s_a/\sqrt{G})\\, \\a_g\\ the mean AR of the events on calendar date \\g\\ | \\t\_{G-1}\\ | cross-correlation, heteroskedasticity (long horizons) |

Details:

- **t** (cross-sectional): uses only the cross-section of CARs, so it is
  robust to event-induced variance but not to cross-sectional
  correlation.

- **crude**: Brown and Warner's (1980, 1985) crude dependence
  adjustment; \\s\_{AAR}\\ is the time-series standard deviation of the
  average residual over the estimation window, so it absorbs
  cross-sectional correlation when events share calendar dates.

- **patell**: Patell (1976) standardised-residual test; each \\SCAR_i\\
  is \\t\_{df_i}\\ under the null with variance \\df_i/(df_i-2)\\.

- **bmp**: Boehmer, Musumeci and Poulsen (1991) standardised
  cross-sectional test.

- **kp**: Kolari and Pynnonen (2010) adjustment of BMP for average
  cross-correlation \\\bar r\\ of estimation-window residuals (see
  [`residual_correlation()`](https://mikenguyen13.github.io/eventstudyfin/reference/residual_correlation.md)).
  Whenever dates are available, residuals are aligned by calendar date,
  so partially clustered samples get the correlation of the days they
  actually share. Pairs sharing fewer than `min(30, estimation length)`
  dates contribute \\r\_{ij}=0\\. Without dates (event-time layout)
  residuals are aligned by relative day, which treats events as fully
  clustered. If \\1 + (N-1)\bar r \le 0\\ the adjustment is undefined,
  and the statistic is `NA` with a warning.

- **kp_overlap**: Kolari, Pape and Pynnonen (2018). Two CARs are
  correlated only through the days their windows share, so each pair's
  residual correlation is scaled by its overlap, \\\bar r =
  \overline{r\_{ij}\\\tau\_{ij}/\sqrt{L_iL_j}}\\ with \\\tau\_{ij}\\ the
  calendar days the two test windows have in common (the quantity
  [`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
  reports). With all windows on the same dates it equals `"kp"`; with no
  overlap it is BMP. `"kp"` instead uses the correlation of all pairs,
  which over-corrects when events are spread over time.

- **pw**: precision-weighted CAAR \\\sum_i w_i CAR_i\\ with \\w_i
  \propto 1/\hat\sigma^2(CAR_i)\\, the efficient estimator when CAR
  variances differ across firms (the weighting implicit in the Patell
  test), divided by its cross-sectional standard error
  \\\sqrt{N/(N-1)\sum_i w_i^2 (CAR_i - \sum_j w_j CAR_j)^2}\\, which
  stays valid under event-induced variance. Its `estimate` is the
  precision-weighted CAAR.

- **egls**, **egls_z**: Sanders and Robins (1991) estimated generalised
  least squares mean, the same precision-weighted CAAR as `"pw"`, with
  the formulas restated by Ryan, Besley and Lee (2000). `"egls_z"`
  (conditional) takes \\1/\sum_i w_i\\ as its variance, which assumes
  the event leaves each firm's variance unchanged. `"egls"`
  (unconditional) estimates the variance from the weighted cross-section
  of CARs, so a variance increase on the event day (Sanders and Robins'
  information effect) is not mistaken for a shift in the mean (their
  wealth effect). `"pw"` differs only in using a heteroskedasticity-
  robust standard error instead of one proportional to \\1/\sum_i w_i\\.

- **lamb**: the Lamb (1995) portfolio test for events that share a date,
  as implemented in the estudy2 package (Rudnytskyi 2021), which it
  matches to machine precision: each day's average abnormal return over
  \\s\_{AAR}\\, the estimation-window standard deviation of the average
  residual (as in `"crude"`), and over \\\sqrt{\bar c_t}\\, the average
  prediction-error correction \\\hat\sigma^2(AR\_{it})/\hat\sigma^2_i\\
  (\\1 + 1/T + (R\_{mt}-\bar R_m)^2/\sum\_\tau (R\_{m\tau}-\bar R_m)^2\\
  for the market model). Multi-day windows sum the daily \\z_t\\ over
  \\\sqrt L\\, treating days as independent. estudy2 notes that this
  statistic does not appear in the sources Lamb cites, and Lamb's own
  derivation is not public, so prefer `"crude"` or `"date_portfolio"`
  unless you need to reproduce studies that report it.

- **corrado**: Corrado (1989) rank test using the Corrado and
  Zivney (1992) uniform ranks \\U\_{it} = rank\_{it}/(T_i+1) - 1/2\\
  over the estimation and event windows, \\\bar U_t\\ the
  cross-sectional mean on day \\t\\ and \\S_U = \sqrt{T^{-1}\sum_t
  (N_t/N)\bar U_t^2}\\ (the \\N_t/N\\ weight only matters for unbalanced
  data); multi-day windows follow Cowan (1992).

- **sign**: \\w\\ = number of positive CARs, null proportion 1/2.

- **gen_sign**: Cowan (1992) generalized sign test, \\\hat p\\ the
  average fraction of positive estimation-window abnormal returns.

- **grank**: Kolari and Pynnonen (2011) generalized rank test. The CAR
  is treated as one day: \\SCAR_i^\* = SCAR_i/s\_{SCAR}\\ is ranked
  together with the estimation-window standardised residuals; \\Z = \bar
  U_0/S\_{\bar U}\\, \\S\_{\bar U}^2 = T^{-1}\sum_t (N_t/N)\bar U_t^2\\.
  `"grank_z"` reports \\Z\\ itself against \\N(0,1)\\ (their GRANK-Z;
  the t transformation is GRANK-T).

- **sq**: Gelbach, Helland and Klick (2013) sample-quantile test, built
  for one event or a few, where no central limit theorem applies. The
  null distribution is empirical: every \\L\\-day window of the
  estimation period gives one CAR per event, averaged across events at
  the same relative position (the estimation-period counterpart of
  \\\overline{CAR}\\). The upper-tail p-value \\p = (1 +
  \\\\\overline{CAR}\_s \ge \overline{CAR}\\)/(1 + S)\\ over the \\S\\
  windows is reported as \\z = \Phi^{-1}(1-p)\\, so every alternative
  works; with \\S\\ windows the smallest attainable two-sided p-value is
  \\2/(S+1)\\. Valid when abnormal returns are stationary, so the
  estimation window must be long relative to \\L\\.

- **cluster**: cross-sectional t with CR1 standard errors clustered by
  the event's trading date (\\G\\ dates), so events on the same date,
  which share market and omitted-factor shocks, are not treated as
  independent; Goldsmith-Pinkham and Lyu (2025, Remark 2) recommend
  clustering on event timing. `NA` (with a warning) for one date.

- **skew_adj_t**: Johnson (1978) skewness-adjusted t as used for BHAR by
  Lyon, Barber and Tsai (1999); \\S = \bar x / s_x\\, \\\hat\gamma\\ the
  sample skewness. Their bootstrapped version is
  [`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md)
  with `method = "skew_adj"`.

- **adj_patell**: Kolari and Pynnonen (2010) adjustment of the Patell
  statistic for the average cross-correlation \\\bar r\\ (as for
  `"kp"`).

- **cz_sign**: Corrado and Zivney (1992) sign test: the sign of each
  abnormal return relative to the event's median over the estimation and
  event windows, standardised like the Corrado rank test; multi-day
  windows follow Cowan (1992).

- **wilcoxon**: Wilcoxon signed-rank test of the event-level measures
  (zeros dropped, tie-corrected normal approximation, as
  `wilcox.test(correct = FALSE)`); its `estimate` is the median. It
  tests CARs or BHARs, not a single averaged CAAR.

- **hall**: Hall (1992) transformation, which adds the cubic term that
  keeps the skewness correction monotone; \\\hat\gamma\\ is the
  bias-corrected sample skewness.

- **permutation**: randomisation test under a symmetric null: the signs
  of the CARs are flipped at random (`n_perm` draws, fixed `seed`) and
  the studentised mean compared with its permutation distribution. The
  upper-tail p-value \\p\\ is reported as \\z = \Phi^{-1}(1-p)\\, so
  every alternative works. Use `es_test_permutation()` to change
  `n_perm`.

- **dutta**: Dutta, Knif, Kolari and Pynnonen (2018) long-horizon test.
  Over the test window each event's log return and log expected
  (benchmark) return are divided by their own standard deviation, and
  their difference, the abnormal standardised return, is averaged over
  all event-days; the standard error is clustered by calendar date and
  firm (CR1), \\G\\ the smaller number of clusters. `estimate` is the
  mean ASR, not a CAR. Validated against crseEventStudy's reference
  values. Built for long horizons: over a few days the window standard
  deviation absorbs the jump being tested, so power is low.

- **date_portfolio**: the portfolio approach (Jaffe 1974) applied to
  each event date: events sharing a trading date form one equal-weighted
  portfolio, whose CAR is standardised by \\\sqrt L\\ times the
  time-series standard deviation of its estimation-window average
  residual (Brown and Warner's crude dependence adjustment, computed per
  date); the \\G\\ portfolio statistics are then combined as in the
  Patell test. Correlation between events on the same date is absorbed
  by the portfolio; portfolios on different dates are treated as
  independent. With a single event date it is the `"crude"` test.

- **crs**: Canay, Romano and Shaikh (2017) randomization test with event
  dates as clusters. Events on one date share market shocks, so each of
  the \\q\\ dates gives one estimate \\S_j\\, the mean CAR of its
  events, and \\t = \sqrt q\\ \bar S / s_S\\ is compared with its values
  over all \\2^q\\ sign changes of the \\S_j\\ (enumerated when \\2^q
  \le\\ `n_perm`, otherwise `n_perm` random sign changes drawn with
  `seed`). Valid however few the dates, provided the date estimates are
  independent across dates and (approximately) symmetric about zero
  under the null; their variances may differ. The two-sided p-value
  \\p\\ is reported as \\z = \mathrm{sign}(t)\\\Phi^{-1}(1 - p/2)\\, so
  every alternative works; as the smallest attainable p-value is
  \\2/2^q\\ (\\1/2^q\\ one-sided), a 5% test can reject only with at
  least 6 dates (5 one-sided). Its `estimate` is the mean of the date
  means. `NA` (with a warning) for one date. Use `es_test_crs()` to
  change `n_perm` or `seed`.

- **pooled**: every abnormal return of an event in the window (one per
  event and period, e.g. event-month) counts once; their mean is tested
  with CR1 standard errors clustered by calendar date (Petersen 2009),
  so events sharing a month are not treated as independent.
  Bessembinder, Cooper and Zhang (2019) test long-run monthly abnormal
  returns this way. Serial correlation of one event's abnormal returns
  is ignored.

- **fama_macbeth**: the abnormal returns of the events on each calendar
  date are averaged, and the time-series mean of these \\G\\ averages is
  tested with its time-series standard error (Fama and MacBeth 1973):
  each period counts once however many events it holds, while `"pooled"`
  gives busy periods more weight. Bessembinder, Cooper and Zhang (2019)
  report both.

  For both, `estimate` is the mean abnormal return per period (e.g. per
  month), not a CAR, and both need calendar dates.

The Corrado rank test above is also the cumulative rank test of Campbell
and Wasley (1993) and Cowan (1992) with the Corrado and Zivney (1992)
scaling for missing returns, as written by Kolari and Pynnonen (2011);
it is not offered twice.

A jackknife test is not offered: the jackknife standard error of a mean
equals \\s/\sqrt N\\, so a jackknifed CAAR test is the `"t"` test.

## References

Bessembinder, H., Cooper, M. J., & Zhang, F. (2019).
Characteristic-based benchmark returns and corporate events. *Review of
Financial Studies*, 32(1), 75-125.
[doi:10.1093/rfs/hhy037](https://doi.org/10.1093/rfs/hhy037)

Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.

Brown, S. J., & Warner, J. B. (1980). Measuring security price
performance. *Journal of Financial Economics*, 8(3), 205-258.

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Campbell, C. J., & Wasley, C. E. (1993). Measuring security price
performance using daily NASDAQ returns. *Journal of Financial
Economics*, 33(1), 73-92.

Canay, I. A., Romano, J. P., & Shaikh, A. M. (2017). Randomization tests
under an approximate symmetry assumption. *Econometrica*, 85(3),
1013-1030. [doi:10.3982/ECTA13081](https://doi.org/10.3982/ECTA13081)

Corrado, C. J. (1989). A nonparametric test for abnormal security-price
performance in event studies. *Journal of Financial Economics*, 23(2),
385-395.

Corrado, C. J., & Zivney, T. L. (1992). The specification and power of
the sign test in event study hypothesis tests using daily stock returns.
*Journal of Financial and Quantitative Analysis*, 27(3), 465-478.

Cowan, A. R. (1992). Nonparametric event study tests. *Review of
Quantitative Finance and Accounting*, 2(4), 343-358.

Dutta, A., Knif, J., Kolari, J. W., & Pynnonen, S. (2018). A robust and
powerful test of abnormal stock returns in long-horizon event studies.
*Journal of Empirical Finance*, 47, 1-24.

Fama, E. F., & MacBeth, J. D. (1973). Risk, return, and equilibrium:
Empirical tests. *Journal of Political Economy*, 81(3), 607-636.

Fisher, R. A. (1935). *The Design of Experiments*. Oliver and Boyd.

Gelbach, J. B., Helland, E., & Klick, J. (2013). Valid inference in
single-firm, single-event studies. *American Law and Economics Review*,
15(2), 495-541.

Hall, P. (1992). On the removal of skewness by transformation. *Journal
of the Royal Statistical Society: Series B*, 54(1), 221-228.

Jaffe, J. F. (1974). Special information and insider trading. *Journal
of Business*, 47(3), 410-428.

Johnson, N. J. (1978). Modified t tests and confidence intervals for
asymmetrical populations. *Journal of the American Statistical
Association*, 73(363), 536-544.

Kolari, J. W., Pape, B., & Pynnonen, S. (2018). Event study testing with
cross-sectional correlation due to partially overlapping event windows.
SSRN working paper 3167271.
[doi:10.2139/ssrn.3167271](https://doi.org/10.2139/ssrn.3167271)

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025.

Kolari, J. W., & Pynnonen, S. (2011). Nonparametric rank tests for event
studies. *Journal of Empirical Finance*, 18(5), 953-971.

Lamb, R. P. (1995). An exposure-based analysis of property-liability
insurer stock values around Hurricane Andrew. *Journal of Risk and
Insurance*, 62(1), 111-123.
[doi:10.2307/253695](https://doi.org/10.2307/253695)

Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
165-201.

Patell, J. M. (1976). Corporate forecasts of earnings per share and
stock price behavior: Empirical tests. *Journal of Accounting Research*,
14(2), 246-276.

Petersen, M. A. (2009). Estimating standard errors in finance panel data
sets: Comparing approaches. *Review of Financial Studies*, 22(1),
435-480.

Romano, J. P. (1990). On the behavior of randomization tests without a
group invariance assumption. *Journal of the American Statistical
Association*, 85(411), 686-692.

Rudnytskyi, I. (2021). estudy2: An implementation of parametric and
nonparametric event study. R package version 0.10.0, archived from CRAN.

Ryan, P. A., Besley, S., & Lee, H. W. (2000). An empirical analysis of
reactions to dividend policy changes for NASDAQ firms. *Journal of
Financial and Strategic Decisions*, 13(1), 35-44.

Sanders, R. W., Jr., & Robins, R. P. (1991). Discriminating between
wealth and information effects in event studies in accounting and
finance research. *Review of Quantitative Finance and Accounting*, 1(3),
307-329. [doi:10.1007/BF02408383](https://doi.org/10.1007/BF02408383)

Wilcoxon, F. (1945). Individual comparisons by ranking methods.
*Biometrics Bulletin*, 1(6), 80-83.

## See also

Other tests:
[`es_default_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_default_tests.md),
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md),
[`es_joint`](https://mikenguyen13.github.io/eventstudyfin/reference/es_joint.md),
[`es_list_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_tests.md),
[`residual_correlation()`](https://mikenguyen13.github.io/eventstudyfin/reference/residual_correlation.md)

## Examples

``` r
es_list_tests()
#> # A tibble: 28 × 5
#>    name       label                           measures  source   reference      
#>    <chr>      <chr>                           <chr>     <chr>    <chr>          
#>  1 t          Cross-sectional t               car, bhar built-in Brown and Warn…
#>  2 crude      Crude dependence adjustment     car       built-in Brown and Warn…
#>  3 patell     Patell standardised residual    car       built-in Patell (1976)  
#>  4 cluster    Event-date clustered t          car, bhar built-in Goldsmith-Pink…
#>  5 bmp        Boehmer-Musumeci-Poulsen        car       built-in Boehmer, Musum…
#>  6 kp         Kolari-Pynnonen adjusted BMP    car       built-in Kolari and Pyn…
#>  7 adj_patell Kolari-Pynnonen adjusted Patell car       built-in Kolari and Pyn…
#>  8 corrado    Corrado rank                    car       built-in Corrado (1989)…
#>  9 cz_sign    Corrado-Zivney sign             car       built-in Corrado and Zi…
#> 10 sign       Sign                            car, bhar built-in Cowan (1992)   
#> # ℹ 18 more rows
es_test_bmp()
#> <es_test_method> bmp: Boehmer-Musumeci-Poulsen
#>   Measures: car
#>   Reference: Boehmer, Musumeci and Poulsen (1991)
```
