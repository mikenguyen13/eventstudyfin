# Intraday returns from bar prices

Computes returns from intraday bar prices (for example one-minute
closing prices) per firm and trading day: \\r_t = \log(P_t / P\_{t-1})\\
(`type = "log"`, the default, so returns add up over bars) or \\P_t /
P\_{t-1} - 1\\ (`"simple"`), where \\t-1\\ is the firm's previous bar.

## Usage

``` r
es_intraday_returns(
  prices,
  firm = "firm",
  time = "time",
  price = "price",
  type = c("log", "simple"),
  overnight = FALSE
)
```

## Arguments

- prices:

  Data frame with one row per firm and bar.

- firm, time, price:

  Column names of the firm id, the bar time stamp (POSIXct) and the
  bar's (closing) price.

- type:

  `"log"` (default) or `"simple"`.

- overnight:

  Keep the close-to-open return on the first bar of each day? Default
  `FALSE`.

## Value

`prices` as a tibble sorted by firm and time, with a numeric column
`ret` added. The first bar of each firm, and with `overnight = FALSE`
the first bar of each day, has `ret = NA`.

## Details

**Overnight returns.** With `overnight = FALSE` (default) the first bar
of each trading day gets `NA` instead of the return from the previous
day's last price. That close-to-open return carries everything released
while the market was closed (earnings after the close, news from other
markets), so keeping it would load overnight news onto the opening bar
and make it look like an intraday event. Use `overnight = TRUE` when the
opening return belongs to the reaction you study, for example news
released before the open.

A trading day is the calendar date of `time` in its own time zone, so
give `time` the exchange's time zone. A missing price makes its own and
the next return `NA`. Bars absent from the data are not filled: the next
return runs from the last bar present.

## References

Barclay, M. J., & Litzenberger, R. H. (1988). Announcement effects of
new equity issues and the use of intraday price data. *Journal of
Financial Economics*, 21(1), 71-99.

Campbell, J. Y., Lo, A. W., & MacKinlay, A. C. (1997). *The Econometrics
of Financial Markets*, chapter 1. Princeton University Press.

## See also

Other analyses:
[`es_adjustment()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_adjustment.md),
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md),
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md),
[`es_intraday_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_test.md),
[`es_market_event()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_event.md),
[`es_market_response()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_response.md),
[`es_model_check()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_check.md),
[`es_operating()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_operating.md),
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md),
[`es_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_portfolio.md),
[`es_spillover()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spillover.md),
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md),
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md),
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md),
[`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)

## Examples

``` r
p <- data.frame(
  firm = "A",
  time = as.POSIXct(
    c(
      "2024-03-01 15:58", "2024-03-01 15:59",
      "2024-03-04 09:30", "2024-03-04 09:31"
    ),
    tz = "America/New_York"
  ),
  price = c(100, 101, 99, 99.5)
)
es_intraday_returns(p) # first bar of each day is NA
#> # A tibble: 4 × 4
#>   firm  time                price      ret
#>   <chr> <dttm>              <dbl>    <dbl>
#> 1 A     2024-03-01 15:58:00 100   NA      
#> 2 A     2024-03-01 15:59:00 101    0.00995
#> 3 A     2024-03-04 09:30:00  99   NA      
#> 4 A     2024-03-04 09:31:00  99.5  0.00504
es_intraday_returns(p, overnight = TRUE) # keeps the close-to-open return
#> # A tibble: 4 × 4
#>   firm  time                price      ret
#>   <chr> <dttm>              <dbl>    <dbl>
#> 1 A     2024-03-01 15:58:00 100   NA      
#> 2 A     2024-03-01 15:59:00 101    0.00995
#> 3 A     2024-03-04 09:30:00  99   -0.0200 
#> 4 A     2024-03-04 09:31:00  99.5  0.00504
```
