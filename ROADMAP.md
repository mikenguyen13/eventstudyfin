# eventstudyfin roadmap

`eventstudyfin` is the long-term home for finance event studies
(abnormal returns around corporate and economic events). DiD-style
“event study” designs stay in **causalverse**, which will import this
package and keep a thin wrapper.

Guiding principles for every release:

- One small, predictable API:
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
  -\>
  [`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
  -\>
  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
  with
  [`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
  as a one-call front door built from the same pieces.
- Same argument names everywhere, tidy tibbles out, no hidden state
  other than the documented model/test registries.
- Every default is documented and cited; every error says what to fix.
- Every statistic is checked against hand computations and, where
  available, published or reference-implementation numbers.

## v0.1 (this release): core daily event study

Data layer

Long-format input validation (firm id, calendar date or event time,
simple returns, market/factor returns in the same or a separate table).

Trading-calendar event time (calendar inferred from market data or
supplied), non-trading event dates rolled forward/backward/dropped.

Estimation/event windows, gap handling, minimum-observation rule,
missing (thin-trading) returns in the event window, overlapping and
contaminating events (flag / drop / error).

Classed, actionable errors (`eventstudyfin_error_*`).

Documented, versioned input contract
([`es_contract()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md)),
exported validators
([`es_validate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_validate.md)),
and a data-source adapter interface
([`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md),
[`es_register_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md),
`es_data(source = )`) so data providers can plug in without forking.

Documented, extensible S3 classes with exported predicates and
validators
([`is_es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md),
[`validate_es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md),
…).

Expected-return models (pluggable `es_model` objects + registry)

Constant mean, market-adjusted, market model, CAPM (alpha = 0),
Fama-French 3, Fama-French 5, Carhart 4.

[`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md)
for any OLS factor model,
[`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md)
for arbitrary user models,
[`es_register_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_register_model.md).

Exact OLS prediction-error variance used for standardisation.

Outputs

AR, AAR, CAR, CAAR (with confidence bands), BHAR.

Calendar-time portfolio regression (equal-weighted, OLS).

Tests (pluggable `es_test_method` objects + registry)

Cross-sectional t, Brown-Warner crude dependence adjustment, Patell,
BMP, Kolari-Pynnonen adjusted BMP, Corrado rank (Cowan multi-day), sign,
generalized sign (Cowan), Kolari-Pynnonen generalized rank,
skewness-adjusted t (for BHAR).

Reporting and validation

S3 classes with `print`, `summary`, `tidy`, `glance`, `autoplot`/`plot`.

Simulated datasets;
[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md)
and Brown-Warner (1985) style size/power simulation
[`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md).

Vignettes, `llms.txt`, pkgdown site, GitHub Actions.

## v0.2: inference robustness and causal estimators

Control-firm counterfactuals robust to factor-model misspecification
(Goldsmith-Pinkham and Lyu 2025): difference in means, DiD, synthetic
control, synthetic DiD, generalized synthetic control; cohort ATT
([`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md))
with placebo and event-date clustered inference; the `"cluster"` test;
misspecification simulator and Monte Carlo.

Negative synthetic-control weights with ridge regularisation and a
cross-validated penalty (`es_model_synth(negative = TRUE)`), and
characteristic-matched control helpers
([`es_match_controls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_match_controls.md)).

Gsynth forecast variance from pseudo-treated controls, the core of Xu’s
(2017) parametric bootstrap (`es_model_gsynth(variance = "pseudo")`).

Return definitions: log/excess returns, returns from prices with
dividends and splits, winsorizing/trimming, thin-trading screen.

Comparison and publication tables
([`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md),
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md),
[`es_windows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_windows.md),
[`es_attrition()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_attrition.md)).

Clustered/two-way standard errors for CAR regressions; Sefcik-Thompson
portfolio inference
([`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md));
subsample difference tests
([`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md)).

Event-date clustering corrections: event-date portfolios with crude
dependence per date (`test = "date_portfolio"`), Kolari-Pynnonen
adjusted Patell (`"adj_patell"`).

Bootstrap: skewness-adjusted bootstrap for BHAR (Lyon, Barber and Tsai
1999), bootstrap-t and percentile with event or date resampling
([`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md));
placebo studies
([`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md)),
estimation-window sensitivity, power curves.

Wild (cluster) bootstrap for CARs (`es_bootstrap(method = "wild")`).

Calendar-time portfolios: value weighting, HC and Newey-West standard
errors.

Calendar-time WLS by portfolio size
(`es_calendar_time(regression = "wls")`).

Calendar-time regressions with time-varying factor loadings as the
portfolio’s composition changes (Mitchell and Stafford 2000).

Abnormal volume and volatility
([`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md),
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md)).

