#' Event-study test statistics
#'
#' Test statistics are objects of class `es_test_method`, passed to
#' [es_test()] by name (`test = "bmp"`) or as objects. Each returns a
#' statistic and its reference distribution; [es_test()] computes the
#' p-value for the requested alternative. Write your own with
#' [es_test_method()].
#'
#' Notation: \eqn{N} events, \eqn{CAR_i} over a window of \eqn{L} days,
#' \eqn{SCAR_i = CAR_i/\hat\sigma(CAR_i)} using the exact prediction-error
#' variance (see [es_car()]), \eqn{df_i} residual degrees of freedom of the
#' event's estimation regression, \eqn{T} the estimation-window length.
#'
# nolint start: line_length_linter.
#' | name | statistic | null distribution | robust to |
#' |---|---|---|---|
#' | `"t"` | \eqn{\overline{CAR}/(s_{CAR}/\sqrt N)} | \eqn{t_{N-1}} | event-induced variance |
#' | `"crude"` | \eqn{\overline{CAR}/(\sqrt L\, s_{AAR})}, \eqn{s_{AAR}} from estimation-window AARs | \eqn{t_{T-1}} | cross-correlation (same-date events) |
#' | `"patell"` | \eqn{\sum_i SCAR_i / \sqrt{\sum_i df_i/(df_i-2)}} | \eqn{N(0,1)} | heteroskedasticity across firms |
#' | `"bmp"` | \eqn{\overline{SCAR}/(s_{SCAR}/\sqrt N)} | \eqn{t_{N-1}} | + event-induced variance |
#' | `"kp"` | BMP \eqn{\times\sqrt{(1-\bar r)/(1+(N-1)\bar r)}} | \eqn{t_{N-1}} | + cross-correlation |
#' | `"kp_overlap"` | as `"kp"`, \eqn{\bar r} over the days event windows share | \eqn{t_{N-1}} | + partially overlapping windows |
#' | `"pw"` | precision-weighted CAAR over its cross-sectional standard error | \eqn{t_{N-1}} | heteroskedasticity across firms, event-induced variance |
#' | `"egls"` | EGLS mean \eqn{\widehat{CAR}} over \eqn{\sqrt{\sum_i w_i(CAR_i-\widehat{CAR})^2/((N-1)\sum_i w_i)}}, \eqn{w_i = 1/\hat\sigma^2(CAR_i)} | \eqn{t_{N-1}} | heteroskedasticity across firms, event-induced variance |
#' | `"egls_z"` | \eqn{\widehat{CAR}\sqrt{\sum_i w_i}} | \eqn{N(0,1)} | heteroskedasticity across firms |
#' | `"lamb"` | \eqn{\sum_{t\in w} z_t/\sqrt L}, \eqn{z_t = \overline{AR}_t/(s_{AAR}\sqrt{\bar c_t})} | \eqn{N(0,1)} | cross-correlation (same-date events) |
#' | `"corrado"` | \eqn{\sum_{t\in w}\bar U_t/(\sqrt L\, S_U)} | \eqn{N(0,1)} | non-normality |
#' | `"sign"` | \eqn{(w - N/2)/\sqrt{N/4}} | \eqn{N(0,1)} | non-normality |
#' | `"gen_sign"` | \eqn{(w - N\hat p)/\sqrt{N\hat p(1-\hat p)}} | \eqn{N(0,1)} | non-normality, skewness |
#' | `"grank"` | \eqn{Z\sqrt{(T-2)/(T-1-Z^2)}} | \eqn{t_{T-2}} | non-normality, event-induced variance, multi-day CARs |
#' | `"grank_z"` | \eqn{Z} of `"grank"` | \eqn{N(0,1)} | as `"grank"` |
#' | `"sq"` | rank of \eqn{\overline{CAR}} among estimation-window portfolio CARs of the same length | empirical (as normal z) | non-normality, few events, a single event |
#' | `"cluster"` | \eqn{\overline{CAR}/se_{CR}}, \eqn{se_{CR}} clustered by event date | \eqn{t_{G-1}} | cross-correlation of same-date events |
#' | `"skew_adj_t"` | \eqn{\sqrt N (S + \hat\gamma S^2/3 + \hat\gamma/(6N))} | \eqn{N(0,1)} | skewness (BHAR) |
#' | `"adj_patell"` | Patell \eqn{/\sqrt{1+(N-1)\bar r}} | \eqn{N(0,1)} | heteroskedasticity + cross-correlation |
#' | `"cz_sign"` | \eqn{\sum_{t\in w}\bar G_t/(\sqrt L\, S_G)}, \eqn{G_{it}=\mathrm{sign}(U_{it})} | \eqn{N(0,1)} | non-normality, outliers |
#' | `"wilcoxon"` | signed-rank \eqn{(W^+ - N(N+1)/4)/\sigma_W} | \eqn{N(0,1)} | non-normality (symmetric) |
#' | `"hall"` | \eqn{\sqrt N (S + \hat\gamma S^2/3 + \hat\gamma^2 S^3/27 + \hat\gamma/(6N))} | \eqn{N(0,1)} | skewness |
#' | `"permutation"` | sign-flip permutation of the t statistic | exact (as normal z) | non-normality (symmetric) |
#' | `"dutta"` | pooled mean abnormal standardised return, two-way (date, firm) clustered | \eqn{t_{G-1}} | cross-correlation, volatility clustering (long horizons) |
#' | `"date_portfolio"` | \eqn{\sum_g SCAR_g/\sqrt{\sum_g df_g/(df_g-2)}}, one portfolio per event date | \eqn{N(0,1)}; \eqn{t_{T-1}} for one date | cross-correlation of same-date events, heteroskedasticity across dates |
#' | `"crs"` | t statistic of the \eqn{q} event-date mean CARs, against its \eqn{2^q} sign changes | exact randomization (as normal z) | cross-correlation of same-date events, few event dates, heteroskedasticity across dates |
#' | `"pooled"` | mean of the event-period ARs in the window over its standard error clustered by calendar date | \eqn{t_{G-1}} | cross-correlation, heteroskedasticity (long horizons) |
#' | `"fama_macbeth"` | \eqn{\bar a/(s_a/\sqrt{G})}, \eqn{a_g} the mean AR of the events on calendar date \eqn{g} | \eqn{t_{G-1}} | cross-correlation, heteroskedasticity (long horizons) |
# nolint end
#'
#' Details:
#'
#' * **t** (cross-sectional): uses only the cross-section of CARs, so it is
#'   robust to event-induced variance but not to cross-sectional correlation.
#'   With `es_test(weights = )` it is the `"pw"` statistic with the user's
#'   weights in place of precision weights.
#' * **crude**: Brown and Warner's (1980, 1985) crude dependence adjustment;
#'   \eqn{s_{AAR}} is the time-series standard deviation of the average
#'   residual over the estimation window, so it absorbs cross-sectional
#'   correlation when events share calendar dates. With weights, the
#'   average residual is that of the weighted portfolio of the tested
#'   events, over the members with a residual that day.
#' * **patell**: Patell (1976) standardised-residual test; each
#'   \eqn{SCAR_i} is \eqn{t_{df_i}} under the null with variance
#'   \eqn{df_i/(df_i-2)}.
#' * **bmp**: Boehmer, Musumeci and Poulsen (1991) standardised
#'   cross-sectional test.
#' * **kp**: Kolari and Pynnonen (2010) adjustment of BMP for average
#'   cross-correlation \eqn{\bar r} of estimation-window residuals (see
#'   [residual_correlation()]). Whenever dates are available, residuals are
#'   aligned by calendar date, so partially clustered samples get the
#'   correlation of the days they actually share. Pairs sharing fewer than
#'   `min(30, estimation length)` dates contribute \eqn{r_{ij}=0}. Without
#'   dates (event-time layout) residuals are aligned by relative day, which
#'   treats events as fully clustered. If \eqn{1 + (N-1)\bar r \le 0} the
#'   adjustment is undefined, and the statistic is `NA` with a warning.
#' * **kp_overlap**: Kolari, Pape and Pynnonen (2018). Two CARs are
#'   correlated only through the days their windows share, so each pair's
#'   residual correlation is scaled by its overlap,
#'   \eqn{\bar r = \overline{r_{ij}\,\tau_{ij}/\sqrt{L_iL_j}}} with
#'   \eqn{\tau_{ij}} the calendar days the two test windows have in common
#'   (the quantity [es_diagnose()] reports). With all windows on the same
#'   dates it equals `"kp"`; with no overlap it is BMP. `"kp"` instead uses
#'   the correlation of all pairs, which over-corrects when events are
#'   spread over time.
#' * **pw**: precision-weighted CAAR
#'   \eqn{\sum_i w_i CAR_i} with \eqn{w_i \propto 1/\hat\sigma^2(CAR_i)},
#'   the efficient estimator when CAR variances differ across firms (the
#'   weighting implicit in the Patell test), divided by its cross-sectional
#'   standard error \eqn{\sqrt{N/(N-1)\sum_i w_i^2 (CAR_i - \sum_j w_j
#'   CAR_j)^2}}, which stays valid under event-induced variance. Its
#'   `estimate` is the precision-weighted CAAR.
#' * **egls**, **egls_z**: Sanders and Robins (1991) estimated generalised
#'   least squares mean, the same precision-weighted CAAR as `"pw"`, with
#'   the formulas restated by Ryan, Besley and Lee (2000). `"egls_z"`
#'   (conditional) takes \eqn{1/\sum_i w_i} as its variance, which assumes
#'   the event leaves each firm's variance unchanged. `"egls"`
#'   (unconditional) estimates the variance from the weighted cross-section
#'   of CARs, so a variance increase on the event day (Sanders and Robins'
#'   information effect) is not mistaken for a shift in the mean (their
#'   wealth effect). `"pw"` differs only in using a heteroskedasticity-
#'   robust standard error instead of one proportional to \eqn{1/\sum_i
#'   w_i}.
#' * **lamb**: the Lamb (1995) portfolio test for events that share a date,
#'   as implemented in the estudy2 package (Rudnytskyi 2021), which it
#'   matches to machine precision: each day's average abnormal return over
#'   \eqn{s_{AAR}}, the estimation-window standard deviation of the average
#'   residual (as in `"crude"`), and over \eqn{\sqrt{\bar c_t}}, the average
#'   prediction-error correction \eqn{\hat\sigma^2(AR_{it})/\hat\sigma^2_i}
#'   (\eqn{1 + 1/T + (R_{mt}-\bar R_m)^2/\sum_\tau (R_{m\tau}-\bar R_m)^2}
#'   for the market model). Multi-day windows sum the daily \eqn{z_t} over
#'   \eqn{\sqrt L}, treating days as independent. estudy2 notes that this
#'   statistic does not appear in the sources Lamb cites, and Lamb's own
#'   derivation is not public, so prefer `"crude"` or `"date_portfolio"`
#'   unless you need to reproduce studies that report it.
#' * **corrado**: Corrado (1989) rank test using the Corrado and Zivney
#'   (1992) uniform ranks \eqn{U_{it} = rank_{it}/(T_i+1) - 1/2} over the
#'   estimation and event windows, \eqn{\bar U_t} the cross-sectional mean
#'   on day \eqn{t} and \eqn{S_U = \sqrt{T^{-1}\sum_t (N_t/N)\bar U_t^2}}
#'   (the \eqn{N_t/N} weight only matters for unbalanced data);
#'   multi-day windows follow Cowan (1992).
#' * **sign**: \eqn{w} = number of positive CARs, null proportion 1/2.
#' * **gen_sign**: Cowan (1992) generalized sign test, \eqn{\hat p} the
#'   average fraction of positive estimation-window abnormal returns.
#' * **grank**: Kolari and Pynnonen (2011) generalized rank test. The CAR is
#'   treated as one day: \eqn{SCAR_i^* = SCAR_i/s_{SCAR}} is ranked together
#'   with the estimation-window standardised residuals; \eqn{Z = \bar U_0/S_{\bar U}},
#'   \eqn{S_{\bar U}^2 = T^{-1}\sum_t (N_t/N)\bar U_t^2}. `"grank_z"`
#'   reports \eqn{Z} itself against \eqn{N(0,1)} (their GRANK-Z; the
#'   t transformation is GRANK-T).
#' * **sq**: Gelbach, Helland and Klick (2013) sample-quantile test, built
#'   for one event or a few, where no central limit theorem applies. The
#'   null distribution is empirical: every \eqn{L}-day window of the
#'   estimation period gives one CAR per event, averaged across events at
#'   the same relative position (the estimation-period counterpart of
#'   \eqn{\overline{CAR}}). The upper-tail p-value
#'   \eqn{p = (1 + \#\{\overline{CAR}_s \ge \overline{CAR}\})/(1 + S)} over
#'   the \eqn{S} windows is reported as \eqn{z = \Phi^{-1}(1-p)}, so every
#'   alternative works; with \eqn{S} windows the smallest attainable
#'   two-sided p-value is \eqn{2/(S+1)}. Valid when abnormal returns are
#'   stationary, so the estimation window must be long relative to \eqn{L}.
#' * **cluster**: cross-sectional t with CR1 standard errors clustered by
#'   the event's trading date (\eqn{G} dates), so events on the same date,
#'   which share market and omitted-factor shocks, are not treated as
#'   independent; Goldsmith-Pinkham and Lyu (2025, Remark 2) recommend
#'   clustering on event timing. `NA` (with a warning) for one date. With
#'   weights it tests the weighted mean, as `sandwich::vcovCL()` on a
#'   weighted intercept-only regression.
#' * **skew_adj_t**: Johnson (1978) skewness-adjusted t as used for BHAR by
#'   Lyon, Barber and Tsai (1999); \eqn{S = \bar x / s_x},
#'   \eqn{\hat\gamma} the sample skewness. Their bootstrapped version is
#'   [es_bootstrap()] with `method = "skew_adj"`.
#' * **adj_patell**: Kolari and Pynnonen (2010) adjustment of the Patell
#'   statistic for the average cross-correlation \eqn{\bar r} (as for `"kp"`).
#' * **cz_sign**: Corrado and Zivney (1992) sign test: the sign of each
#'   abnormal return relative to the event's median over the estimation and
#'   event windows, standardised like the Corrado rank test; multi-day
#'   windows follow Cowan (1992).
#' * **wilcoxon**: Wilcoxon signed-rank test of the event-level measures
#'   (zeros dropped, tie-corrected normal approximation, as
#'   `wilcox.test(correct = FALSE)`); its `estimate` is the median. It tests
#'   CARs or BHARs, not a single averaged CAAR.
#' * **hall**: Hall (1992) transformation, which adds the cubic term that
#'   keeps the skewness correction monotone; \eqn{\hat\gamma} is the
#'   bias-corrected sample skewness.
#' * **permutation**: randomisation test under a symmetric null: the signs
#'   of the CARs are flipped at random (`n_perm` draws, fixed `seed`) and the
#'   studentised mean compared with its permutation distribution. The
#'   upper-tail p-value \eqn{p} is reported as \eqn{z = \Phi^{-1}(1-p)}, so
#'   every alternative works. Use [es_test_permutation()] to change `n_perm`.
#'
#' * **dutta**: Dutta, Knif, Kolari and Pynnonen (2018) long-horizon test. Over
#'   the test window each event's log return and log expected (benchmark)
#'   return are divided by their own standard deviation, and their
#'   difference, the abnormal standardised return, is averaged over all
#'   event-days; the standard error is clustered by calendar date and firm
#'   (CR1), \eqn{G} the smaller number of clusters. `estimate` is the mean
#'   ASR, not a CAR. Validated against crseEventStudy's reference values.
#'   Built for long horizons: over a few days the window standard deviation
#'   absorbs the jump being tested, so power is low.
#'
#' * **date_portfolio**: the portfolio approach (Jaffe 1974) applied to
#'   each event date: events sharing a trading date form one equal-weighted
#'   portfolio, whose CAR is standardised by \eqn{\sqrt L} times the
#'   time-series standard deviation of its estimation-window average
#'   residual (Brown and Warner's crude dependence adjustment, computed per
#'   date); the \eqn{G} portfolio statistics are then combined as in the
#'   Patell test. Correlation between events on the same date is absorbed
#'   by the portfolio; portfolios on different dates are treated as
#'   independent. With a single event date it is the `"crude"` test.
#'
#' * **crs**: Canay, Romano and Shaikh (2017) randomization test with event
#'   dates as clusters. Events on one date share market shocks, so each of
#'   the \eqn{q} dates gives one estimate \eqn{S_j}, the mean CAR of its
#'   events, and \eqn{t = \sqrt q\, \bar S / s_S} is compared with its values
#'   over all \eqn{2^q} sign changes of the \eqn{S_j} (enumerated when
#'   \eqn{2^q \le} `n_perm`, otherwise `n_perm` random sign changes drawn with
#'   `seed`). Valid however few the dates, provided the date estimates are
#'   independent across dates and (approximately) symmetric about zero under
#'   the null; their variances may differ. The two-sided p-value \eqn{p} is
#'   reported as \eqn{z = \mathrm{sign}(t)\,\Phi^{-1}(1 - p/2)}, so every
#'   alternative works; as the smallest attainable p-value is \eqn{2/2^q}
#'   (\eqn{1/2^q} one-sided), a 5% test can reject only with at least 6
#'   dates (5 one-sided). Its `estimate` is the mean of the date means. `NA`
#'   (with a warning) for one date. Use [es_test_crs()] to change `n_perm`
#'   or `seed`.
#' * **pooled**: every abnormal return of an event in the window (one per
#'   event and period, e.g. event-month) counts once; their mean is tested
#'   with CR1 standard errors clustered by calendar date (Petersen 2009), so
#'   events sharing a month are not treated as independent. Bessembinder,
#'   Cooper and Zhang (2019) test long-run monthly abnormal returns this
#'   way. Serial correlation of one event's abnormal returns is ignored.
#' * **fama_macbeth**: the abnormal returns of the events on each calendar
#'   date are averaged, and the time-series mean of these \eqn{G} averages
#'   is tested with its time-series standard error (Fama and MacBeth 1973):
#'   each period counts once however many events it holds, while `"pooled"`
#'   gives busy periods more weight. Bessembinder, Cooper and Zhang (2019)
#'   report both.
#'
#'   For both, `estimate` is the mean abnormal return per period (e.g. per
#'   month), not a CAR, and both need calendar dates.
#'
#' The Corrado rank test above is also the cumulative rank test of Campbell
#' and Wasley (1993) and Cowan (1992) with the Corrado and Zivney (1992)
#' scaling for missing returns, as written by Kolari and Pynnonen (2011);
#' it is not offered twice.
#'
#' A jackknife test is not offered: the jackknife standard error of a mean
#' equals \eqn{s/\sqrt N}, so a jackknifed CAAR test is the `"t"` test.
#'
#' Only `"t"`, `"crude"` and `"cluster"` accept `es_test(weights = )`, the
#' tests whose statistic is a CAAR over its standard error. `"pw"`,
#' `"egls"` and `"egls_z"` already weight by precision, and the rank, sign
#' and standardised tests have no agreed weighted form.
#'
#' @references
#' Bessembinder, H., Cooper, M. J., & Zhang, F. (2019). Characteristic-based
#' benchmark returns and corporate events. *Review of Financial Studies*,
#' 32(1), 75-125. \doi{10.1093/rfs/hhy037}
#'
#' Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
#' methodology under conditions of event-induced variance. *Journal of
#' Financial Economics*, 30(2), 253-272.
#'
#' Brown, S. J., & Warner, J. B. (1980). Measuring security price
#' performance. *Journal of Financial Economics*, 8(3), 205-258.
#'
#' Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The case
#' of event studies. *Journal of Financial Economics*, 14(1), 3-31.
#'
#' Campbell, C. J., & Wasley, C. E. (1993). Measuring security price
#' performance using daily NASDAQ returns. *Journal of Financial Economics*,
#' 33(1), 73-92.
#'
#' Canay, I. A., Romano, J. P., & Shaikh, A. M. (2017). Randomization tests
#' under an approximate symmetry assumption. *Econometrica*, 85(3),
#' 1013-1030. \doi{10.3982/ECTA13081}
#'
#' Corrado, C. J. (1989). A nonparametric test for abnormal security-price
#' performance in event studies. *Journal of Financial Economics*, 23(2),
#' 385-395.
#'
#' Corrado, C. J., & Zivney, T. L. (1992). The specification and power of the
#' sign test in event study hypothesis tests using daily stock returns.
#' *Journal of Financial and Quantitative Analysis*, 27(3), 465-478.
#'
#' Cowan, A. R. (1992). Nonparametric event study tests. *Review of
#' Quantitative Finance and Accounting*, 2(4), 343-358.
#'
#' Dutta, A., Knif, J., Kolari, J. W., & Pynnonen, S. (2018). A robust and
#' powerful test of abnormal stock returns in long-horizon event studies.
#' *Journal of Empirical Finance*, 47, 1-24.
#'
#' Fama, E. F., & MacBeth, J. D. (1973). Risk, return, and equilibrium:
#' Empirical tests. *Journal of Political Economy*, 81(3), 607-636.
#'
#' Fisher, R. A. (1935). *The Design of Experiments*. Oliver and Boyd.
#'
#' Gelbach, J. B., Helland, E., & Klick, J. (2013). Valid inference in
#' single-firm, single-event studies. *American Law and Economics Review*,
#' 15(2), 495-541.
#'
#' Hall, P. (1992). On the removal of skewness by transformation. *Journal
#' of the Royal Statistical Society: Series B*, 54(1), 221-228.
#'
#' Jaffe, J. F. (1974). Special information and insider trading. *Journal of
#' Business*, 47(3), 410-428.
#'
#' Johnson, N. J. (1978). Modified t tests and confidence intervals for
#' asymmetrical populations. *Journal of the American Statistical
#' Association*, 73(363), 536-544.
#'
#' Kolari, J. W., Pape, B., & Pynnonen, S. (2018). Event study testing with
#' cross-sectional correlation due to partially overlapping event windows.
#' SSRN working paper 3167271. \doi{10.2139/ssrn.3167271}
#'
#' Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
#' cross-sectional correlation of abnormal returns. *Review of Financial
#' Studies*, 23(11), 3996-4025.
#'
#' Kolari, J. W., & Pynnonen, S. (2011). Nonparametric rank tests for event
#' studies. *Journal of Empirical Finance*, 18(5), 953-971.
#'
#' Lamb, R. P. (1995). An exposure-based analysis of property-liability
#' insurer stock values around Hurricane Andrew. *Journal of Risk and
#' Insurance*, 62(1), 111-123. \doi{10.2307/253695}
#'
#' Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
#' tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
#' 165-201.
#'
#' Patell, J. M. (1976). Corporate forecasts of earnings per share and stock
#' price behavior: Empirical tests. *Journal of Accounting Research*, 14(2),
#' 246-276.
#'
#' Petersen, M. A. (2009). Estimating standard errors in finance panel data
#' sets: Comparing approaches. *Review of Financial Studies*, 22(1),
#' 435-480.
#'
#' Romano, J. P. (1990). On the behavior of randomization tests without a
#' group invariance assumption. *Journal of the American Statistical
#' Association*, 85(411), 686-692.
#'
#' Rudnytskyi, I. (2021). estudy2: An implementation of parametric and
#' nonparametric event study. R package version 0.10.0, archived from CRAN.
#'
#' Ryan, P. A., Besley, S., & Lee, H. W. (2000). An empirical analysis of
#' reactions to dividend policy changes for NASDAQ firms. *Journal of
#' Financial and Strategic Decisions*, 13(1), 35-44.
#'
#' Sanders, R. W., Jr., & Robins, R. P. (1991). Discriminating between
#' wealth and information effects in event studies in accounting and
#' finance research. *Review of Quantitative Finance and Accounting*, 1(3),
#' 307-329. \doi{10.1007/BF02408383}
#'
#' Wilcoxon, F. (1945). Individual comparisons by ranking methods.
#' *Biometrics Bulletin*, 1(6), 80-83.
#'
#' @name es_tests
#' @family tests
#' @return An `es_test_method` object.
#' @examples
#' es_list_tests()
#' es_test_bmp()
NULL

