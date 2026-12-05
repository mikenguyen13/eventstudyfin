# Export event-study results to CSV, Excel, LaTeX, HTML or Markdown

Writes the tables behind an event study to disk: for a co-author's
spreadsheet, a replication package or a paper's appendix.

## Usage

``` r
es_export(
  x,
  file,
  format = NULL,
  tables = c("ar", "car", "aar", "tests", "models"),
  digits = NULL
)
```

## Arguments

- x:

  An
  [`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
  result, or an
  [`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
  (which holds no test results, so `"tests"` is left out).

- file:

  Output path. For `"csv"` the extension is replaced by `_<table>.csv`.

- format:

  `"csv"`, `"xlsx"`, `"tex"`, `"html"` or `"md"`. Default: from the
  extension of `file`.

- tables:

  Tables to write, in order; see Details.

- digits:

  Significant digits for numeric columns. `NULL` (default) keeps full
  precision in `"csv"` and `"xlsx"` and uses 4 in documents.

## Value

The paths written, invisibly.

## Details

**Tables** (`tables`):

- `"ar"`: event-window abnormal returns, one row per event and relative
  day: `event_id`, `firm`, `date`, `event_time`, `ret`, `expected`,
  `ar`, `var_ar` (prediction-error variance) and `sar` (see
  [`es_ar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)).

- `"car"`: one row per event over the test window, from
  [`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md):
  `car`, `sd_car`, the standardised CAR `scar` (a t statistic with `df`
  degrees of freedom under the null) and its two-sided `p_value`, then
  the event covariates.

- `"aar"`: AAR and CAAR by relative day with standard errors and
  confidence bands
  ([`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)).

- `"tests"`: the
  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
  results stored in an
  [`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md).

- `"models"`: expected-return model fit per event: `n_estimation`, `df`,
  `sigma` (residual standard deviation), `r_squared`, the coefficients
  (`alpha`, `beta_*`) and any model-specific parameters.

`r_squared` is \\1 - \sum_t e_t^2 / \sum_t (R_t - \bar R)^2\\ over the
estimation window: the share of return variance the model removes, which
sets how noisy the abnormal returns are (MacKinlay 1997). It is the OLS
R-squared for the market model and zero for the constant-mean model; it
can be negative for the market-adjusted model, and for excess-return
models it is measured on raw returns.

**Formats** (`format`, else the extension of `file`):

- `"csv"`: one UTF-8 file per table, `<base>_<table>.csv`.

- `"xlsx"`: one workbook with a sheet per table (writexl, else
  openxlsx).

- `"tex"`, `"html"`, `"md"`: one document with a captioned table per
  table. The test table is laid out by
  [`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md),
  the others by
  [`knitr::kable()`](https://rdrr.io/pkg/knitr/man/kable.html). The
  LaTeX file is a complete document (booktabs, longtable).

## References

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

## See also

[`es_report()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_report.md)
for a rendered report,
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md)
for a single publication table.

Other reporting:
[`es_advise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_advise.md),
[`es_attrition()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_attrition.md),
[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md),
[`es_report()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_report.md),
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md),
[`es_windows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_windows.md)

## Examples

``` r
es <- event_study(sim_returns, sim_events, market = "mkt", quiet = TRUE)
out <- es_export(es, file.path(tempdir(), "announcement.csv"))
basename(out)
#> [1] "announcement_ar.csv"     "announcement_car.csv"   
#> [3] "announcement_aar.csv"    "announcement_tests.csv" 
#> [5] "announcement_models.csv"
md <- es_export(es, file.path(tempdir(), "announcement.md"), tables = c("car", "tests"))
cat(readLines(md, n = 8), sep = "\n")
#> # Event study results
#> 
#> Table: Cumulative abnormal returns over (-1,1) by event
#> 
#> |event_id        |firm | window_start| window_end| n_days|       car|   var_car|  sd_car|     scar|  p_value|  df| n_estimation|  size| true_beta|
#> |:---------------|:----|------------:|----------:|------:|---------:|---------:|-------:|--------:|--------:|---:|------------:|-----:|---------:|
#> |F001_2016-11-25 |F001 |           -1|          1|      3|  0.055560| 0.0007584| 0.02754|  2.01800| 0.044750| 238|          240|  5.81|     0.679|
#> |F002_2016-02-05 |F002 |           -1|          1|      3|  0.034130| 0.0023110| 0.04807|  0.71010| 0.478400| 238|          240|  6.02|     1.266|
```
