# Changelog

## eventstudyfin (development version)

### New

- [`es_adjustment()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_adjustment.md):
  how fast prices absorb an event and how long the effect lasts. Reports
  the partial-adjustment half-life (Amihud and Mendelson 1987), the
  delayed response ratio (DellaVigna and Pollet 2009), times to 50% and
  90% of the response, a sup-t lower bound on the duration, the weighted
  price contribution (Barclay and Warner 1993) and unbiasedness slopes
  (Biais, Hillion and Spatt 1999), with bootstrap intervals. It picks
  the most powerful event window on half the events and tests it on the
  other half. With `surprise`, the response is the slope on each event’s
  news, so good and bad news do not cancel.
- Trading calendars in any country:
  [`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
  flags calendars that trade on all seven days of the week, hold
  holidays filled with zero market returns, or skip more than 20 days,
  without assuming which days are the weekend.
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
  runs it on each calendar it infers, and warns when a firm return falls
  on a date missing from its calendar, so a day missing from the market
  data cannot shift event time unnoticed.
- `es_data(exchange = )` reads announcement date-times in the exchange’s
  time zone and takes its closing time as the default `after_close`,
  with one exchange per event if needed. News after the close goes to
  the next session whatever `nontrading_event` says. `after_close` may
  name a column of `events` for half-day sessions, Ramadan hours or a
  changed close, and `zero_volume = "missing"` treats days without
  volume as days without a trade. Overlap rules compare calendar dates,
  so they hold when a firm’s events use different calendars
  (`market_by`).
- [`es_aqr_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aqr_factors.md)
  downloads AQR’s betting against beta, quality minus junk and HML Devil
  factors, with market, size, value and momentum, for 24 countries and
  five aggregates.
- [`es_jkp_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_jkp_factors.md)
  takes several locations at once, naming columns by location
  (`jpn_mktrf`) for `market_by`, and accepts `"mkt"` in `factors`.
- [`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)
  skips the empty rows Yahoo inserts on some holidays, so the next
  return spans the gap.
- New case study “Global: automakers and the 2025 US auto tariff”, with
  prices, tickers and exchange rates from quantmod, tidyfinance and FRED
  and benchmarks from the French, Jensen-Kelly-Pedersen and AQR
  libraries.
- KOSDAQ exchange profile (`es_exchange("XKOS")` or `"KOSDAQ"`), with
  the KOSDAQ Composite index, the Yahoo suffix `.KQ` and the daily price
  limit history (15% from 28 March 2005, 30% from 15 June 2015). KOSDAQ
  stocks no longer need a hand-built profile in
  `es_source_yahoo(exchange = "XKOS")` or
  [`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md).
- Market data from anywhere.
  [`es_source_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_prices.md)
  builds a data source from any function that downloads one symbol’s
  daily prices, such as a wrapper around eodhdR2, riingo, rb3 or a web
  API, and takes the market index from a different place than the
  stocks: a ticker, a data frame of index levels, or a function that
  downloads them.
  [`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)
  accepts the same `market`, so the exchanges for which Yahoo has no
  index, such as Warsaw, Santiago and Ho Chi Minh City, work with the
  index from the exchange or its index provider.
- [`es_edgar_filings()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_edgar_filings.md):
  Form 8-K and other filings of U.S. firms from the SEC’s free EDGAR
  API, one row per item (2.02 earnings releases, 5.02 officer changes
  and so on), with `event_date` set to the first trading day after
  acceptance, so after-close releases fall on the next day.
- [`es_tools()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tools.md)
  and
  [`es_mcp_server()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tools.md):
  the event-study steps as tools for AI assistants. Claude, ChatGPT,
  Copilot, Cursor and other MCP clients can run an event study from
  tickers and dates, or on prices fetched by another MCP server, read
  exchange profiles and pull EDGAR filings. The tools also work in an
  ellmer chat in R.
- New article on the website, “Free stock market data for event studies,
  country by country”: which free source covers each market, CRAN
  packages and APIs, MCP servers, and two worked examples (Poland’s 2023
  election against WIG20 levels from the exchange, and U.S. earnings
  releases dated from EDGAR).

### Fixed

- [`es_ar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
  keeps the other columns of the event table, such as a group or
  surprise column, matched on `event_id`, as
  [`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
  and
  [`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
  already did. They come after the existing columns, which keep their
  names and order, and an event column named like one of them is left
  out.
- `es_source_yahoo(exchange = )` no longer adds the exchange’s suffix to
  a ticker that already carries a Yahoo market suffix, so a KOSDAQ stock
  (`247540.KQ`) in a Korea Exchange sample is not asked for as
  `247540.KQ.KS`.
- Nine exchange profiles no longer name a Yahoo index, because Yahoo
  returns no price history for it: Thailand (`^SET.BK`), the Philippines
  (`PSEI.PS`), Ho Chi Minh City (`^VNINDEX.VN`), Saudi Arabia
  (`^TASI.SR`), Dubai (`DFMGI.AE`), Argentina (`^MERV`), Chile
  (`MXIPSAPC.SN`), Egypt (`^CASE30`) and Poland (`WIG20.WA`).
  `es_source_yahoo(exchange = )` now asks for `market` there instead of
  failing to download it.
- [`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md)
  stops when two regression models share a name, instead of printing one
  column for both.
- `es_source_yahoo(exchange = )` writes share classes the way Yahoo does
  (`BT.A` is asked for as `BT-A.L`) and drops the trailing dot of
  two-letter London codes (`BP.` as `BP.L`).
- [`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)
  drops the holidays Yahoo pads with a stale close and no volume (seen
  on the JSE and HOSE), so they no longer enter the trading calendar and
  shift event time. A day counts as padded when the index, or every
  stock in a sample of two or more, shows no volume and no price change.
- The sample-quantile test (`"sq"`) maps a CAR below the median window
  from the lower tail, so a CAR below every window gets the documented
  smallest p-value of 2/(S+1) instead of a statistic of `-Inf`.

## eventstudyfin 1.0.0

First stable release. The API is frozen: exported functions and
arguments change only through the deprecation steps in
`CONTRIBUTING.md`.

### New

- Factor models beyond Fama-French: `"ff6"` (Fama and French 2018), the
  q-factor `"q4"` (Hou, Xue and Zhang 2015) and `"q5"` (Hou, Mo, Xue and
  Zhang 2021), the mispricing `"sy4"` (Stambaugh and Yuan 2017), the
  behavioural `"dhs3"` (Daniel, Hirshleifer and Sun 2020) and `"bs6"`
  (Barillas and Shanken 2018).
  [`es_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factors.md)
  downloads the factors of any of them from their authors’ libraries in
  the package’s role names, and
  [`es_factor_roles()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factor_roles.md)
  lists the roles a model needs.
- The factor zoo:
  [`es_jkp_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_jkp_factors.md)
  downloads the 153 factors of Jensen, Kelly and Pedersen (2023) for any
  country or region, daily or monthly,
  [`es_cz_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cz_factors.md)
  the monthly predictors of Chen and Zimmermann (2022), and
  [`es_model_zoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_zoo.md)
  fits the market and the first principal components of any set of
  factors in each estimation window, with the exact prediction-error
  variance.
- `es_french_factors(region = )` reads the regional factors of the
  French library (developed, Europe, Japan, Asia Pacific, North America,
  emerging) and sets the library’s -99.99 missing values to `NA`.
- [`es_conformal()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md):
  exact conformal tests and confidence intervals for a single treated
  firm or event date (Chernozhukov, Wuthrich and Zhu 2021), with the new
  constrained-lasso control model `"classo"`.
- [`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md):
  cross-sectional regressions for one event date tested against placebo
  days (Cohn, Johnson, Liu and Wardlaw 2026).
- [`es_market_response()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_response.md):
  the response of market prices to announcement news by
  heteroskedasticity identification (Rigobon and Sack 2004) or the
  unobserved-news factor model of Gurkaynak, Kisacikoglu and Wright
  (2020).
- [`es_char_benchmark()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_char_benchmark.md)
  and the model
  [`es_model_char()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_char_benchmark.md):
  the characteristic-based expected returns of Bessembinder, Cooper and
  Zhang (2019), with their pooled and Fama-MacBeth tests (`"pooled"`,
  `"fama_macbeth"`).
- `es_panel(method = "stacked")`: stacked difference in differences
  (Cengiz, Dube, Lindner and Zipperer 2019) with the corrective weights
  of Wing, Freedman and Hollingsworth (2024).
- [`es_honest()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_honest.md):
  Rambachan and Roth (2023) confidence sets and breakdown values when
  parallel trends may fail, for
  [`es_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_panel.md)
  event studies and
  [`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md)
  paths (needs HonestDiD).
- Tests `"crs"` (Canay, Romano and Shaikh 2017 randomization test over
  event dates), `"egls"` and `"egls_z"` (Sanders and Robins 1991), and
  `"lamb"` (Lamb 1995, matching estudy2).
- Every test constructor has its own help page
  ([`?es_test_bmp`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_bmp.md)),
  with the statistic, assumptions, references, and the test’s size and
  power in `bw_results`.
  [`?es_tests`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md)
  groups the tests by the problem they address.
  [`es_test_date_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_date_portfolio.md)
  is now exported like the other constructors.
- `es_data(overlap = "mask")`, now the default: estimation-window days
  that fall in another event window of the same firm are set to missing
  (the same fit as one dummy per contaminated day, Karafiath 1988) and
  every event is kept. `"flag"`, `"drop"` and `"error"` remain.
- [`es_exclusion_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exclusion_sim.md)
  simulates what masking, dropping or keeping a firm’s repeated events,
  and excluding events with confounding news, does to bias, RMSE, size
  and power.
- Form 8-K event coding (Bochkay, Chychyla, Joffre and Krupa 2026): the
  dataset `es_8k_items` classifies the 33 items as event-driven,
  disclosure-driven or exhibits and codes who usually sets off each
  event.
  [`es_event_count()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_count.md)
  turns a filing index into their trailing four-quarter counts of
  event-driven (Event8K) and disclosure-driven items, and
  [`es_confound_screen()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_confound_screen.md)
  counts the other event-driven items of the same firm around each
  event, dated by the event on the cover page or by the filing.
- The complete guide has a section 3.5 on who set off an event and who
  disclosed it: coding 8-K items, screening confounds, and a simulation
  in which the events that firms disclose understate the cost of all
  events (Amir, Levi and Livne 2018) and weighting by the inverse
  probability of disclosure recovers it under stated assumptions.
- Exchange profiles keyed by ISO 10383 MIC:
  [`es_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md),
  [`es_exchanges()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md),
  [`es_exchange_profile()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md),
  [`es_register_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md)
  and the conformance kit
  [`es_check_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md).
  The 47 built-in exchanges carry country, currency, time zone, trading
  hours, dated settlement cycles and daily price limits, the main index
  and its vendor symbols, and Yahoo tickers. Each value cites a source,
  and values that could not be verified are `NA`.
- Price and event tables from any vendor:
  `es_source_tables(read, exchange = )` with
  [`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
  [`es_source_s3()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md)
  and
  [`es_source_datacore()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
  plus
  [`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md),
  [`es_read()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md),
  [`es_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md),
  [`es_event_types()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_types.md)
  and
  [`es_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_example_files.md).
- [`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
  flags limit-up and limit-down days with the limit each exchange had in
  force on each date.
- `es_source_yahoo(exchange = )` covers markets worldwide with the
  exchange’s Yahoo index and ticker suffix.
- The test suite reproduces the QE1 Treasury yield responses of
  Krishnamurthy and Vissing-Jorgensen (2011, Table 1) from public FRED
  data.
- `es_simulate(delay = , beta_shift = )` simulates discretionary
  announcement timing (Back, Carlin, Kazempour and Xie 2026): late firms
  stay silent for `delay` trading days while their price drifts by the
  mean news of late firms and their beta rises by `beta_shift`, then
  announce the rest. `events` gains `expected_date` and `delay`. Output
  with the default `delay = 0` is unchanged.
- The complete guide covers events that firms choose (sections 11.6 and
  11.7): selection models for CAR regressions when firms choose whether
  to announce, estimated with sampleSelection on
  [`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
  output, and checks for discretionary announcement timing (Back,
  Carlin, Kazempour and Xie 2026), including a beta-shift regression in
  fixest.
- `es_test(weights = )` tests a CAAR weighted by any event column
  (market value, deal value) or with `"per_firm"`, which counts each
  firm once. The `"t"`, `"crude"` and `"cluster"` tests accept weights,
  other tests refuse them, and `es_test_method(weighted = )` flags
  custom tests that do. `es_cross_section(weights = )` takes the same
  column names and `"per_firm"` for weighted least squares.
- `es_portfolio(rebalance = "buy_hold")` and
  `es_calendar_time(rebalance = "buy_hold")`: buy-and-hold weights that
  drift with each member’s return, free of the rebalancing bias of Blume
  and Stambaugh (1983) and Roll (1983). `es_calendar_time(weights = )`
  also takes a firm-date table of market values, used lagged, for value
  weights updated every period.
- `es_market_return(weights = "capped", cap = )` caps every firm’s index
  weight and spreads the excess pro rata, and `float =` weights by
  free-float market value.
- [`es_model_control()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md)
  and
  [`es_model_did()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md)
  weight control firms by an Epanechnikov kernel in the match distance
  (`weights = "kernel"`, Heckman, Ichimura and Todd 1997, 1998) or by
  entropy balancing on each event firm’s estimation-window mean return
  and market beta (`weights = "ebal"`, Hainmueller 2012).
  `tidy(fit, "weights")` returns the weights.
- `es_panel(weights = , covariates = , est_method = )`: sampling weights
  in every method, and covariates in every method but `"dcdh"`. With
  covariates, `"callaway_santanna"` uses the outcome-regression, inverse
  probability weighted or doubly robust (default) estimators of
  Sant’Anna and Zhao (2020), with influence functions that carry the
  estimation of both models. Estimates match
  [`did::att_gt()`](https://bcallaway11.github.io/did/reference/att_gt.html)
  and `fixest`.

### Renamed functions and arguments

The old names keep working with a deprecation warning.

- [`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md):
  the aggregation is now `by` (`"cohort"` or `"event"`) and the
  confidence level is `level`, as everywhere else (was `level` and
  `conf`).
- [`es_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_panel.md):
  `conf` is now `level`.
- [`es_test_permutation()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_permutation.md):
  `B` is now `n_perm`.
- [`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md):
  `level` is now `cols`.
- The Vietnam-only data functions became country-neutral:
  [`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_deprecated.md)
  is now
  [`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md),
  [`vn_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_deprecated.md),
  [`vn_s3()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_deprecated.md)
  and
  [`vn_datacore()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_deprecated.md)
  are
  [`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
  [`es_source_s3()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md)
  and
  [`es_source_datacore()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
  [`vn_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_deprecated.md)
  is
  [`es_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md),
  [`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_deprecated.md)
  is
  [`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md),
  [`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_deprecated.md)
  is `es_exchange("HOSE")$index_symbols`,
  [`vn_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_deprecated.md)
  is `es_example_files("VN")` and
  [`vn_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_deprecated.md)
  is
  [`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md).