#' Build a custom test statistic
#'
#' @param name Short, unique name.
#' @param fn `function(ctx)` returning a list with `statistic`,
#'   `distribution` (`"normal"` or `"t"`) and, for `"t"`, `df`. Optionally
#'   `estimate` (defaults to the mean of `ctx$values`) and `n`. `ctx` is a
#'   list with:
#'   \describe{
#'     \item{values}{numeric vector of the measure per event (CARs or BHARs).}
#'     \item{table}{the full per-event tibble from [es_car()] or [es_bhar()].}
#'     \item{ar}{`fit$ar`: abnormal returns and residuals for all windows.}
#'     \item{window}{the test window `c(start, end)`.}
#'     \item{measure}{`"car"` or `"bhar"`.}
#'     \item{fit}{the `es_fit` object.}
#'     \item{weights}{only when [es_test()] is called with `weights`: the
#'       event weights, aligned with `values` and summing to one.}
#'   }
#' @param measures Measures the test applies to: `"car"`, `"bhar"` or both.
#' @param label Human-readable label.
#' @param reference Citation string.
#' @param weighted Does `fn` use `ctx$weights`? Default `FALSE`, and
#'   [es_test()] then refuses `weights` for this test instead of ignoring
#'   them.
#' @return An `es_test_method` object.
#' @family extending
#' @export
#' @examples
#' # Wilcoxon signed-rank test on CARs, normal approximation
#' wilcoxon <- es_test_method("wilcoxon", function(ctx) {
#'   x <- ctx$values
#'   n <- length(x)
#'   w <- sum(rank(abs(x))[x > 0])
#'   z <- (w - n * (n + 1) / 4) / sqrt(n * (n + 1) * (2 * n + 1) / 24)
#'   list(statistic = z, distribution = "normal")
#' }, measures = c("car", "bhar"), label = "Wilcoxon signed-rank")
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' es_test(fit, test = list(wilcoxon, "bmp"))
es_test_method <- function(name, fn, measures = "car", label = name,
                           reference = "", weighted = FALSE) {
  check_string(name, "name")
  es_check(is.function(fn), "`fn` must be a function(ctx).",
    type = "test",
    fix = "See ?es_test_method for the context object passed to `fn`."
  )
  es_check(length(measures) && all(measures %in% c("car", "bhar")),
    "`measures` must be \"car\", \"bhar\" or both.",
    type = "test"
  )
  es_check(isTRUE(weighted) || isFALSE(weighted), "`weighted` must be TRUE or FALSE.", type = "test")
  structure(
    list(
      name = name, label = label, fn = fn, measures = measures,
      reference = reference, weighted = weighted
    ),
    class = "es_test_method"
  )
}

