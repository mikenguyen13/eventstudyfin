# eventstudyfin 0.0.0.9000

First release candidate (v0.1 feature set).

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

## Validation

* `es_simulate()` and `es_brown_warner()` for size and power studies;
  precomputed results in `bw_results`.
* Test suite checks every statistic against hand computations and against
  reference output from the archived `estudy2` package.
