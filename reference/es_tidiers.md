# Tidy and glance methods

[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns the
main table of an object as a tibble;
[`glance()`](https://generics.r-lib.org/reference/glance.html) returns a
one-row summary. Both follow the broom conventions, so
[`modelsummary::modelsummary()`](https://modelsummary.com/man/modelsummary.html),
`texreg` and `gtsummary` read them directly, and
`causalverse::journal_table()` sets them in a journal's style. texreg
skips the text columns of
[`glance()`](https://generics.r-lib.org/reference/glance.html) (such as
`model`) and warns that it did.

## Usage

``` r
# S3 method for class 'es_adjustment'
tidy(x, what = c("summary", "path"), ...)

# S3 method for class 'es_adjustment'
glance(x, ...)

# S3 method for class 'es_att'
tidy(x, what = c("estimate", "path"), ...)

# S3 method for class 'es_att'
glance(x, ...)

# S3 method for class 'es_robustness'
tidy(x, ...)

# S3 method for class 'es_data'
tidy(x, ...)

# S3 method for class 'es_data'
glance(x, ...)

# S3 method for class 'es_calendar_time'
tidy(x, conf.int = FALSE, conf.level = 0.95, ...)

# S3 method for class 'es_calendar_time'
glance(x, ...)

# S3 method for class 'es_causal_sim'
tidy(x, ...)

# S3 method for class 'es_char_benchmark'
tidy(x, conf.int = FALSE, conf.level = 0.95, ...)

# S3 method for class 'es_compare'
tidy(x, conf.int = FALSE, conf.level = 0.95, ...)

# S3 method for class 'es_cross_section'
tidy(x, conf.int = FALSE, conf.level = 0.95, ...)

# S3 method for class 'es_cross_section'
glance(x, ...)

# S3 method for class 'es_cross_section_days'
tidy(x, ...)

# S3 method for class 'es_cross_section_days'
glance(x, ...)

# S3 method for class 'es_diagnose'
tidy(x, ...)

# S3 method for class 'es_exclusion_sim'
tidy(x, ...)

# S3 method for class 'es_honest'
tidy(x, ...)

# S3 method for class 'es_honest'
glance(x, ...)

# S3 method for class 'es_intraday_test'
tidy(x, ...)

# S3 method for class 'es_intraday_test'
glance(x, ...)

# S3 method for class 'es_market_response'
tidy(x, ...)

# S3 method for class 'es_market_response'
glance(x, ...)

# S3 method for class 'es_pseudo'
tidy(x, ...)

# S3 method for class 'es_pseudo'
glance(x, ...)

# S3 method for class 'es_fit'
tidy(
  x,
  what = c("aar", "car", "ar", "params", "events", "weights"),
  window = c(-1L, 1L),
  conf.int = FALSE,
  conf.level = 0.95,
  ...
)

# S3 method for class 'es_fit'
glance(x, ...)

# S3 method for class 'event_study'
tidy(x, conf.int = FALSE, conf.level = 0.95, ...)

# S3 method for class 'event_study'
glance(x, ...)

# S3 method for class 'es_operating'
tidy(x, ...)

# S3 method for class 'es_panel'
tidy(x, conf.int = TRUE, conf.level = x$settings$level, ...)

# S3 method for class 'es_panel'
glance(x, ...)

# S3 method for class 'es_bootstrap'
tidy(x, ...)

# S3 method for class 'es_power'
tidy(x, ...)

# S3 method for class 'es_brown_warner'
tidy(x, ...)

# S3 method for class 'es_market_event'
tidy(x, ...)

# S3 method for class 'es_split'
tidy(x, conf.int = FALSE, conf.level = 0.95, ...)

# S3 method for class 'es_value'
tidy(x, ...)

# S3 method for class 'es_value'
glance(x, ...)

# S3 method for class 'es_volatility'
tidy(x, ...)
```

## Arguments

- x:

  An eventstudyfin result object.

- what:

  Which table (for `es_fit`, `es_att`).

- ...:

  Unused.

- conf.int:

  Add `conf.low`/`conf.high` where the table has none.

- conf.level:

  Confidence level for `conf.int`.

- window:

  Window for `what = "car"`.

## Value

A tibble.

## Details

Coefficient-like tables use broom's column names (`term`, `estimate`,
`std.error`, `statistic`, `p.value`, and `conf.low`/`conf.high` with
`conf.int = TRUE`); the underlying `es_*()` tables keep snake_case
(`p_value`). Intervals a method computes itself (bootstrap percentiles,
cluster-t) are kept; otherwise `conf.int = TRUE` adds Wald intervals
from `estimate`, `std.error` and `df`. For test tables `term` is
`"<test> <window>"` and `std.error` is the standard error implied by the
statistic, `|estimate / statistic|` (for rank and sign tests only a
scale).

- `tidy(<es_fit>, what = "aar")` (default) AAR by relative day as terms
  `AAR[k]`, with the CAAR alongside; `what = "car"` per-event CARs over
  `window`; `"ar"` abnormal returns; `"params"` per-event model
  parameters; `"events"` the event table with status and drop reasons.
  `"weights"` gives the control-firm weights of
  [`es_model_control()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md)
  and
  [`es_model_did()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md)
  fitted with `weights = "kernel"` or `"ebal"`.

- `tidy(<event_study>)` the test results.

- `tidy(<es_data>)` the event table with status and drop reasons.

- [`glance()`](https://generics.r-lib.org/reference/glance.html) one row
  with `nobs` and, for regressions, `r.squared`, `adj.r.squared`,
  `sigma` and `df.residual`.

## Examples

``` r
es <- event_study(sim_returns, sim_events, market = "mkt")
tidy(es)
#> # A tibble: 7 × 17
#>   term     estimate std.error statistic p.value test  window     n label measure
#>   <chr>       <dbl>     <dbl>     <dbl>   <dbl> <chr> <chr>  <int> <chr> <chr>  
#> 1 t (-1,1)   0.0186   0.00591      3.14 3.22e-3 t     (-1,1)    40 Cros… car    
#> 2 patell …   0.0186   0.00497      3.73 1.90e-4 pate… (-1,1)    40 Pate… car    
#> 3 bmp (-1…   0.0186   0.00536      3.46 1.33e-3 bmp   (-1,1)    40 Boeh… car    
#> 4 kp (-1,…   0.0186   0.00538      3.45 1.37e-3 kp    (-1,1)    40 Kola… car    
#> 5 corrado…   0.0186   0.00566      3.28 1.05e-3 corr… (-1,1)    40 Corr… car    
#> 6 gen_sig…   0.0186   0.00658      2.82 4.83e-3 gen_… (-1,1)    40 Gene… car    
#> 7 grank (…   0.0186   0.00595      3.12 2.04e-3 grank (-1,1)    40 Kola… car    
#> # ℹ 7 more variables: window_start <int>, window_end <int>, df <dbl>,
#> #   distribution <chr>, alternative <chr>, median <dbl>, pct_positive <dbl>
glance(es)
#> # A tibble: 1 × 12
#>    nobs model  n_events n_dropped n_firms estimation_window event_window
#>   <int> <chr>     <int>     <int>   <int> <chr>             <chr>       
#> 1    40 market       40         0      40 (-250,-11)        (-10,10)    
#> # ℹ 5 more variables: median_n_estimation <dbl>, median_sigma <dbl>,
#> #   window <chr>, measure <chr>, caar_window <dbl>
tidy(es$fit, what = "car", window = c(0, 1))
#> # A tibble: 40 × 14
#>    event_id  firm  window_start window_end n_days      car var_car sd_car   scar
#>    <chr>     <chr>        <int>      <int>  <int>    <dbl>   <dbl>  <dbl>  <dbl>
#>  1 F001_201… F001             0          1      2  0.0423  5.06e-4 0.0225  1.88 
#>  2 F002_201… F002             0          1      2 -0.0134  1.53e-3 0.0392 -0.342
#>  3 F003_201… F003             0          1      2  0.00905 3.96e-4 0.0199  0.455
#>  4 F004_201… F004             0          1      2 -0.0149  1.26e-3 0.0356 -0.419
#>  5 F005_201… F005             0          1      2  0.00396 2.14e-4 0.0146  0.271
#>  6 F006_201… F006             0          1      2  0.0141  1.02e-3 0.0320  0.440
#>  7 F007_201… F007             0          1      2  0.0143  1.56e-3 0.0394  0.362
#>  8 F008_201… F008             0          1      2  0.0186  1.60e-3 0.0400  0.466
#>  9 F009_201… F009             0          1      2  0.0174  9.28e-4 0.0305  0.570
#> 10 F010_201… F010             0          1      2  0.00817 6.94e-4 0.0263  0.310
#> # ℹ 30 more rows
#> # ℹ 5 more variables: df <int>, n_estimation <int>, size <dbl>,
#> #   true_beta <dbl>, p_value <dbl>
```