#' @export
print.es_test_method <- function(x, ...) {
  cat(sprintf("<es_test_method> %s: %s\n", x$name, x$label))
  cat(sprintf("  Measures: %s\n", paste(x$measures, collapse = ", ")))
  if (isTRUE(x$weighted)) cat("  Accepts es_test(weights = )\n")
  if (nzchar(x$reference)) cat(sprintf("  Reference: %s\n", x$reference))
  invisible(x)
}

# ---------------------------------------------------------------------------
# Built-in tests. es_test() passes only events with a defined measure (and,
# for CARs, a defined SCAR), so ctx$values and ctx$table need no NA filtering.

# Corrado-Zivney uniform ranks, centred at zero: rank / (T + 1) - 1/2.
urank <- function(a) rank(a) / (length(a) + 1) - 0.5

# Estimation-window residual rows of the events being tested.
est_rows <- function(ctx) {
  keep <- ctx$ar$window == "estimation" & !is.na(ctx$ar$ar) & ctx$ar$event_id %in% ctx$table$event_id
  ctx$ar[keep, , drop = FALSE]
}

#' @rdname es_tests
#' @export
es_test_t <- function() {
  es_test_method("t", function(ctx) {
    x <- ctx$values
    if (!is.null(ctx$weights)) {
      return(weighted_t(x, ctx$weights))
    }
    list(
      statistic = mean(x) / (stats::sd(x) / sqrt(length(x))), distribution = "t",
      df = length(x) - 1
    )
  },
  measures = c("car", "bhar"), label = "Cross-sectional t",
  reference = "Brown and Warner (1985)", weighted = TRUE
  )
}

