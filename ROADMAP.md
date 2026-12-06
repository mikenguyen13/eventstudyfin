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

## v0.2: inference robustness and causal estimators

- [x] Control-firm counterfactuals robust to factor-model misspecification
      (Goldsmith-Pinkham and Lyu 2025): difference in means, DiD, synthetic
      control, synthetic DiD, generalized synthetic control; cohort ATT
      (`es_att()`) with placebo and event-date clustered inference; the
      `"cluster"` test; misspecification simulator and Monte Carlo.
- [x] Negative synthetic-control weights with ridge regularisation and a
      cross-validated penalty (`es_model_synth(negative = TRUE)`), and
      characteristic-matched control helpers (`es_match_controls()`).
- [x] Gsynth forecast variance from pseudo-treated controls, the core of
      Xu's (2017) parametric bootstrap (`es_model_gsynth(variance = "pseudo")`).
- [x] Return definitions: log/excess returns, returns from prices with
      dividends and splits, winsorizing/trimming, thin-trading screen.
- [x] Comparison and publication tables (`es_compare()`, `es_table()`,
      `es_windows()`, `es_attrition()`).
- [x] Clustered/two-way standard errors for CAR regressions; Sefcik-Thompson
      portfolio inference (`es_cross_section()`); subsample difference
      tests (`es_split()`).
- [x] Event-date clustering corrections: event-date portfolios with crude
      dependence per date (`test = "date_portfolio"`), Kolari-Pynnonen
      adjusted Patell (`"adj_patell"`).
- [x] Bootstrap: skewness-adjusted bootstrap for BHAR (Lyon, Barber and
      Tsai 1999), bootstrap-t and percentile with event or date
      resampling (`es_bootstrap()`); placebo studies (`es_placebo()`),
      estimation-window sensitivity, power curves.
- [x] Wild (cluster) bootstrap for CARs (`es_bootstrap(method = "wild")`).
- [x] Calendar-time portfolios: value weighting, HC and Newey-West standard
      errors.
- [x] Calendar-time WLS by portfolio size (`es_calendar_time(regression = "wls")`).
- [x] Calendar-time abnormal returns with each member's own factor loadings,
      so the benchmark follows the portfolio's composition
      (`es_calendar_time(loadings = "firm")`; Lyon, Barber and Tsai 1999).
- [x] Abnormal volume and volatility (`es_volume()`, `es_volatility()`).
- [x] Characteristic-matched controls (`es_match_controls()`: distance or
      Lyon-Barber-Tsai size/book-to-market rules, exact cells, point in time),
      reference-portfolio benchmarks per event (`es_data(market_by = )`), and
      the Ikenberry, Lakonishok and Vermaelen (1995) pseudo-portfolio
      bootstrap (`es_pseudo_portfolio()`).
- [x] BHAR without a fitted model (Barber and Lyon 1997): `es_bhar()` on an
      `es_data` object, against the market or any reference-portfolio role,
      keeps events without an estimation window (IPOs).
- [x] Wilcoxon signed-rank, Kolari-Pynnonen adjusted Patell, Corrado-Zivney
      sign, Hall (1992) skewness-corrected, sign-flip permutation and Dutta,
      Knif, Kolari and Pynnonen (2018) long-horizon tests; `p_adjust` in
      `es_test()`; sup-t uniform bands in `es_aar()`.
- [x] Campbell-Wasley (1993) cumulative rank test: identical to the
      `"corrado"` test with Corrado-Zivney scaling and Cowan's multi-day sum.
- [ ] Lamb (1995) and Sanders-Robins (1991) tests, once their formulas can
      be checked against the original papers (no verifiable public source:
      the one open implementation of Lamb is flagged by its own authors as
      unconfirmed, and none exists for Sanders-Robins).
- [x] Cross-sectional regression of CARs on firm characteristics
      (`es_cross_section()`), with WLS on 1/var(CAR).

## v0.3: data helpers (outside the core)

Core `Imports` stay minimal. Data access lives in adapters built on the
v0.1 source interface (`es_source()`), shipped as separate packages or behind
`Suggests`, so no vendor or connection code enters the estimation engine.

- [x] Kenneth French factors (`es_french_factors()`), CRSP via DBI with
      delisting returns (`es_source_crsp()`), Yahoo (`es_source_yahoo()`).
