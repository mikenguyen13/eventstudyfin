# eventstudyfin 0.2.0

The routine analyses of an applied event study: return definitions,
comparison and publication tables, cross-sectional regressions, volume and
volatility, robustness and inference, plus the causal estimators below and
ten new guides, grouped on the site into Get started, Methods, Analyses,
Data and Developers.

## Data sources

* `vn_datacore()` is a new backend for `es_source_vn()` that queries the
  DataCore API through the datacore R client; its price and event tables
  match the default `vn_columns()`. The key comes from `DATACORE_API_KEY`.

## Reporting

* `es_attrition()` builds the sample-construction table (events removed by
  each screen, in rule order).
* `autoplot()` for `es_split()` draws the CAAR path of each group;
  `es_split()` keeps the per-group fits in `$fits`.
* New guides "Worked example: earnings announcements" and "Reporting:
  publication tables and figures".

## Return definitions

* `es_data()` gains `return_type = c("simple", "log")` and `excess`
  (returns in excess of `rf`; the `rf` role is then zero so excess-return
  models do not subtract it twice). Log CARs sum log ARs; `es_bhar()`
  always compounds on the simple scale, so log and simple BHARs against
  the market agree exactly. `es_calendar_time()` refuses log returns.
* Returns from prices: `es_data(price = , dividend = , adjust = )` and the
  new `es_returns_from_prices()` (cash dividends on the ex-date, CRSP
  `cfacpr`-style adjustment factor, negative CRSP prices, no multi-day
  returns across non-trading days).
* Outliers: `winsorize`/`trim` in `es_data()` (pooled daily firm returns)
  and in `es_test()` (cross-section of CARs or BHARs per window).
* Thin trading: `es_data(max_zero_returns = )` drops events with too many
  zero estimation-window returns; the share is in `$events$zero_share`.
* New guide "Return definitions". Articles are now grouped into Get
  started, Methods, Analyses, Data and Developers.

## Comparison and publication tables

* `es_compare()` runs several models x tests x windows on the same events
  (`common_events = TRUE` evaluates every model on the shared sample) and
  returns a long tidy table; it also takes a named list of fits, to compare
  estimation windows or return definitions. `print()`, `tidy()` and
  `autoplot()` methods.
* `es_table()` makes the publication table (N, CAAR, median, % positive,
  one starred column per test, optional p-values) as a data frame, or as
  Markdown/HTML/LaTeX (`knitr::kable`, `booktabs`) or a `gt` table. `gt`
  joins Suggests.
* `es_windows()` returns the standard windows ((0,0), (0,1), (-1,1),
  (-5,5), (-10,10), (-20,20), plus pre/post-event windows) that fit inside
  the event window.
* `es_test()` reports the `median` and `pct_positive` of the measure.
* New guides "Comparing models and tests" and "Event windows".

## Cross-sectional and subsample analysis

* `es_cross_section()` regresses CARs or BHARs on event characteristics:
  OLS or WLS (inverse CAR variance; Karafiath 1994), classical, HC0-HC3,
  or one- and two-way clustered standard errors (by event date or any
  event column), and Sefcik-Thompson (1986) portfolio inference. Standard
  errors match `sandwich::vcovHC()`/`vcovCL()` and `lm()` exactly (tests).
* `es_split()` runs tests within groups (quantile groups of a numeric
  variable, or the levels of a factor/logical) and tests the difference
  between two groups (Welch t, Wilcoxon rank-sum) and across all groups
  (Kruskal-Wallis).
* `es_table()` also makes regression tables from one or more
  `es_cross_section()` fits, and group tables from `es_split()`.
* `es_simulate(abnormal = )` takes one abnormal return per event.
* New guide "Cross-sectional analysis of abnormal returns". `sandwich`
  joins Suggests (tests only).

## Volume and volatility

* `es_data(volume = )` carries share turnover into the panel.
* `es_volume()` runs the pipeline on log turnover, `log(TO + 0.000255)`,
  with mean-adjusted or market-model normal volume (market = average log
  turnover across firms, or a supplied series; Ajinkya and Jain 1989,
  Campbell and Wasley 1996). It returns an `es_fit`, so every test, table
  and plot works on abnormal volume; BHARs are refused.