# Weighted mean (weights summing to one) over its HC1 standard error, the
# intercept-only WLS regression with heteroskedasticity-robust errors.
weighted_t <- function(x, w) {
  n <- length(x)
  est <- sum(w * x)
  se <- sqrt(n / (n - 1) * sum(w^2 * (x - est)^2))
  list(statistic = est / se, distribution = "t", df = n - 1, estimate = est)
}

wmean <- function(x, w) if (is.null(w)) mean(x) else sum(w * x)

#' @rdname es_tests
#' @export
es_test_crude <- function() {
  es_test_method("crude", function(ctx) {
    # time-series SD of the estimation-window average residual
    aar <- if (is.null(ctx$weights)) {
      tapply(ctx$ar$ar[ctx$ar$window == "estimation"],
        ctx$ar$event_time[ctx$ar$window == "estimation"], mean,
        na.rm = TRUE
      )
    } else {
      # the weighted portfolio, averaged over the members observed each day
      est <- est_rows(ctx)
      w <- ctx$weights[match(est$event_id, ctx$table$event_id)]
      tapply(w * est$ar, est$event_time, sum) / tapply(w, est$event_time, sum)
    }
    L <- diff(ctx$window) + 1
    m <- wmean(ctx$values, ctx$weights)
    list(
      statistic = m / (sqrt(L) * stats::sd(aar, na.rm = TRUE)),
      distribution = "t", df = sum(!is.na(aar)) - 1, estimate = m
    )
  }, label = "Crude dependence adjustment", reference = "Brown and Warner (1980, 1985)", weighted = TRUE)
}

#' @rdname es_tests
#' @export
es_test_patell <- function() {
  es_test_method("patell", function(ctx) {
    tb <- ctx$table
    es_check(all(tb$df > 2), "Patell test needs more than 2 residual degrees of freedom per event.",
      type = "test", fix = "Increase `min_estimation`."
    )
    # each SCAR is t(df) under H0, with variance df / (df - 2)
    list(statistic = sum(tb$scar) / sqrt(sum(tb$df / (tb$df - 2))), distribution = "normal")
  }, label = "Patell standardised residual", reference = "Patell (1976)")
}

#' @rdname es_tests
#' @export
es_test_bmp <- function() {
  es_test_method("bmp", function(ctx) {
    list(statistic = bmp_stat(ctx$table$scar), distribution = "t", df = nrow(ctx$table) - 1)
  }, label = "Boehmer-Musumeci-Poulsen", reference = "Boehmer, Musumeci and Poulsen (1991)")
}

bmp_stat <- function(s) mean(s) / (stats::sd(s) / sqrt(length(s)))

