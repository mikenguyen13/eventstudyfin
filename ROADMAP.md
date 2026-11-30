# eventstudyfin roadmap

`eventstudyfin` is the long-term home for finance event studies (abnormal
returns around corporate and economic events). DiD-style "event study"
designs stay in **causalverse**, which will import this package and keep a
thin wrapper.

Guiding principles for every release:

* One small, predictable API: `es_data()` -> `es_fit()` -> `es_test()`, with
  `event_study()` as a one-call front door built from the same pieces.
* Same argument names everywhere, tidy tibbles out, no hidden state other
  than the documented model/test registries.
* Every default is documented and cited; every error says what to fix.
* Every statistic is checked against hand computations and, where
  available, published or reference-implementation numbers.

## v0.1 (this release): core daily event study

Data layer

- [x] Long-format input validation (firm id, calendar date or event time,
      simple returns, market/factor returns in the same or a separate table).
- [x] Trading-calendar event time (calendar inferred from market data or
      supplied), non-trading event dates rolled forward/backward/dropped.
- [x] Estimation/event windows, gap handling, minimum-observation rule,
      missing (thin-trading) returns in the event window, overlapping and
      contaminating events (flag / drop / error).
- [x] Classed, actionable errors (`eventstudyfin_error_*`).
- [x] Documented, versioned input contract (`es_contract()`), exported
      validators (`es_validate()`), and a data-source adapter interface
      (`es_source()`, `es_register_source()`, `es_data(source = )`) so data
      providers can plug in without forking.
- [x] Documented, extensible S3 classes with exported predicates and
      validators (`is_es_data()`, `validate_es_fit()`, ...).

Expected-return models (pluggable `es_model` objects + registry)

- [x] Constant mean, market-adjusted, market model, CAPM (alpha = 0),
      Fama-French 3, Fama-French 5, Carhart 4.
- [x] `es_linear_model()` for any OLS factor model, `es_model()` for
      arbitrary user models, `es_register_model()`.
- [x] Exact OLS prediction-error variance used for standardisation.

Outputs

- [x] AR, AAR, CAR, CAAR (with confidence bands), BHAR.
- [x] Calendar-time portfolio regression (equal-weighted, OLS).

Tests (pluggable `es_test_method` objects + registry)

- [x] Cross-sectional t, Brown-Warner crude dependence adjustment, Patell,
      BMP, Kolari-Pynnonen adjusted BMP, Corrado rank (Cowan multi-day),
      sign, generalized sign (Cowan), Kolari-Pynnonen generalized rank,
      skewness-adjusted t (for BHAR).

Reporting and validation

- [x] S3 classes with `print`, `summary`, `tidy`, `glance`, `autoplot`/`plot`.
- [x] Simulated datasets; `es_simulate()` and Brown-Warner (1985) style
      size/power simulation `es_brown_warner()`.
- [x] Vignettes, `llms.txt`, pkgdown site, GitHub Actions.

## v0.2: inference robustness

- [ ] Event-date clustering corrections: portfolio (calendar-day) aggregation
      of clustered events, Kolari-Pynnonen adjustment for the Patell test,
      cross-sectional-correlation-robust tests (crude dependence by
      calendar date), clustered/two-way standard errors for CAR regressions.
- [ ] Bootstrap tests: skewness-adjusted bootstrap for BHAR (Lyon, Barber
      and Tsai 1999), wild bootstrap for CARs.
- [ ] Calendar-time portfolios: value weighting, WLS by portfolio size,
      Newey-West / HC standard errors, rolling factor loadings
      (Mitchell and Stafford 2000; Fama 1998).
- [ ] Matched control-firm and reference-portfolio benchmarks for BHAR
      (size/book-to-market matching; Barber and Lyon 1997). Together with
      a market/reference benchmark computed straight from `es_data()`, this
      lets BHAR studies keep events without an estimation window (IPOs);
      today `es_bhar()` needs a fitted model, while `es_calendar_time()`
      already keeps such events.
- [ ] Wilcoxon signed-rank and Campbell-Wasley rank variants; Kolari-Pynnonen
      adjusted Patell; Lamb (1995) and Sanders-Robins tests.
- [ ] Cross-sectional regression of CARs on firm characteristics
      (`es_cross_section()`), with WLS on 1/var(CAR).

## v0.3: data helpers (outside the core)

Core `Imports` stay minimal. Data access lives in adapters built on the
v0.1 source interface (`es_source()`), with their dependencies in
`Suggests`, so no vendor or connection code enters the estimation engine.
The adapters can move to sibling packages later without API changes.

- [x] DataCore (Vietnam) adapter: API, MinIO and file backends, event file
      with explicit date formats, adjusted-close returns.
- [x] `es_build_factors()`: local Fama-French factors (Vietnam worked case).
- [x] Kenneth French factors (`es_french_factors()`), CRSP via DBI with
      delisting returns (`es_source_crsp()`), Yahoo (`es_source_yahoo()`).
- [ ] Caching of downloaded data; CRSP share and exchange code filters and
      monthly files; CIZ-format defaults.
- [ ] Vietnam: price-limit-hit flags, Dimson and Scholes-Williams betas for
      thin trading, a risk-free helper from bond yields, VN-Index and
      value-weighted market from DataCore shares outstanding.
- [ ] Compustat / IBES event-date adapters (earnings announcement dates
      with after-hours adjustment) in the same style.
- [ ] Adapter conformance test kit (`es_check_source()`) so third-party
      adapters can verify they meet the input contract.
- [ ] Trade-to-trade returns for thinly traded securities
      (Maynes and Rumsey 1993) and Scholes-Williams / Dimson betas.

## v0.4: multi-country and multi-asset

- [ ] Multi-country studies: per-exchange trading calendars, local versus
      world market models, currency conversion, non-synchronous trading
      adjustments.
- [ ] Bond and CDS event studies (abnormal yield/spread changes).
- [ ] Multiple-event and multiple-firm-per-event (portfolio) designs.

## v0.5: intraday and high-frequency events

- [ ] Intraday event windows (minute/second data) with timestamps and
      time zones, overnight gaps, and market-hours calendars.
- [ ] Volatility and volume event studies (abnormal volume, abnormal
      volatility, GARCH-based expected returns).

## v1.0: stable API

- [ ] API freeze with deprecation policy (lifecycle).
- [ ] CRAN release (maintainer's decision).
- [ ] causalverse imports eventstudyfin and keeps a thin wrapper.
- [ ] Reproduce published tables where data are public, and archive
      reference outputs from other implementations.
