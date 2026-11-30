# Changelog

## eventstudyfin 0.1.0

First release (v0.1 feature set).

### Documentation and output

- [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
  lists the key columns first (`test`, `window`, `n`, `estimate`,
  `statistic`, `p_value`, `stars`), so p-values show when the result is
  printed.
- [`vn_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_prices.md)
  returns adjusted prices and returns for a Vietnamese stock universe.
  [`vn_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_example_files.md)
  now also writes listings, fundamentals and a bond-yield series, so the
  Vietnam vignette builds local factors end to end.
  [`vn_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md)
  and
  [`vn_s3()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md)
  read any table by name.
- `bw_results` regenerated after the v0.1 review fixes, with a clustered
  scenario and every CAR test.
- Documentation fixes: runnable Vietnam factor example, wrapped code
  lines, links that work on the website, and corrected simulation text.

### Data sources and factors

- [`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md)
  adapter for Vietnamese daily prices and corporate events (HOSE, HNX,
  UPCoM) from local files
  ([`vn_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md))
  or S3-compatible storage
  ([`vn_s3()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md)),
  with configurable columns
  ([`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md)),
  explicit date formats, adjusted-close returns and index symbols
  ([`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md)).
  [`vn_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_example_files.md)
  writes synthetic files for offline use.
- [`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md)
  builds Fama-French style factors (MKT, SMB, HML, RMW, CMA, UMD) from
  stock-level data, for markets without a factor library.
- US sources:
  [`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md)
  (Kenneth French data library via frenchdata),
  [`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md)
  (CRSP through any DBI connection, with delisting returns) and
  [`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)
  (free, via quantmod).
- New vignettes “Event studies in Vietnam” and “US data sources”.

### Data layer

- [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
  validates long-format returns and events, builds estimation and event
  windows on a trading calendar, rolls non-trading event dates, applies
  minimum-observation and missing-return rules, and flags, drops or
  rejects overlapping events. Supports calendar-date and event-time
  layouts, and market/factor data in a separate date-level table.
- Documented, versioned input contract
  ([`es_contract()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md),
  [`es_validate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_validate.md))
  and a data-source adapter interface
  ([`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md),
  [`es_register_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md),
  `es_data(source = )`) so data providers can plug in without forking.
- Documented, extensible S3 classes with predicates and validators
  ([`?es_classes`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md)).
- All errors are classed (`eventstudyfin_error_<type>`) and end with a
  `i Fix:` line.

### Models

- Built-in expected-return models: constant mean, market-adjusted,
  market model, CAPM, Fama-French three- and five-factor, Carhart
  four-factor.
- [`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md)
  and
  [`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md)
  for user models;
  [`es_register_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_register_model.md)
  to refer to them by name.
- Exact OLS prediction-error variance for standardised abnormal returns.

### Outputs and tests

- [`es_ar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
  [`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
  [`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
  [`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
  [`es_calendar_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_calendar_time.md).
- [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
  with the cross-sectional t, Brown-Warner crude dependence adjustment,
  Patell, BMP, Kolari-Pynnonen adjusted BMP, Corrado rank, sign,
  generalized sign, Kolari-Pynnonen generalized rank and
  skewness-adjusted t tests;
  [`es_test_method()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_method.md)
  /
  [`es_register_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_register_model.md)
  for user tests.
- [`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
  one-call front door.
- [`print()`](https://rdrr.io/r/base/print.html),
  [`summary()`](https://rdrr.io/r/base/summary.html),
  [`tidy()`](https://generics.r-lib.org/reference/tidy.html),
  [`glance()`](https://generics.r-lib.org/reference/glance.html),
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  and [`plot()`](https://rdrr.io/r/graphics/plot.default.html) methods.

### Fixes from independent review

- `overlap`: overlap with another event and contamination of the
  estimation window are now checked independently (new flag value
  `"both"`). Before, an event that overlapped a later event was never
  checked for contamination.
- Date-times are converted to dates in their own time zone, not UTC. The
  new `after_close = "HH:MM"` argument moves announcements made after
  the close to the next day.
- CARs and BHARs over windows with no observed returns are `NA`, not 0.
  All tests, and the reported estimate, now use the same set of events.
- [`es_calendar_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_calendar_time.md)
  builds portfolios from the full return history, so firms without an
  estimation window (IPOs) and delisted firms are no longer dropped. The
  holding window no longer has to lie inside the event window. With an
  `rf` role, `model = "market"` estimates Jensen’s alpha in excess
  returns.
- `es_bhar(missing = "benchmark")` (the default) fills missing returns
  with the benchmark return, as in Lyon, Barber and Tsai (1999).
- The Kolari-Pynnonen correlation is aligned by calendar date whenever
  dates exist. `min_overlap` defaults to `min(30, estimation length)`
  and warns when it zeroes every pair. The statistic is `NA` with a
  warning when the adjustment is undefined.
- The Corrado rank test weights days by `N_t / N` on unbalanced data.
- Market-adjusted model: sigma is the demeaned standard deviation with
  n - 1 degrees of freedom (Brown and Warner).
- Post-event estimation windows are allowed. `es_test(measure = "bhar")`
  and
  [`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
  share the same default window.
  [`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
  passes `benchmark` through and reports BHARs when `measure = "bhar"`.

### Validation

- [`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md)
  and
  [`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md)
  for size and power studies; precomputed results in `bw_results`.
- Test suite checks every statistic against hand computations and
  against reference output from the archived `estudy2` package.