#' @rdname es_tests
#' @param overlap For `es_test_kp()`: weight each pair's correlation by the
#'   overlap of the two test windows (`"kp_overlap"`, Kolari, Pape and
#'   Pynnonen 2018)? Default `FALSE` (`"kp"`).
#' @export
es_test_kp <- function(overlap = FALSE) {
  es_check(isTRUE(overlap) || isFALSE(overlap), "`overlap` must be TRUE or FALSE.", type = "test")
  es_test_method(if (overlap) "kp_overlap" else "kp", function(ctx) {
    n <- nrow(ctx$table)
    ids <- ctx$table$event_id
    r <- if (overlap) {
      R <- residual_cor_matrix(ctx$fit, ids, min(30L, diff(ctx$fit$spec$estimation_window) + 1L))
      sum(R * window_overlap(ctx$fit, ids, ctx$window)) / (n * (n - 1))
    } else {
      residual_correlation(ctx$fit, ids)
    }
    # the adjustment needs 1 + (N - 1) r > 0 (positive-definite correlation)
    ok <- is.finite(r) && 1 + (n - 1) * r > 0
    if (!ok) {
      es_warn(sprintf(paste(
        "Mean residual correlation %.4f is at or below -1/(N-1); the Kolari-Pynnonen",
        "adjustment is undefined, so the statistic is NA."
      ), r), type = "kp_undefined")
    }
    adj <- if (ok) sqrt((1 - r) / (1 + (n - 1) * r)) else NA_real_
    list(
      statistic = bmp_stat(ctx$table$scar) * adj, distribution = "t", df = n - 1,
      extra = list(mean_correlation = r)
    )
  },
  label = if (overlap) "Kolari-Pape-Pynnonen overlap-adjusted BMP" else "Kolari-Pynnonen adjusted BMP",
  reference = if (overlap) "Kolari, Pape and Pynnonen (2018)" else "Kolari and Pynnonen (2010)"
  )
}

# Calendar days two events' test windows share, tau_ij / sqrt(L_i L_j): the
# correlation of their CARs per unit of residual correlation. Without dates
# (event-time layout) every pair counts as fully overlapping.
window_overlap <- function(fit, ids, w) {
  evt <- event_rows(fit, w)
  evt <- evt[evt$event_id %in% ids & !is.na(evt$ret), , drop = FALSE]
  dated <- any(!is.na(evt$date))
  key <- if (dated) as.numeric(evt$date) else evt$event_time
  u <- unique(key[!is.na(key)])
  M <- matrix(0, length(u), length(ids))
  M[cbind(match(key, u), match(evt$event_id, ids))[!is.na(key), , drop = FALSE]] <- 1
  shared <- crossprod(M)
  structure(shared / sqrt(pmax(outer(colSums(M), colSums(M)), 1)), dated = dated, shared = shared)
}

#' @rdname es_tests
#' @export
es_test_pw <- function() {
  es_test_method("pw", function(ctx) {
    tb <- ctx$table
    weighted_t(tb$car, (1 / tb$var_car) / sum(1 / tb$var_car))
  }, label = "Precision-weighted CAAR", reference = "Patell (1976)")
}

#' @rdname es_tests
#' @export
es_test_egls <- function(type = c("t", "z")) {
  type <- match_choice(type, c("t", "z"), "type")
  es_test_method(if (type == "z") "egls_z" else "egls", function(ctx) {
    tb <- ctx$table
    w <- 1 / tb$var_car
    est <- sum(w * tb$car) / sum(w)
    if (type == "z") {
      return(list(statistic = est * sqrt(sum(w)), distribution = "normal", estimate = est))
    }
    n <- nrow(tb)
    # Variance from the cross-section of weighted CARs, so an event that
    # raises variance does not pass for a shift in the mean.
    s2 <- sum(w * (tb$car - est)^2) / ((n - 1) * sum(w))
    list(statistic = est / sqrt(s2), distribution = "t", df = n - 1, estimate = est)
  },
  label = if (type == "z") "EGLS mean, conditional Z" else "EGLS mean, unconditional t",
  reference = "Sanders and Robins (1991)"
  )
}

#' @rdname es_tests
#' @export
es_test_lamb <- function() {
  es_test_method("lamb", function(ctx) {
    a <- ctx$ar[ctx$ar$event_id %in% ctx$table$event_id & !is.na(ctx$ar$ar), , drop = FALSE]
    est <- a$window == "estimation"
    # var_ar is the residual variance on estimation days and the prediction-
    # error variance on event days; their ratio is the forecast correction.
    s2 <- tapply(a$var_ar[est], a$event_id[est], `[`, 1)
    ev <- a[!est & a$event_time >= ctx$window[1] & a$event_time <= ctx$window[2], , drop = FALSE]
    c_t <- tapply(ev$var_ar / s2[as.character(ev$event_id)], ev$event_time, mean)
    aar <- tapply(ev$ar, ev$event_time, mean)
    s_aar <- stats::sd(tapply(a$ar[est], a$event_time[est], mean))
    z <- aar / (s_aar * sqrt(c_t))
    list(statistic = sum(z) / sqrt(length(z)), distribution = "normal")
  }, label = "Lamb portfolio prediction error", reference = "Lamb (1995)")
}

#' @rdname es_tests
#' @export
es_test_sq <- function() {
  es_test_method("sq", function(ctx) {
    est <- est_rows(ctx)
    L <- diff(ctx$window) + 1L
    # L-day CARs at every relative start of each estimation window, averaged
    # across events at the same start: the null distribution of the mean CAR.
    days <- seq(min(est$event_time), max(est$event_time))
    A <- matrix(0, length(days), nrow(ctx$table))
    A[cbind(match(est$event_time, days), match(est$event_id, ctx$table$event_id))] <- est$ar
    obs <- matrix(FALSE, length(days), nrow(ctx$table))
    obs[cbind(match(est$event_time, days), match(est$event_id, ctx$table$event_id))] <- TRUE
    S <- length(days) - L + 1L
    es_check(S >= 19, sprintf(
      "The sample-quantile test needs at least 19 %d-day windows in the estimation period; there are %d.",
      L, max(S, 0L)
    ),
    type = "test", fix = "Lengthen the estimation window or shorten the test window."
    )
    roll <- function(m) {
      cs <- rbind(0, apply(m, 2, cumsum))
      cs[L + seq_len(S), , drop = FALSE] - cs[seq_len(S), , drop = FALSE]
    }
    car <- roll(A)
    car[roll(obs) < L] <- NA # only complete windows
    ref <- rowMeans(car, na.rm = TRUE)
    ref <- ref[is.finite(ref)]
    p_up <- (1 + sum(ref >= mean(ctx$values))) / (1 + length(ref))
    list(
      statistic = stats::qnorm(1 - p_up), distribution = "normal",
      extra = list(n_windows = length(ref))
    )
  }, label = "Sample-quantile", reference = "Gelbach, Helland and Klick (2013)")
}

#' Average pairwise correlation of estimation-window residuals
#'
#' Used by the Kolari-Pynnonen (2010) adjusted BMP test. Residuals are
#' aligned by calendar date whenever dates are available (always in the
#' calendar layout), otherwise by relative day. Pairs with fewer than
#' `min_overlap` common observations contribute zero correlation.
#'
#' @param fit An `es_fit` object.
#' @param event_ids Events to include (default: all fitted events).
#' @param min_overlap Minimum common observations for a pair to count.
#'   Default `NULL` means `min(30, estimation window length)`. A value larger
#'   than the estimation window gives a warning, because it zeroes every pair
#'   and turns KP into BMP.
#' @return A single number, the average off-diagonal correlation.
#' @family tests
#' @export
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' residual_correlation(fit)
residual_correlation <- function(fit, event_ids = fit$params$event_id, min_overlap = NULL) {
  check_fit(fit)
  n <- length(event_ids)
  if (n < 2) {
    return(0)
  }
  est_len <- diff(fit$spec$estimation_window) + 1L
  if (is.null(min_overlap)) {
    min_overlap <- min(30L, est_len)
  } else {
    min_overlap <- check_count(min_overlap, "min_overlap", min = 2)
    if (min_overlap > est_len) {
      es_warn(sprintf(
        paste(
          "`min_overlap = %d` exceeds the estimation window length (%d), so every pair gets zero",
          "correlation and the KP test reduces to BMP."
        ),
        min_overlap, est_len
      ), type = "min_overlap")
    }
  }
  sum(residual_cor_matrix(fit, event_ids, min_overlap)) / (n * (n - 1))
}

