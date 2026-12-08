# eventstudyfin 1.0.0

First stable release. The API is frozen: exported functions and arguments
change only through the deprecation steps in `CONTRIBUTING.md`.

## New

* Factor models beyond Fama-French: `"ff6"` (Fama and French 2018), the
  q-factor `"q4"` (Hou, Xue and Zhang 2015) and `"q5"` (Hou, Mo, Xue and
  Zhang 2021), the mispricing `"sy4"` (Stambaugh and Yuan 2017), the
  behavioural `"dhs3"` (Daniel, Hirshleifer and Sun 2020) and `"bs6"`
  (Barillas and Shanken 2018). `es_factors()` downloads the factors of
  any of them from their authors' libraries in the package's role names,
  and `es_factor_roles()` lists the roles a model needs.
* The factor zoo: `es_jkp_factors()` downloads the 153 factors of Jensen,
  Kelly and Pedersen (2023) for any country or region, daily or monthly,
  `es_cz_factors()` the monthly predictors of Chen and Zimmermann (2022),
  and `es_model_zoo()` fits the market and the first principal components
  of any set of factors in each estimation window, with the exact
  prediction-error variance.
* `es_french_factors(region = )` reads the regional factors of the French
  library (developed, Europe, Japan, Asia Pacific, North America,
  emerging) and sets the library's -99.99 missing values to `NA`.
* `es_conformal()`: exact conformal tests and confidence intervals for a
  single treated firm or event date (Chernozhukov, Wuthrich and Zhu 2021),
  with the new constrained-lasso control model `"classo"`.
* `es_cross_section_days()`: cross-sectional regressions for one event date
  tested against placebo days (Cohn, Johnson, Liu and Wardlaw 2026).
* `es_market_response()`: the response of market prices to announcement
  news by heteroskedasticity identification (Rigobon and Sack 2004) or the
  unobserved-news factor model of Gurkaynak, Kisacikoglu and Wright (2020).
* `es_char_benchmark()` and the model `es_model_char()`: the
  characteristic-based expected returns of Bessembinder, Cooper and Zhang
  (2019), with their pooled and Fama-MacBeth tests (`"pooled"`,
  `"fama_macbeth"`).
* `es_panel(method = "stacked")`: stacked difference in differences
  (Cengiz, Dube, Lindner and Zipperer 2019) with the corrective weights of
  Wing, Freedman and Hollingsworth (2024).
* `es_honest()`: Rambachan and Roth (2023) confidence sets and breakdown
  values when parallel trends may fail, for `es_panel()` event studies and
  `es_att()` paths (needs HonestDiD).
* Tests `"crs"` (Canay, Romano and Shaikh 2017 randomization test over
  event dates), `"egls"` and `"egls_z"` (Sanders and Robins 1991), and
  `"lamb"` (Lamb 1995, matching estudy2).
* Every test constructor has its own help page (`?es_test_bmp`), with the
  statistic, assumptions, references, and the test's size and power in
  `bw_results`. `?es_tests` groups the tests by the problem they address.
  `es_test_date_portfolio()` is now exported like the other constructors.
* `es_data(overlap = "mask")`, now the default: estimation-window days that
  fall in another event window of the same firm are set to missing (the
  same fit as one dummy per contaminated day, Karafiath 1988) and every
  event is kept. `"flag"`, `"drop"` and `"error"` remain.
* `es_exclusion_sim()` simulates what masking, dropping or keeping a
  firm's repeated events, and excluding events with confounding news, does
  to bias, RMSE, size and power.
* Exchange profiles keyed by ISO 10383 MIC: `es_exchange()`,
  `es_exchanges()`, `es_exchange_profile()`, `es_register_exchange()` and
  the conformance kit `es_check_exchange()`. The 47 built-in exchanges
  carry country, currency, time zone, trading hours, dated settlement
  cycles and daily price limits, the main index and its vendor symbols, and
  Yahoo tickers. Each value cites a source, and values that could not be
  verified are `NA`.
* Price and event tables from any vendor: `es_source_tables(read,
  exchange = )` with `es_source_files()`, `es_source_s3()` and
  `es_source_datacore()`, plus `es_columns()`, `es_read()`, `es_prices()`,
  `es_event_types()` and `es_example_files()`.
* `es_limit_hits()` flags limit-up and limit-down days with the limit each
  exchange had in force on each date.
* `es_source_yahoo(exchange = )` covers markets worldwide with the
  exchange's Yahoo index and ticker suffix.
* The test suite reproduces the QE1 Treasury yield responses of
  Krishnamurthy and Vissing-Jorgensen (2011, Table 1) from public FRED data.
* `es_test(weights = )` tests a CAAR weighted by any event column (market
  value, deal value) or with `"per_firm"`, which counts each firm once. The
  `"t"`, `"crude"` and `"cluster"` tests accept weights, other tests refuse
  them, and `es_test_method(weighted = )` flags custom tests that do.
  `es_cross_section(weights = )` takes the same column names and
  `"per_firm"` for weighted least squares.
* `es_portfolio(rebalance = "buy_hold")` and `es_calendar_time(rebalance =
  "buy_hold")`: buy-and-hold weights that drift with each member's return,
  free of the rebalancing bias of Blume and Stambaugh (1983) and Roll
  (1983). `es_calendar_time(weights = )` also takes a firm-date table of
  market values, used lagged, for value weights updated every period.
* `es_market_return(weights = "capped", cap = )` caps every firm's index
  weight and spreads the excess pro rata, and `float = ` weights by
  free-float market value.
* `es_model_control()` and `es_model_did()` weight control firms by an
  Epanechnikov kernel in the match distance (`weights = "kernel"`, Heckman,
  Ichimura and Todd 1997, 1998) or by entropy balancing on each event
  firm's estimation-window mean return and market beta (`weights =
  "ebal"`, Hainmueller 2012). `tidy(fit, "weights")` returns the weights.
* `es_panel(weights = , covariates = , est_method = )`: sampling weights
  in every method, and covariates in every method but `"dcdh"`. With
  covariates, `"callaway_santanna"` uses the outcome-regression, inverse
  probability weighted or doubly robust (default) estimators of Sant'Anna
  and Zhao (2020), with influence functions that carry the estimation of
  both models. Estimates match `did::att_gt()` and `fixest`.

## Renamed functions and arguments

The old names keep working with a deprecation warning.

* `es_att()`: the aggregation is now `by` (`"cohort"` or `"event"`) and
  the confidence level is `level`, as everywhere else (was `level` and
  `conf`).
* `es_panel()`: `conf` is now `level`.
* `es_test_permutation()`: `B` is now `n_perm`.
* `es_spread_changes()`: `level` is now `cols`.
* The Vietnam-only data functions became country-neutral:
  `es_source_vn()` is now `es_source_tables()`, `vn_files()`, `vn_s3()`
  and `vn_datacore()` are `es_source_files()`, `es_source_s3()` and
  `es_source_datacore()`, `vn_prices()` is `es_prices()`, `vn_columns()` is
  `es_columns()`, `vn_index_symbols()` is
  `es_exchange("HOSE")$index_symbols`, `vn_example_files()` is
  `es_example_files("VN")` and `vn_limit_hits()` is `es_limit_hits()`.