* `es_volatility()` reports abnormal volatility: Beaver's (1968) U
  (squared SARs against df/(df-2)) by day with t tests, per-event variance
  ratios with F tests, and the cross-sectional SCAR variance that the BMP
  test adjusts for. `print()`, `tidy()`, `autoplot()`.
* `es_simulate(volume = TRUE, abnormal_volume = )` adds simulated turnover
  (drawn after the returns, so returns are unchanged for a given seed).
* New guide "Volume and volatility event studies".

## Robustness and inference

* `es_bootstrap()`: bootstrap-t, percentile, or Lyon-Barber-Tsai (1999)
  skewness-adjusted bootstrap of the mean CAR or BHAR, resampling events
  or whole event dates (clustered), with p-values `(1 + #)/(B + 1)`.
* `es_placebo()`: pseudo-event (random-date) studies on the same firms,
  giving each test's size and, with injected abnormal returns, power on
  your own data (Brown and Warner 1980, 1985), plus an empirical p-value
  for the actual result. `autoplot()` draws power curves.
* `es_sensitivity()`: reruns the study over estimation-window lengths and
  gaps, returned as an `es_compare()` object.
* `es_power()`: Brown-Warner power and size curves for several sample
  sizes.
* `es_calendar_time()` gains value weighting (`weights =` an event column
  such as market cap) and `se = "HC1"` or `"HAC"` (Newey-West, `lag`),
  matching `sandwich` exactly; the coefficient table gains `stars`.
* New guides "Robustness checks and inference" and "Long-horizon event
  studies: BHAR versus calendar time".

## Causal event studies (Goldsmith-Pinkham and Lyu 2025)

Goldsmith-Pinkham and Lyu (2025, arXiv:2511.15123) show that factor-model
abnormal returns are inconsistent for the average treatment effect on the
treated when the factor model is misspecified, and propose control-firm
counterfactuals with placebo inference. This release implements them.

* Control-firm expected-return models (`?es_control_models`): difference in
  means (`"control"`, optionally matched on pre-event returns with
  `n_match`), difference in differences (`"did"`), synthetic control
  (`"synth"`: non-negative weights, no intercept, no adding-up constraint,
  as in the paper; Abadie-style variants via `sum_to_one`/`intercept`),
  synthetic difference in differences (`"sdid"`, Arkhangelsky et al. 2021)
  and the generalized synthetic control (`"gsynth"`, Xu 2017, factors chosen
  by cross-validation). They are ordinary `es_model`s, so every
  `es_test()` statistic, `es_aar()` and `es_car()` work with them. Controls
  are "clean" firms with no event of their own around the event; pass
  `controls` to restrict the pool or give each event a matched set.
* `es_att()`: cohort ATT path and cumulative ATT with cohort weights
  \(N_s/N\), at cohort-portfolio or event level, with placebo inference
  (Arkhangelsky et al. 2021, Algorithm 4) or standard errors clustered by
  event date. `print()`, `tidy()` and `autoplot()` methods.
* New test `"cluster"`: cross-sectional t with standard errors clustered by
  event date.
* `es_simulate_panel()` simulates a firm universe with latent factors,
  selection on latent loadings and factor moves on event dates;
  `es_causal_sim()` reports bias, RMSE and interval coverage by model.
  `causal_sim_results` holds a precomputed 50-replication study.
* New vignette "Causal event studies".
* `?es_aggregate` warns that BHARs are hard to read causally (the paper's
  Lemma 1), with a demonstration in the vignette.
* Validation: `"synth"` matches `nnls`, `"sdid"` matches `synthdid` and
  `"gsynth"` matches `gsynth` (fixed number of factors) for a single
  treated firm, to numerical precision.

# eventstudyfin 0.1.0

First release (v0.1 feature set).

## Documentation and output

* `es_test()` lists the key columns first (`test`, `window`, `n`,
  `estimate`, `statistic`, `p_value`, `stars`), so p-values show when the
  result is printed.
* `vn_prices()` returns adjusted prices and returns for a Vietnamese stock
  universe. `vn_example_files()` now also writes listings, fundamentals and
  a bond-yield series, so the Vietnam vignette builds local factors end to
  end. `vn_files()` and `vn_s3()` read any table by name.
* `bw_results` regenerated after the v0.1 review fixes, with a clustered
  scenario and every CAR test.
* Documentation fixes: runnable Vietnam factor example, wrapped code lines,
  links that work on the website, and corrected simulation text.