# Pairwise correlations of estimation-window residuals with a zero diagonal;
# shared by residual_correlation() and es_diagnose().
residual_cor_matrix <- function(fit, event_ids, min_overlap, fun = stats::cor) {
  n <- length(event_ids)
  keep <- fit$ar$window == "estimation" & fit$ar$event_id %in% event_ids & !is.na(fit$ar$ar)
  est <- fit$ar[keep, , drop = FALSE]
  # Correlation arises from shared calendar days, so align by date whenever
  # dates exist; relative days are the fallback (treated as fully clustered).
  use_date <- any(!is.na(est$date))
  if (use_date) est <- est[!is.na(est$date), , drop = FALSE]
  key <- if (use_date) as.numeric(est$date) else est$event_time
  rows <- sort(unique(key))
  W <- matrix(NA_real_, length(rows), n)
  W[cbind(match(key, rows), match(est$event_id, event_ids))] <- est$ar
  R <- suppressWarnings(fun(W, use = "pairwise.complete.obs"))
  R[crossprod(!is.na(W)) < min_overlap | is.na(R)] <- 0
  diag(R) <- 0
  R
}

#' @rdname es_tests
#' @export
es_test_corrado <- function() {
  es_test_method("corrado", function(ctx) {
    ar <- ctx$ar[ctx$ar$event_id %in% ctx$table$event_id & !is.na(ctx$ar$ar), , drop = FALSE]
    # ranks over each event's estimation + event window
    U <- stats::ave(ar$ar, ar$event_id, FUN = urank)
    Ubar <- tapply(U, ar$event_time, mean)
    Nt <- tapply(U, ar$event_time, length)
    S <- sqrt(mean((Nt / nrow(ctx$table)) * Ubar^2)) # N_t / N weights thin days
    t <- as.integer(names(Ubar))
    inw <- t >= ctx$window[1] & t <= ctx$window[2]
    list(statistic = sum(Ubar[inw]) / (sqrt(sum(inw)) * S), distribution = "normal")
  }, label = "Corrado rank", reference = "Corrado (1989); Corrado and Zivney (1992); Cowan (1992)")
}

#' @rdname es_tests
#' @export
es_test_sign <- function() {
  es_test_method("sign", function(ctx) {
    n <- length(ctx$values)
    list(statistic = (sum(ctx$values > 0) - n / 2) / sqrt(n / 4), distribution = "normal")
  }, measures = c("car", "bhar"), label = "Sign", reference = "Cowan (1992)")
}

#' @rdname es_tests
#' @export
es_test_gen_sign <- function() {
  es_test_method("gen_sign", function(ctx) {
    est <- est_rows(ctx)
    # null share of positive returns, from each event's estimation window
    p <- mean(tapply(est$ar > 0, est$event_id, mean))
    n <- length(ctx$values)
    list(
      statistic = (sum(ctx$values > 0) - n * p) / sqrt(n * p * (1 - p)),
      distribution = "normal", extra = list(p_hat = p)
    )
  }, label = "Generalized sign", reference = "Cowan (1992)")
}

#' @rdname es_tests
#' @param type For `es_test_grank()`: `"t"` (GRANK-T, default, `"grank"`) or
#'   `"z"` (GRANK-Z, `"grank_z"`). For `es_test_egls()`: `"t"` (unconditional,
#'   default, `"egls"`) or `"z"` (conditional, `"egls_z"`).
#' @export
es_test_grank <- function(type = c("t", "z")) {
  type <- match_choice(type, c("t", "z"), "type")
  es_test_method(if (type == "z") "grank_z" else "grank", function(ctx) {
    tb <- ctx$table
    n <- nrow(tb)
    est <- est_rows(ctx)
    # The CAR enters as one extra "day" (re-standardised SCAR) ranked with the
    # estimation-window standardised residuals; day0 is a placeholder label.
    day0 <- max(est$event_time, ctx$fit$spec$event_window) + 1L
    g <- data.frame(
      id = c(est$event_id, tb$event_id),
      t = c(est$event_time, rep(day0, n)),
      x = c(est$sar, tb$scar / stats::sd(tb$scar))
    )
    U <- stats::ave(g$x, g$id, FUN = urank)
    Ubar <- tapply(U, g$t, mean)
    Nt <- tapply(U, g$t, length)
    Tn <- length(Ubar)
    Z <- Ubar[[as.character(day0)]] / sqrt(sum((Nt / n) * Ubar^2) / Tn)
    if (type == "z") {
      return(list(statistic = Z, distribution = "normal"))
    }
    list(
      statistic = Z * sqrt((Tn - 2) / (Tn - 1 - Z^2)), distribution = "t",
      df = Tn - 2, extra = list(z = Z)
    )
  },
  label = if (type == "z") "Kolari-Pynnonen generalized rank (Z)" else "Kolari-Pynnonen generalized rank",
  reference = "Kolari and Pynnonen (2011)"
  )
}

#' @rdname es_tests
#' @export
es_test_skew_adj_t <- function() {
  es_test_method("skew_adj_t", function(ctx) {
    x <- ctx$values
    n <- length(x)
    S <- mean(x) / stats::sd(x)
    g <- mean((x - mean(x))^3) / stats::sd(x)^3 # sample skewness
    list(
      statistic = sqrt(n) * (S + g * S^2 / 3 + g / (6 * n)), distribution = "normal",
      extra = list(skewness = g)
    )
  },
  measures = c("car", "bhar"), label = "Skewness-adjusted t",
  reference = "Johnson (1978); Lyon, Barber and Tsai (1999)"
  )
}

#' @rdname es_tests
#' @export
es_test_cluster <- function() {
  es_test_method("cluster", function(ctx) {
    ev <- ctx$fit$events
    cl <- format(ev$trading_date[match(ctx$table$event_id, ev$event_id)])
    G <- length(unique(cl))
    if (G < 2) es_warn("The event-date clustered test needs at least two event dates; it is NA.")
    se <- cluster_se(ctx$values, ctx$weights %||% rep(1, length(cl)), cl)
    m <- wmean(ctx$values, ctx$weights)
    list(statistic = m / se, distribution = "t", df = max(G - 1, 1), estimate = m)
  },
  measures = c("car", "bhar"), label = "Event-date clustered t",
  reference = "Goldsmith-Pinkham and Lyu (2025)", weighted = TRUE
  )
}

#' @rdname es_tests
#' @export
es_test_adj_patell <- function() {
  es_test_method("adj_patell", function(ctx) {
    tb <- ctx$table
    es_check(all(tb$df > 2), "Patell test needs more than 2 residual degrees of freedom per event.",
      type = "test", fix = "Increase `min_estimation`."
    )
    n <- nrow(tb)
    r <- residual_correlation(ctx$fit, tb$event_id)
    ok <- is.finite(r) && 1 + (n - 1) * r > 0
    if (!ok) {
      es_warn(sprintf(
        "Mean residual correlation %.4f is at or below -1/(N-1); the adjusted Patell statistic is NA.", r
      ), type = "kp_undefined")
    }
    # Var(sum SCAR) grows by 1 + (N - 1) r under equicorrelation
    z <- sum(tb$scar) / sqrt(sum(tb$df / (tb$df - 2)))
    list(
      statistic = if (ok) z / sqrt(1 + (n - 1) * r) else NA_real_, distribution = "normal",
      extra = list(mean_correlation = r)
    )
  }, label = "Kolari-Pynnonen adjusted Patell", reference = "Kolari and Pynnonen (2010)")
}

