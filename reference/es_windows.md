# Standard event windows

The windows most often reported in short-horizon studies: the event day
and the day after (`(0,1)`), the three-day announcement window
(`(-1,1)`), and wider symmetric windows that pick up leakage and
post-event drift (`(-5,5)`, `(-10,10)`, `(-20,20)`), plus pre- and
post-event windows. MacKinlay (1997) reports `(-20,20)` around earnings
announcements; Brown and Warner (1985) show power falls as the window
widens, so the short windows are the primary tests and the wide ones
robustness checks.

## Usage

``` r
es_windows(
  event_window = c(-20L, 20L),
  set = c("short", "pre_post"),
  measure = c("car", "bhar")
)
```

## Arguments

- event_window:

  The event window `c(start, end)` (or an `es_data`, `es_fit` object);
  windows outside it are dropped.

- set:

  `"short"` (default): `(-1,1)`, `(0,1)`, `(0,0)`, `(-5,5)`, `(-10,10)`,
  `(-20,20)`; `"pre_post"`: adds `(-20,-2)`, `(-10,-2)`, `(2,10)`,
  `(2,20)` for leakage and drift.

- measure:

  For `"bhar"`, only windows starting at or after day 0.

## Value

A named list of integer windows.

## References

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

## See also

Other reporting:
[`es_advise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_advise.md),
[`es_attrition()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_attrition.md),
[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md),
[`es_export()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_export.md),
[`es_report()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_report.md),
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md)

## Examples

``` r
es_windows(c(-10, 10))
#> $`(-1,1)`
#> [1] -1  1
#> 
#> $`(0,1)`
#> [1] 0 1
#> 
#> $`(0,0)`
#> [1] 0 0
#> 
#> $`(-5,5)`
#> [1] -5  5
#> 
#> $`(-10,10)`
#> [1] -10  10
#> 
es_windows(c(-20, 20), set = "pre_post")
#> $`(-1,1)`
#> [1] -1  1
#> 
#> $`(0,1)`
#> [1] 0 1
#> 
#> $`(0,0)`
#> [1] 0 0
#> 
#> $`(-5,5)`
#> [1] -5  5
#> 
#> $`(-10,10)`
#> [1] -10  10
#> 
#> $`(-20,20)`
#> [1] -20  20
#> 
#> $`(-20,-2)`
#> [1] -20  -2
#> 
#> $`(-10,-2)`
#> [1] -10  -2
#> 
#> $`(2,10)`
#> [1]  2 10
#> 
#> $`(2,20)`
#> [1]  2 20
#> 
```
