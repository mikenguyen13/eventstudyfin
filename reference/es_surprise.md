# Earnings and news surprises

Computes the surprise of an announcement, the actual value minus its
expectation (an analyst consensus, a seasonal random-walk forecast, a
survey median), optionally scaled, and bins it into groups such as
surprise deciles or good, neutral and bad news. The result is a grouping
variable for the events, e.g. for
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md).

## Usage

``` r
es_surprise(
  actual,
  expected,
  scale = NULL,
  method = c("raw", "scaled", "standardized"),
  groups = NULL,
  band = 0,
  by = NULL
)
```

## Arguments

- actual, expected:

  Numeric vectors of actual and expected values.

- scale:

  Optional positive deflator, one value or one per surprise.

- method:

  `"raw"`, `"scaled"` or `"standardized"`; see Details.

- groups:

  `NULL` (no binning), a number of quantile groups, or `"sign"`.

- band:

  Half-width of the neutral band for `groups = "sign"`, on the scale of
  the surprise.

- by:

  Optional vector (e.g. year-quarter) within whose levels quantile
  breakpoints and the standard deviation of `"standardized"` are
  computed.

## Value

A tibble with one row per input: `surprise` and, with `groups`, `group`
(factor).

## Details

With \\A\\ the actual and \\F\\ the expected value:

- `"raw"`: \\A - F\\.

- `"scaled"`: \\(A - F) / s\\, with `scale` \\s\\ the share price
  (Livnat and Mendenhall 2006), \\\|F\|\\, or analyst dispersion.

- `"standardized"`: \\(A - F) / \sigma\\. With `scale`, \\\sigma\\ is a
  standard deviation you supply, e.g. of the firm's past forecast
  errors, the standardized unexpected earnings (SUE) of Foster, Olsen
  and Shevlin (1984) and Bernard and Thomas (1989). Without, \\\sigma\\
  is the sample standard deviation of \\A - F\\ (within `by`), as for
  macroeconomic news (Balduzzi, Elton and Green 2001), so 1 is a
  one-standard-deviation surprise.

A zero or missing `scale` gives a missing surprise, with a warning.

`groups` bins the surprise:

- a whole number \\k \ge 2\\: quantile groups `Q1` (most negative) to
  `Qk`, with breakpoints computed within each level of `by`, e.g. the
  calendar quarter, as in the post-earnings-announcement drift
  literature. Ties at a breakpoint go to the lower group.

- `"sign"`: `negative`, `neutral` or `positive`, where surprises within
  `band` of zero are `neutral`.

## References

Balduzzi, P., Elton, E. J., & Green, T. C. (2001). Economic news and
bond prices: Evidence from the U.S. Treasury market. *Journal of
Financial and Quantitative Analysis*, 36(4), 523-543.

Bernard, V. L., & Thomas, J. K. (1989). Post-earnings-announcement
drift: Delayed price response or risk premium? *Journal of Accounting
Research*, 27(Supplement), 1-36.

Foster, G., Olsen, C., & Shevlin, T. (1984). Earnings releases,
anomalies, and the behavior of security returns. *The Accounting
Review*, 59(4), 574-603.

Livnat, J., & Mendenhall, R. R. (2006). Comparing the post-earnings
announcement drift for surprises calculated from analyst and time series
forecasts. *Journal of Accounting Research*, 44(1), 177-205.

## See also

[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md),
[`es_content_analysis()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_content_analysis.md).

Other text:
[`es_content_analysis()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_content_analysis.md),
[`es_find_dates()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_find_dates.md)

## Examples

``` r
eps <- c(1.10, 0.95, 2.00, 0.50, 1.20, 0.80)
consensus <- c(1.00, 1.00, 1.90, 0.55, 1.20, 0.70)
price <- c(40, 25, 80, 12, 30, 20)
es_surprise(eps, consensus, scale = price, method = "scaled", groups = 3)
#> # A tibble: 6 × 2
#>   surprise group
#>      <dbl> <fct>
#> 1  0.00250 Q3   
#> 2 -0.00200 Q1   
#> 3  0.00125 Q2   
#> 4 -0.00417 Q1   
#> 5  0       Q2   
#> 6  0.00500 Q3   
es_surprise(eps, consensus, groups = "sign", band = 0.02)
#> # A tibble: 6 × 2
#>   surprise group   
#>      <dbl> <fct>   
#> 1   0.100  positive
#> 2  -0.0500 negative
#> 3   0.100  positive
#> 4  -0.0500 negative
#> 5   0      neutral 
#> 6   0.100  positive

# Halves formed within each quarter
quarter <- rep(c("2021Q1", "2021Q2"), each = 3)
es_surprise(eps, consensus, scale = price, method = "scaled", groups = 2, by = quarter)
#> # A tibble: 6 × 2
#>   surprise group
#>      <dbl> <fct>
#> 1  0.00250 Q2   
#> 2 -0.00200 Q1   
#> 3  0.00125 Q1   
#> 4 -0.00417 Q1   
#> 5  0       Q1   
#> 6  0.00500 Q2   
```