#' @rdname es_tests
#' @export
es_test_wilcoxon <- function() {
  es_test_method("wilcoxon", function(ctx) {
    x <- ctx$values[ctx$values != 0]
    n <- length(x)
    r <- rank(abs(x))
    ties <- table(r)
    # normal approximation with the tie correction, as wilcox.test(correct = FALSE)
    v <- n * (n + 1) * (2 * n + 1) / 24 - sum(ties^3 - ties) / 48
    list(
      statistic = (sum(r[x > 0]) - n * (n + 1) / 4) / sqrt(v), distribution = "normal",
      n = n, estimate = stats::median(ctx$values)
    )
  },
  measures = c("car", "bhar"), label = "Wilcoxon signed-rank",
  reference = "Wilcoxon (1945)"
  )
}

#' @rdname es_tests
#' @export
es_test_cz_sign <- function() {
  es_test_method("cz_sign", function(ctx) {
    ar <- ctx$ar[ctx$ar$event_id %in% ctx$table$event_id & !is.na(ctx$ar$ar), , drop = FALSE]
    # sign of each AR relative to the event's median over estimation + event days
    G <- sign(stats::ave(ar$ar, ar$event_id, FUN = urank))
    Gbar <- tapply(G, ar$event_time, mean)
    Nt <- tapply(G, ar$event_time, length)
    S <- sqrt(mean((Nt / nrow(ctx$table)) * Gbar^2))
    t <- as.integer(names(Gbar))
    inw <- t >= ctx$window[1] & t <= ctx$window[2]
    list(statistic = sum(Gbar[inw]) / (sqrt(sum(inw)) * S), distribution = "normal")
  }, label = "Corrado-Zivney sign", reference = "Corrado and Zivney (1992); Cowan (1992)")
}

#' @rdname es_tests
#' @export
es_test_hall <- function() {
  es_test_method("hall", function(ctx) {
    x <- ctx$values
    n <- length(x)
    S <- mean(x) / stats::sd(x)
    g <- n / ((n - 1) * (n - 2)) * sum((x - mean(x))^3) / stats::sd(x)^3
    # the cubic term makes Hall's transformation monotone in S, unlike Johnson's
    list(
      statistic = sqrt(n) * (S + g * S^2 / 3 + g^2 * S^3 / 27 + g / (6 * n)),
      distribution = "normal", extra = list(skewness = g)
    )
  },
  measures = c("car", "bhar"), label = "Hall skewness-corrected t",
  reference = "Hall (1992)"
  )
}

#' @rdname es_tests
#' @param n_perm Number of sign-flip draws for `es_test_permutation()` and
#'   `es_test_crs()` (which enumerates all sign changes when there are no
#'   more than `n_perm`).
#' @param seed Seed for the draws (restored afterwards), so results are
#'   reproducible.
#' @param B `r lifecycle::badge("deprecated")` Use `n_perm`.
#' @export
es_test_permutation <- function(n_perm = 9999L, seed = 1L, B = deprecated()) {
  if (lifecycle::is_present(B)) {
    lifecycle::deprecate_warn("1.0.0", "es_test_permutation(B)", "es_test_permutation(n_perm)")
    n_perm <- B
  }
  n_perm <- check_count(n_perm, "n_perm", min = 99)
  es_test_method("permutation", function(ctx) {
    x <- ctx$values
    n <- length(x)
    tstat <- function(m) m / sqrt((sum(x^2) - n * m^2) / (n - 1) / n)
    obs <- tstat(mean(x))
    # Under a symmetric null every sign pattern is equally likely; sum(x^2) is
    # fixed under flips, so each draw's t needs only its mean.
    draws <- with_seed(seed, unlist(lapply(split(seq_len(n_perm), ceiling(seq_len(n_perm) / 1000)), function(b) {
      m <- colMeans(x * matrix(sample(c(-1, 1), n * length(b), TRUE), n))
      tstat(m)
    })))
    p_up <- (1 + sum(draws >= obs)) / (n_perm + 1)
    # report as a normal-equivalent z so es_test() can apply any alternative
    list(
      statistic = stats::qnorm(1 - p_up), distribution = "normal",
      extra = list(t = obs, draws = n_perm)
    )
  },
  measures = c("car", "bhar"), label = "Sign-flip permutation t",
  reference = "Fisher (1935); Romano (1990)"
  )
}

#' @rdname es_tests
#' @export
es_test_crs <- function(n_perm = 9999L, seed = 1L) {
  n_perm <- check_count(n_perm, "n_perm", min = 99)
  es_test_method("crs", function(ctx) {
    ev <- ctx$fit$events
    g <- ev$trading_date[match(ctx$table$event_id, ev$event_id)]
    es_check(!is.null(g) && !anyNA(g), "The CRS test needs the trading date of every event.",
      type = "test", fix = "Use the calendar layout of es_data(), or another test such as \"permutation\"."
    )
    S <- as.vector(tapply(ctx$values, format(g), mean))
    q <- length(S)
    if (q < 2) {
      es_warn("The CRS test needs at least two event dates; it is NA.")
      return(list(statistic = NA_real_, distribution = "normal", extra = list(n_clusters = q)))
    }
    # sum(S^2) is fixed under sign changes, so each t needs only its mean
    ss <- sum(S^2)
    tstat <- function(m) m / sqrt((ss - q * m^2) / (q - 1) / q)
    exact <- 2^q <= n_perm
    draws <- if (exact) {
      abs(tstat(drop(as.matrix(expand.grid(rep(list(c(-1, 1)), q))) %*% S) / q))
    } else {
      with_seed(seed, unlist(lapply(split(seq_len(n_perm), ceiling(seq_len(n_perm) / 1000)), function(b) {
        abs(tstat(colSums(S * matrix(sample(c(-1, 1), q * length(b), TRUE), q)) / q))
      })))
    }
    obs <- tstat(sum(S) / q)
    # the identity and its mirror image tie with |t| up to rounding
    hit <- sum(draws >= abs(obs) * (1 - 1e-12))
    p <- if (exact) hit / length(draws) else (1 + hit) / (n_perm + 1)
    # The sign-change distribution of t is symmetric, so p / 2 is the
    # one-sided p-value in the direction of t; as a normal z every
    # alternative works.
    list(
      statistic = if (is.na(obs) || obs == 0) obs else sign(obs) * stats::qnorm(1 - p / 2),
      distribution = "normal", estimate = mean(S),
      extra = list(n_clusters = q, t = obs, draws = length(draws), exact = exact)
    )
  },
  measures = c("car", "bhar"), label = "Canay-Romano-Shaikh sign changes over event dates",
  reference = "Canay, Romano and Shaikh (2017)"
  )
}

#' @rdname es_tests
#' @export
es_test_dutta <- function() {
  es_test_method("dutta", function(ctx) {
    w <- ctx$window
    keep <- ctx$ar$window == "event" & ctx$ar$event_id %in% ctx$table$event_id &
      ctx$ar$event_time >= w[1] & ctx$ar$event_time <= w[2] &
      !is.na(ctx$ar$ret) & !is.na(ctx$ar$expected)
    a <- ctx$ar[keep, , drop = FALSE]
    lg <- identical(ctx$fit$spec$return_type, "log")
    r <- if (lg) a$ret else log1p(a$ret)
    b <- if (lg) a$expected else log1p(a$expected)
    # abnormal standardised return: each leg scaled by its own window volatility
    scale <- function(x) {
      s <- stats::ave(x, a$event_id, FUN = stats::sd)
      ifelse(is.finite(s) & s > 0, x / s, 0)
    }
    asr <- scale(r) - scale(b)
    day <- if ("date" %in% names(a) && !anyNA(a$date)) format(a$date) else a$event_time
    f <- ls_fit(matrix(1, length(asr), 1, dimnames = list(NULL, "(Intercept)")), asr,
      se = "cluster", cluster = data.frame(day, a$firm)
    )
    list(
      statistic = f$coef[[1]] / sqrt(f$vcov[1, 1]), distribution = "t", df = max(f$df, 1),
      estimate = mean(asr)
    )
  },
  measures = c("car", "bhar"), label = "Dutta-Knif-Kolari-Pynnonen ASR",
  reference = "Dutta, Knif, Kolari and Pynnonen (2018)"
  )
}