- [x] Vietnam adapter for daily prices and corporate events from files or
      S3 storage (`es_source_vn()`), and local Fama-French factors
      (`es_build_factors()`).
- [x] Opt-in caching of downloads (`cache = es_cache_dir()`); CRSP share
      and exchange code filters, monthly files and the CIZ format
      (`es_source_crsp(format = "ciz", frequency = "monthly")`).
- [x] Vietnam: price-limit-hit flags (`vn_limit_hits()`), a risk-free rate
      from bond yields (`es_rf_from_yield()`), a value-weighted market from
      shares outstanding (`es_market_return()`); Dimson and Scholes-Williams
      betas ship as models.
- [x] Compustat / IBES earnings-announcement dates with after-hours
      adjustment (`es_events_ibes()`, `es_events_compustat()`).
- [x] Adapter conformance test kit (`es_check_source()`) so third-party
      adapters can verify they meet the input contract.
- [x] Trade-to-trade returns for thinly traded securities
      (Maynes and Rumsey 1993) and Scholes-Williams / Dimson betas.

## v0.4: multi-country and multi-asset

- [x] Per-event market index (`es_data(market_by = )`).
- [x] Multi-country studies: per-exchange trading calendars (`market_by`
      or a list `calendar`), local versus world market models
      (`model = "world"`), currency conversion (`es_convert_currency()`),
      non-synchronous closes (`es_lag_returns()`).
- [x] Bond and CDS event studies: abnormal spread and yield changes
      (`es_spread_changes()`) against an index or rating benchmark.
- [x] Multiple-event and multiple-firm-per-event (portfolio) designs
      (`es_portfolio()`: by event date, any event column, firm, or pooled).

## v0.5: intraday and high-frequency events

- [x] Any-frequency alignment to event time (`es_event_time()`), so intraday
      bars run through the event-time layout.
- [x] Intraday event windows (minute/second data) with timestamps and
      time zones, overnight gaps, and market-hours calendars
      (`es_intraday_returns()`, `es_intraday_test()` with data-driven windows).
- [x] GARCH(1,1), GJR-GARCH and EGARCH variance models; `es_volatility()` on
      a GARCH fit gives conditional abnormal volatility.
- [x] Intraday volatility and volume measures (`es_intraday_test()` on
      squared returns or turnover against same-clock-time control days).

## v0.6: outcomes beyond returns

- [x] Event studies of any firm-level outcome with the same windows, tests
      and plots (`es_outcome()`: log, asinh and first-difference
      transforms; mean, market, market-adjusted and zero normal models);
      `es_volume()` is the turnover case.
- [x] Liquidity from daily data: closing quoted spread, Amihud,
      Corwin-Schultz, Abdi-Ranaldo, Roll, zero-return days, range
      volatility (`es_liquidity()`).
- [x] Market quality from trades and quotes: Lee-Ready, EMO, quote and tick
      signing (`es_sign_trades()`); quoted, effective and realized spreads,
      price impact, depth, order imbalance by trade size, BJZZ retail order
      imbalance and Kyle's lambda (`es_microstructure()`); PIN
      (`es_pin()`).
- [x] Flows: foreign, insider or institutional net buying and fund flows
      (`es_flows()`); analyst coverage, dispersion and revisions
      (`es_consensus()`).
- [x] Bond returns against rating-maturity portfolios
      (Bessembinder, Kahle, Maxwell and Xu 2009; `es_bond_returns()`) and
      the option-implied announcement move (`es_implied_move()`).
- [x] Abnormal operating performance against performance-matched controls
      (Barber and Lyon 1996; `es_operating()`).
- [x] Spillovers to rivals, suppliers and customers (`es_spillover()`) and
      market-wide events by announcement-day regressions
      (`es_market_event()`).

## v1.0: stable API

- [x] Deprecation policy with lifecycle stages and badges
      (CONTRIBUTING.md, "Changing exported functions").
- [ ] API freeze at 1.0 (maintainer's decision).
- [ ] CRAN release (maintainer's decision).
- [ ] causalverse imports eventstudyfin and keeps a thin wrapper.
- [x] Archive reference outputs from other implementations (estudy2,
      erer) and test against them.
- [ ] Reproduce published tables where data are public.