Characteristic-matched controls
([`es_match_controls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_match_controls.md):
distance or Lyon-Barber-Tsai size/book-to-market rules, exact cells,
point in time), reference-portfolio benchmarks per event
(`es_data(market_by = )`), and the Ikenberry, Lakonishok and Vermaelen
(1995) pseudo-portfolio bootstrap
([`es_pseudo_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pseudo_portfolio.md)).

BHAR without a fitted model (Barber and Lyon 1997):
[`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
on an `es_data` object, against the market or any reference-portfolio
role, keeps events without an estimation window (IPOs).

Wilcoxon signed-rank, Kolari-Pynnonen adjusted Patell, Corrado-Zivney
sign, Hall (1992) skewness-corrected, sign-flip permutation and Dutta,
Knif, Kolari and Pynnonen (2018) long-horizon tests; `p_adjust` in
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md);
sup-t uniform bands in
[`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md).

Campbell-Wasley (1993) cumulative rank test: identical to the
`"corrado"` test with Corrado-Zivney scaling and Cowan’s multi-day sum.

Lamb (1995) and Sanders-Robins (1991) tests, once their formulas can be
checked against the original papers (no verifiable public source: the
one open implementation of Lamb is flagged by its own authors as
unconfirmed, and none exists for Sanders-Robins).

Cross-sectional regression of CARs on firm characteristics
([`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)),
with WLS on 1/var(CAR).

## v0.3: data helpers (outside the core)

Core `Imports` stay minimal. Data access lives in adapters built on the
v0.1 source interface
([`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)),
shipped as separate packages or behind `Suggests`, so no vendor or
connection code enters the estimation engine.

Kenneth French factors
([`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md)),
CRSP via DBI with delisting returns
([`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md)),
Yahoo
([`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)).

Vietnam adapter for daily prices and corporate events from files or S3
storage
([`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md)),
and local Fama-French factors
([`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md)).

Caching of downloads; CRSP share and exchange code filters, monthly
files and CIZ-format defaults.

Vietnam: price-limit-hit flags, a risk-free helper from bond yields, a
value-weighted market from shares outstanding (Dimson and
Scholes-Williams betas now ship as models).

Compustat / IBES event-date adapters (earnings announcement dates with
after-hours adjustment) in the same style.

Adapter conformance test kit
([`es_check_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_source.md))
so third-party adapters can verify they meet the input contract.

Trade-to-trade returns for thinly traded securities (Maynes and Rumsey
1993) and Scholes-Williams / Dimson betas.

## v0.4: multi-country and multi-asset

Per-event market index (`es_data(market_by = )`).

Multi-country studies: per-exchange trading calendars, local versus
world market models, currency conversion, non-synchronous trading
adjustments.

Bond and CDS event studies (abnormal yield/spread changes).

Multiple-event and multiple-firm-per-event (portfolio) designs.

## v0.5: intraday and high-frequency events

Any-frequency alignment to event time
([`es_event_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_time.md)),
so intraday bars run through the event-time layout.

Intraday event windows (minute/second data) with timestamps and time
zones, overnight gaps, and market-hours calendars
([`es_intraday_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_returns.md),
[`es_intraday_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_test.md)
with data-driven windows).

GARCH(1,1), GJR-GARCH and EGARCH variance models;
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md)
on a GARCH fit gives conditional abnormal volatility.

Intraday volatility and volume measures
([`es_intraday_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_test.md)
on squared returns or turnover against same-clock-time control days).

## v1.0: stable API

API freeze with deprecation policy (lifecycle).

CRAN release (maintainer’s decision).

causalverse imports eventstudyfin and keeps a thin wrapper.

Reproduce published tables where data are public, and archive reference
outputs from other implementations.
