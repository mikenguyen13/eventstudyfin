# eventstudyfin <img src="man/figures/logo.svg" align="right" height="138" alt="eventstudyfin logo" />

<!-- badges: start -->
[![R-CMD-check](https://github.com/mikenguyen13/eventstudyfin/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/mikenguyen13/eventstudyfin/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/mikenguyen13/eventstudyfin/actions/workflows/pkgdown.yaml/badge.svg)](https://mikenguyen13.github.io/eventstudyfin/)
[![Lifecycle: stable](https://img.shields.io/badge/lifecycle-stable-brightgreen.svg)](https://lifecycle.r-lib.org/articles/stages.html#stable)
<!-- badges: end -->

Finance event studies in R: abnormal returns, CAR, CAAR, BHAR,
calendar-time portfolios, and a validated battery of test statistics.

**eventstudyfin** is for the finance tradition of event studies (Fama,
Fisher, Jensen and Roll 1969; Brown and Warner 1985; MacKinlay 1997): did an
announcement move stock prices more than they would normally have moved? For
difference-in-differences style "event study" designs, see
[causalverse](https://github.com/mikenguyen13/causalverse).

## Installation

```r
# install.packages("pak")
pak::pak("mikenguyen13/eventstudyfin")
```

## Example

```r
library(eventstudyfin)

# One call ...
es <- event_study(sim_returns, sim_events, market = "mkt",
                  model = "market", window = c(-1, 1))
es
autoplot(es)

# ... or the same thing as three inspectable steps
d   <- es_data(sim_returns, sim_events, market = "mkt",
               estimation_window = c(-250, -11), event_window = c(-10, 10))
fit <- es_fit(d, model = "market")
es_test(fit, test = c("t", "bmp", "kp", "grank"),
        window = list(c(0, 0), c(-1, 1)))
es_aar(fit)                 # AAR / CAAR with confidence bands
es_car(fit, c(-1, 1))       # per-event CARs with covariates

# Factor models are misspecified in practice; control-firm counterfactuals
# (Goldsmith-Pinkham and Lyu 2025) need non-event firms in `returns`
sim <- es_simulate_panel(n_firms = 300, seed = 1)
d2  <- es_data(sim$returns, sim$events, market = "mkt", event_window = c(-5, 10))
es_att(d2, model = "synth", window = c(0, 5), n_placebo = 50)
```

## Documentation

Two articles, on the [website](https://mikenguyen13.github.io/eventstudyfin/)
and in the package:

* **Quick start** (`vignette("eventstudyfin")`): from data to result in
  five minutes.
* **The complete guide** (`vignette("complete-guide")`): the full method,
  written like a paper. Design, models, inference, dollar value created,
  heterogeneity, mechanisms, causal estimators, robustness, long horizons,
  reporting, data sources, validation and extending the package.

On the website only:

* **[Stock exchanges](https://mikenguyen13.github.io/eventstudyfin/articles/exchanges.html)**:
  a live world map of 48 exchanges, with trading hours, daily price
  limits, settlement and Yahoo tickers for each.
* **[Free stock market data, country by country](https://mikenguyen13.github.io/eventstudyfin/articles/data-sources.html)**:
  where to get free prices, indices and event dates for each market, from
  Yahoo, CRAN packages, free APIs, SEC EDGAR and MCP servers.
* **Case studies** on real data that anyone can download, one market and
  one well-known event each:
  [United States](https://mikenguyen13.github.io/eventstudyfin/articles/fomc-industries.html) (FOMC announcements),
  [Brazil](https://mikenguyen13.github.io/eventstudyfin/articles/brazil-election-2022.html) (2022 election),
  [United Kingdom](https://mikenguyen13.github.io/eventstudyfin/articles/uk-brexit.html) (Brexit referendum),
  [Germany](https://mikenguyen13.github.io/eventstudyfin/articles/germany-bayer-roundup.html) (Bayer and the Roundup verdicts),
  [China](https://mikenguyen13.github.io/eventstudyfin/articles/china-trade-war.html) (2018 US tariffs),
  [Japan](https://mikenguyen13.github.io/eventstudyfin/articles/japan-boj-negative-rates.html) (negative interest rates),
  [India](https://mikenguyen13.github.io/eventstudyfin/articles/india-adani-hindenburg.html) (Adani and the Hindenburg report),
  [South Korea](https://mikenguyen13.github.io/eventstudyfin/articles/korea-martial-law.html) (martial law),
  [Vietnam](https://mikenguyen13.github.io/eventstudyfin/articles/vietnam-dividends.html) (cash dividends, also
  [in Vietnamese](https://mikenguyen13.github.io/eventstudyfin/articles/vietnam-dividends-vi.html)),
  [Southeast Asia](https://mikenguyen13.github.io/eventstudyfin/articles/asean-liberation-day-tariffs.html) (2025 US tariffs),
  [Saudi Arabia](https://mikenguyen13.github.io/eventstudyfin/articles/saudi-arabia-msci-upgrade.html) (MSCI upgrade),
  [Turkey](https://mikenguyen13.github.io/eventstudyfin/articles/turkey-lira-crisis-2018.html) (2018 lira crisis),
  [South Africa](https://mikenguyen13.github.io/eventstudyfin/articles/south-africa-nenegate.html) (the finance minister's dismissal)
  and [automakers worldwide](https://mikenguyen13.github.io/eventstudyfin/articles/global-autos.html) (2025 US auto tariff).

## What is in the box

| Step | Functions |
|---|---|
| Data | `es_data()`: long-format validation, trading-calendar event time, estimation/event windows, thin trading, overlapping events, actionable errors, trade-to-trade intervals, per-event market index; `es_event_time()` aligns intraday or any-frequency data |
| Models | Factor models `"mean"`, `"market_adjusted"`, `"market"`, `"capm"`, `"ff3"`, `"carhart"`, `"ff5"`, `"ff6"`, q-factor `"q4"` and `"q5"`, mispricing `"sy4"`, behavioural `"dhs3"`, Barillas-Shanken `"bs6"`, with `es_factors()` to download them; the factor zoo `es_model_zoo()` (principal components of the 153 Jensen-Kelly-Pedersen factors from `es_jkp_factors()`, the Chen-Zimmermann predictors from `es_cz_factors()`, or any set); thin trading `"scholes_williams"`, `"dimson"`, `"trade_to_trade"`; multi-country `"world"` (home and world index); volatility `"garch"`, `"gjr_garch"`, `"egarch"`; control-firm models `"control"`, `"did"`, `"synth"` (optionally ridge weights that may be negative), `"classo"` (constrained lasso), `"sdid"`, `"gsynth"` (analytic or pseudo-treated variance) (Goldsmith-Pinkham and Lyu 2025); characteristic-based benchmark `es_model_char()` (Bessembinder, Cooper and Zhang 2019, also matched on expected return); your own via `es_linear_model()` / `es_model()` |
| Outputs | `es_ar()`, `es_aar()`, `es_car()`, `es_bhar()` (also straight from `es_data()`, keeping IPOs), `es_calendar_time()`, `es_att()` (cohort ATT with placebo or event-date clustered inference), `es_conformal()` (exact conformal tests and intervals for one treated firm or event date, Chernozhukov-Wuthrich-Zhu) |
| Panel designs | `es_panel()`: dynamic TWFE, Sun-Abraham, Callaway-Sant'Anna, de Chaisemartin-D'Haultfoeuille, Borusyak-Jaravel-Spiess imputation and stacked DiD (Wing-Freedman-Hollingsworth weights), `es_bacon()`, `es_honest()` (Rambachan-Roth sensitivity to parallel-trends violations), `es_synth()` with placebo, in-time and leave-one-out checks |
| Tests | `"t"`, `"crude"`, `"patell"`, `"adj_patell"`, `"bmp"`, `"kp"`, `"corrado"`, `"cz_sign"`, `"sign"`, `"gen_sign"`, `"grank"`, `"wilcoxon"`, `"skew_adj_t"`, `"hall"`, `"permutation"`, `"cluster"`, `"dutta"`, `"date_portfolio"`, `"egls"` (Sanders-Robins), `"lamb"`, `"crs"` (Canay-Romano-Shaikh randomization test for few event dates), `"pooled"` and `"fama_macbeth"` (long-run monthly abnormal returns, Bessembinder-Cooper-Zhang); multiple-testing `p_adjust`; sup-t uniform bands; your own via `es_test_method()`; `es_diagnose()` checks their assumptions on your sample and recommends the tests that survive |
| Returns | Simple or log, raw or excess, built from prices (`es_returns_from_prices()`), winsorizing/trimming, thin-trading screen |
| Analyses | `es_compare()` (models x tests x windows), `es_portfolio()` (event portfolios by date, group or firm), `es_cross_section()` (OLS/WLS, HC/clustered, Sefcik-Thompson), `es_cross_section_days()` (one-date cross-sections tested against placebo days, Cohn et al. 2026), `es_market_response()` (Rigobon-Sack and Gurkaynak-Kisacikoglu-Wright identification of the response to announcement news), `es_split()`, `es_volume()`, `es_volatility()`, `es_value()` (money value created, across currencies and in constant prices) |
| Robustness | `es_bootstrap()` (bootstrap-t, percentile, skewness-adjusted, wild cluster), `es_placebo()`, `es_sensitivity()`, `es_power()`, `es_pseudo_portfolio()` (Ikenberry); `es_match_controls()` (size/book-to-market matching); calendar time with value weights, WLS by portfolio size, firm-level loadings and Newey-West errors |
| Reporting | `es_table()` (data frame, Markdown, HTML, LaTeX, gt), `es_attrition()`, `print()`, `summary()`; broom `tidy()`/`glance()`/`augment()`, so modelsummary, texreg and lmtest work; `autoplot()` and `fortify()` for ggplot2 |
| Data sources | Exchange profiles keyed by ISO 10383 MIC with cited rules (`es_exchange()`, `es_exchanges()`: time zone, hours, settlement, dated price limits, indices, Yahoo tickers) and a conformance kit to add your own (`es_check_exchange()`); price and event tables from any vendor (`es_source_tables()`, `es_source_files()`, `es_source_s3()`, DataCore for Vietnam with `es_source_datacore()`), price-limit flags (`es_limit_hits()`), standard event types (`es_event_types()`); multi-country samples (per-exchange calendars via `market_by`, `es_convert_currency()`, `es_lag_returns()`); CRSP via DBI (legacy or CIZ format, daily or monthly, common-stock and exchange filters, delisting returns); IBES and Compustat earnings dates (`es_events_ibes()`, `es_events_compustat()`); bond and CDS spread changes (`es_spread_changes()`); Kenneth French factors; Yahoo worldwide (`es_source_yahoo(exchange = )`); opt-in download cache (`es_cache_dir()`); local factors, market and risk-free rate with `es_build_factors()`, `es_market_return()`, `es_rf_from_yield()` |
| Validation | `es_simulate()`, `es_brown_warner()` size/power simulation; `es_simulate_panel()`, `es_causal_sim()` bias and coverage under factor-model misspecification; `es_exclusion_sim()` what masking, dropping or keeping overlapping and confounded events does |

## Design

* **One pipeline, one front door.** `es_data()` -> `es_fit()` -> `es_test()`,
  with `event_study()` taking the same arguments. Re-fit with another model
  or re-test other windows without rebuilding anything.
* **Same names everywhere.** `window`, `estimation_window`, `event_window`,
  `model`, `test`, `measure`; tidy tibbles out.
* **Documented, cited defaults.** Every default in `?es_data`, `?es_models`
  and `?es_tests` says where it comes from.
* **Errors that say what to fix.** Every error has class
  `eventstudyfin_error_<type>` and ends with an `i Fix:` line.
* **Validated.** Statistics are checked against hand computations, against
  the archived `estudy2` and the `erer` packages (exact agreement except
  documented convention differences), and by Brown-Warner size/power
  simulations. See
  `vignette("complete-guide")`, Appendix B.

## Building on eventstudyfin

Data access is separate from estimation. A documented, versioned input
contract (`es_contract()`, `es_validate()`) and a small adapter interface
(`es_source()`, `es_data(source = )`), with a conformance kit
(`es_check_source()`) for adapter tests, let data providers and downstream
packages plug in their own data without forking; result objects are
documented, extensible S3 classes (`?es_classes`). Core `Imports` are kept
minimal; connection code belongs in adapters. See
`vignette("complete-guide")`, Appendix C.

## For AI assistants

`es_mcp_server()` serves the package to Claude, ChatGPT, Copilot, Cursor
and any other client of the Model Context Protocol (MCP), so an assistant
can run event studies, read exchange profiles and pull SEC EDGAR filings
for you. With Claude Code:

```
claude mcp add eventstudyfin -- Rscript -e "eventstudyfin::es_mcp_server()"
```

A compact, machine-readable API summary ships with the package:
`system.file("llms.txt", package = "eventstudyfin")`, and
[on the website](https://mikenguyen13.github.io/eventstudyfin/llms.txt).

## Contributing

Contributions are welcome, from typo fixes to new test statistics. The
[contributing guide](https://mikenguyen13.github.io/eventstudyfin/CONTRIBUTING.html)
explains the workflow, the code style and where each part of the package
lives; issues labelled
[good first issue](https://github.com/mikenguyen13/eventstudyfin/labels/good%20first%20issue)
are a place to start. Please note that this project is released with a
[Contributor Code of Conduct](https://mikenguyen13.github.io/eventstudyfin/CODE_OF_CONDUCT.html).
By contributing, you agree to abide by its terms.

## Citation

```r
citation("eventstudyfin")
```

## License

MIT (c) eventstudyfin authors
