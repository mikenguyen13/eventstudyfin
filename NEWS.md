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
