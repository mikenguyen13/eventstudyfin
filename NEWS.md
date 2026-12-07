# eventstudyfin 1.0.0

First stable release. The API is frozen: exported functions and arguments
change only through the deprecation steps in `CONTRIBUTING.md`.

## New

Functions marked experimental in their help pages may still change.

* `es_conformal()`: exact conformal tests and confidence intervals for a
  single treated firm or event date (Chernozhukov, Wuthrich and Zhu 2021),
  with the new constrained-lasso control model `"classo"`.
* `es_cross_section_days()`: cross-sectional regressions for one event date
  tested against placebo days (Cohn, Johnson, Liu and Wardlaw 2026).
* `es_adjustment()`: how fast prices absorb an event and how long the
  effect lasts. Reports the partial-adjustment half-life (Amihud and
  Mendelson 1987), the delayed response ratio (DellaVigna and Pollet
  2009), times to 50% and 90% of the response, a sup-t lower bound on the
  duration, the weighted price contribution (Barclay and Warner 1993) and
  unbiasedness slopes (Biais, Hillion and Spatt 1999), with bootstrap
  intervals. It picks the most powerful event window on half the events
  and tests it on the other half. With `surprise`, the response is the
  slope on each event's news, so good and bad news do not cancel.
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