#' @rdname es_tests
#' @export
es_test_pooled <- function() {
  es_test_method("pooled", function(ctx) {
    a <- period_ars(ctx)
    G <- length(unique(a$date))
    if (G < 2) es_warn("The pooled test needs abnormal returns on at least two dates; it is NA.")
    se <- cluster_se(a$ar, rep(1, nrow(a)), as.numeric(a$date))
    list(statistic = mean(a$ar) / se, distribution = "t", df = max(G - 1, 1), estimate = mean(a$ar))
  },
  label = "Pooled period AR, clustered by date",
  reference = "Bessembinder, Cooper and Zhang (2019); Petersen (2009)"
  )
}

#' @rdname es_tests
#' @export
es_test_fama_macbeth <- function() {
  es_test_method("fama_macbeth", function(ctx) {
    a <- period_ars(ctx)
    m <- tapply(a$ar, as.numeric(a$date), mean)
    G <- length(m)
    if (G < 2) es_warn("The Fama-MacBeth test needs abnormal returns on at least two dates; it is NA.")
    list(
      statistic = if (G > 1) mean(m) / (stats::sd(m) / sqrt(G)) else NA_real_,
      distribution = "t", df = max(G - 1, 1), estimate = mean(m)
    )
  },
  label = "Fama-MacBeth mean of date-average ARs",
  reference = "Bessembinder, Cooper and Zhang (2019); Fama and MacBeth (1973)"
  )
}

# Event-window abnormal returns of the tested events, one row per event and
# period, for the tests that work with calendar periods.
period_ars <- function(ctx) {
  w <- ctx$window
  a <- ctx$ar
  keep <- a$window == "event" & a$event_id %in% ctx$table$event_id & !is.na(a$ar) &
    a$event_time >= w[1] & a$event_time <= w[2]
  a <- a[keep, , drop = FALSE]
  es_check(!anyNA(a$date), "The pooled and Fama-MacBeth tests need calendar dates.",
    type = "test", fix = "Use the calendar layout of es_data()."
  )
  a
}

es_test_date_portfolio <- function() {
  es_test_method("date_portfolio", function(ctx) {
    ev <- ctx$fit$events
    g <- ev$trading_date[match(ctx$table$event_id, ev$event_id)]
    es_check(!is.null(g) && !anyNA(g), "The date_portfolio test needs the trading date of every event.",
      type = "test", fix = "Use the calendar layout of es_data(), or another test such as \"crude\"."
    )
    g <- format(g)
    est <- ctx$ar[ctx$ar$window == "estimation", , drop = FALSE]
    L <- diff(ctx$window) + 1
    # One portfolio per event date: its estimation-window average residual
    # carries the cross-correlation of the events it pools.
    per <- vapply(split(seq_along(ctx$values), g), function(ix) {
      a <- est[est$event_id %in% ctx$table$event_id[ix], , drop = FALSE]
      p <- tapply(a$ar, a$event_time, mean, na.rm = TRUE)
      c(
        scar = mean(ctx$values[ix]) / (sqrt(L) * stats::sd(p, na.rm = TRUE)),
        df = sum(!is.na(p)) - 1
      )
    }, numeric(2))
    if (ncol(per) == 1) {
      return(list(statistic = per[["scar", 1]], distribution = "t", df = per[["df", 1]]))
    }
    df <- per["df", ]
    es_check(all(df > 2), "Each event-date portfolio needs more than 3 estimation days.",
      type = "test", fix = "Increase `min_estimation`."
    )
    list(
      statistic = sum(per["scar", ]) / sqrt(sum(df / (df - 2))), distribution = "normal",
      extra = list(n_dates = ncol(per))
    )
  },
  label = "Event-date portfolios (crude dependence by date)",
  reference = "Jaffe (1974); Brown and Warner (1980)"
  )
}

builtin_tests <- function() {
  list(
    t = es_test_t, crude = es_test_crude, patell = es_test_patell, cluster = es_test_cluster,
    bmp = es_test_bmp, kp = es_test_kp, adj_patell = es_test_adj_patell,
    corrado = es_test_corrado, cz_sign = es_test_cz_sign, sign = es_test_sign,
    gen_sign = es_test_gen_sign, grank = es_test_grank, wilcoxon = es_test_wilcoxon,
    skew_adj_t = es_test_skew_adj_t, hall = es_test_hall, permutation = es_test_permutation,
    dutta = es_test_dutta, date_portfolio = es_test_date_portfolio,
    kp_overlap = function() es_test_kp(overlap = TRUE), pw = es_test_pw, sq = es_test_sq,
    grank_z = function() es_test_grank("z"), egls = es_test_egls,
    egls_z = function() es_test_egls("z"), lamb = es_test_lamb, crs = es_test_crs,
    pooled = es_test_pooled, fama_macbeth = es_test_fama_macbeth
  )
}

#' Default test batteries
#'
#' The tests [event_study()] and [es_test()] run when `test` is not given.
#' For CARs: the cross-sectional t, Patell, BMP, Kolari-Pynnonen adjusted
#' BMP, Corrado rank, generalized sign and generalized rank tests, a
#' battery that covers parametric/nonparametric and the main robustness
#' concerns (event-induced variance: BMP, Boehmer et al. 1991; cross-
#' correlation: Kolari and Pynnonen 2010; non-normality: Corrado 1989, Cowan
#' 1992, Kolari and Pynnonen 2011). For BHARs: t, skewness-adjusted t and
#' sign tests (Lyon, Barber and Tsai 1999).
#'
#' @param measure `"car"` or `"bhar"`.
#' @return Character vector of test names.
#' @family tests
#' @export
#' @examples
#' es_default_tests()
es_default_tests <- function(measure = "car") {
  measure <- match_choice(measure, c("car", "bhar"), "measure")
  if (measure == "car") {
    c("t", "patell", "bmp", "kp", "corrado", "gen_sign", "grank")
  } else {
    c("t", "skew_adj_t", "sign")
  }
}

#' @rdname es_register_model
#' @export
es_register_test <- function(test, overwrite = FALSE) {
  registry_add("tests", test, "es_test_method", builtin_tests(), overwrite,
    fix = "Create one with es_test_method()."
  )
}

#' List available tests
#'
#' @return A tibble with one row per test: `name`, `label`, `measures`,
#'   `source`, `reference` and `weighted` (does it accept
#'   `es_test(weights = )`?).
#' @family tests
#' @export
#' @examples
#' es_list_tests()
es_list_tests <- function() {
  b <- lapply(builtin_tests(), function(f) f())
  u <- .es_registry$tests
  all <- c(b, u)
  tibble::tibble(
    name = vapply(all, `[[`, "", "name"),
    label = vapply(all, `[[`, "", "label"),
    measures = vapply(all, function(t) paste(t$measures, collapse = ", "), ""),
    source = c(rep("built-in", length(b)), rep("registered", length(u))),
    reference = vapply(all, `[[`, "", "reference"),
    weighted = vapply(all, function(t) isTRUE(t$weighted), NA)
  )
}

resolve_test <- function(test) registry_get("tests", test, "es_test_method", builtin_tests(), "test")