## Data sources and factors

* `es_source_vn()` adapter for Vietnamese daily prices and corporate events
  (HOSE, HNX, UPCoM) from local files (`vn_files()`) or S3-compatible storage
  (`vn_s3()`), with configurable columns (`vn_columns()`), explicit date
  formats, adjusted-close returns and index symbols (`vn_index_symbols()`).
  `vn_example_files()` writes synthetic files for offline use.
* `es_build_factors()` builds Fama-French style factors (MKT, SMB, HML, RMW,
  CMA, UMD) from stock-level data, for markets without a factor library.
* US sources: `es_french_factors()` (Kenneth French data library via
  frenchdata), `es_source_crsp()` (CRSP through any DBI connection, with
  delisting returns) and `es_source_yahoo()` (free, via quantmod).
* New vignettes "Event studies in Vietnam" and "US data sources".

## Data layer

* `es_data()` validates long-format returns and events, builds estimation and
  event windows on a trading calendar, rolls non-trading event dates,
  applies minimum-observation and missing-return rules, and flags, drops or
  rejects overlapping events. Supports calendar-date and event-time layouts,
  and market/factor data in a separate date-level table.
* Documented, versioned input contract (`es_contract()`, `es_validate()`) and
  a data-source adapter interface (`es_source()`, `es_register_source()`,
  `es_data(source = )`) so data providers can plug in without forking.
* Documented, extensible S3 classes with predicates and validators
  (`?es_classes`).
* All errors are classed (`eventstudyfin_error_<type>`) and end with a
  `i Fix:` line.

## Models

* Built-in expected-return models: constant mean, market-adjusted, market
  model, CAPM, Fama-French three- and five-factor, Carhart four-factor.
* `es_linear_model()` and `es_model()` for user models;
  `es_register_model()` to refer to them by name.
* Exact OLS prediction-error variance for standardised abnormal returns.

## Outputs and tests

* `es_ar()`, `es_aar()`, `es_car()`, `es_bhar()`, `es_calendar_time()`.
* `es_test()` with the cross-sectional t, Brown-Warner crude dependence
  adjustment, Patell, BMP, Kolari-Pynnonen adjusted BMP, Corrado rank, sign,
  generalized sign, Kolari-Pynnonen generalized rank and skewness-adjusted t
  tests; `es_test_method()` / `es_register_test()` for user tests.
* `event_study()` one-call front door.
* `print()`, `summary()`, `tidy()`, `glance()`, `autoplot()` and `plot()`
  methods.

## Fixes from independent review

* `overlap`: overlap with another event and contamination of the estimation
  window are now checked independently (new flag value `"both"`). Before,
  an event that overlapped a later event was never checked for
  contamination.
* Date-times are converted to dates in their own time zone, not UTC. The new
  `after_close = "HH:MM"` argument moves announcements made after the close
  to the next day.
* CARs and BHARs over windows with no observed returns are `NA`, not 0. All
  tests, and the reported estimate, now use the same set of events.
* `es_calendar_time()` builds portfolios from the full return history, so
  firms without an estimation window (IPOs) and delisted firms are no longer
  dropped. The holding window no longer has to lie inside the event window.
  With an `rf` role, `model = "market"` estimates Jensen's alpha in excess
  returns.
* `es_bhar(missing = "benchmark")` (the default) fills missing returns with
  the benchmark return, as in Lyon, Barber and Tsai (1999).
* The Kolari-Pynnonen correlation is aligned by calendar date whenever dates
  exist. `min_overlap` defaults to `min(30, estimation length)` and warns
  when it zeroes every pair. The statistic is `NA` with a warning when the
  adjustment is undefined.
* The Corrado rank test weights days by `N_t / N` on unbalanced data.
* Market-adjusted model: sigma is the demeaned standard deviation with n - 1
  degrees of freedom (Brown and Warner).
* Post-event estimation windows are allowed. `es_test(measure = "bhar")`
  and `es_bhar()` share the same default window. `event_study()` passes
  `benchmark` through and reports BHARs when `measure = "bhar"`.

## Validation

* `es_simulate()` and `es_brown_warner()` for size and power studies;
  precomputed results in `bw_results`.
* Test suite checks every statistic against hand computations and against
  reference output from the archived `estudy2` package.
