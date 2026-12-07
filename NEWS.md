# eventstudyfin 1.0.0

First stable release. The API is frozen: exported functions and arguments
change only through the deprecation steps in `CONTRIBUTING.md`.

## New

New functions are marked experimental: their interface may still change.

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
* The test suite reproduces the QE1 Treasury yield responses of
  Krishnamurthy and Vissing-Jorgensen (2011, Table 1) from public FRED data.

## Renamed arguments

The old names keep working with a deprecation warning.

* `es_att()`: the aggregation is now `by` (`"cohort"` or `"event"`) and
  the confidence level is `level`, as everywhere else (was `level` and
  `conf`).
* `es_panel()`: `conf` is now `level`.
* `es_test_permutation()`: `B` is now `n_perm`.
* `es_spread_changes()`: `level` is now `cols`.
