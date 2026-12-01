# Event studies in Vietnam

This vignette runs a Vietnamese event study end to end. It uses
**synthetic** files from
[`vn_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_example_files.md),
laid out like typical vendor exports of daily prices and corporate
events, so it runs offline. With your own data, point the backend at
your files and, if needed, rename columns with
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md).
Nothing else changes.

``` r

library(eventstudyfin)
```

## 1. The data

The example folder also has `listings`, `fundamentals` and `yields`
tables, used in sections 4 and 5 to build local factors.
[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md)
itself reads two tables:

- **prices**: one row per symbol and trading day, with a close price and
  a cumulative adjustment factor for splits, stock dividends and rights.
- **events**: one row per corporate event, with an announcement date, an
  event code (e.g. `DIV` for cash dividends) and often an ex-date and a
  record date.

``` r

dir <- vn_example_files()
backend <- vn_files(dir)
head(backend("prices"), 3)
#>   symbol       date close_price adj_ratio unit
#> 1    S01 2021-01-04       40.71       0.5 1000
#> 2    S01 2021-01-05        39.9       0.5 1000
#> 3    S01 2021-01-06       38.14       0.5 1000
head(backend("events"), 3)
#>   symbol       date event_code                event_title   date_exr
#> 1    S01 2023-07-24        DIV Cash dividend announcement 07/08/2023
#> 2    S02 2023-10-13        DIV Cash dividend announcement 27/10/2023
#> 3    S03 2023-06-26        DIV Cash dividend announcement 10/07/2023
#>   date_record exchange
#> 1  08/08/2023     HOSE
#> 2  30/10/2023     HOSE
#> 3  11/07/2023     HOSE
```

Files can also sit in S3-compatible object storage.
[`vn_s3()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md)
reads credentials only from the standard `AWS_*` environment variables,
which you set in `~/.Renviron`:

``` r

#   AWS_ACCESS_KEY_ID=...  AWS_SECRET_ACCESS_KEY=...  AWS_S3_ENDPOINT=...
backend <- vn_s3("my-bucket",
                  tables = list(prices = "prices/", events = "events/"))
```

Column names vary between vendors, so map yours with
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md):

``` r

cols <- vn_columns(close = "close", adj = "adjustment_factor",
                   event_date = "announcement_date", ex_date = "ex_date",
                   ex_date_format = "%Y-%m-%d")
src <- es_source_vn(backend, columns = cols)
```

## 2. Events and returns

Returns come from the close price times the adjustment factor, so splits
and bonus issues do not look like price jumps. Announcement dates are
often ISO (`yyyy-mm-dd`) while ex-dates and record dates are
`dd/mm/yyyy`; each is parsed with its own format.

``` r

src <- es_source_vn(backend, event_codes = "DIV")
d <- es_data(source = src, estimation_window = c(-120, -11),
             event_window = c(-5, 10), min_estimation = 60)
d
#> <es_data> finance event study data
#>   Layout:            calendar
#>   Events:            20 usable of 20 (20 firms)
#>   Estimation window: (-120,-11), min 60 obs
#>   Event window:      (-5,10)
#>   Returns:           simple
#>   Roles available:   market
#>   Trading calendar:  502 days, 2022-01-13 to 2023-12-29
head(d$events[c("event_id", "event_date", "ex_date", "event_code")])
#> # A tibble: 6 × 4
#>   event_id       event_date ex_date    event_code
#>   <chr>          <date>     <date>     <chr>     
#> 1 S01_2023-07-24 2023-07-24 2023-08-07 DIV       
#> 2 S02_2023-10-13 2023-10-13 2023-10-27 DIV       
#> 3 S03_2023-06-26 2023-06-26 2023-07-10 DIV       
#> 4 S04_2023-04-05 2023-04-05 2023-04-19 DIV       
#> 5 S05_2023-07-28 2023-07-28 2023-08-11 DIV       
#> 6 S06_2023-04-20 2023-04-20 2023-05-04 DIV
```

You can also study your own event list: pass
`events = data.frame(firm = <symbol>, event_date = <date>)` to
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).

## 3. Vietnamese market features

**Market index.** The HOSE VN-Index (`"VNINDEX"`, the default) is
usually a symbol in the price table; `"HNXINDEX"` and `"VN30"` are
alternatives.
[`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md)
lists them so they can be kept out of stock universes.

**Trading calendar.** Event time counts trading days on the index’s
dates, so Tet and the national holidays drop out automatically:

``` r

max(diff(d$calendar))   # the longest gap spans Tet
#> Time difference of 10 days
```

**Price limits.** Daily moves are capped at +/-7% on HOSE, +/-10% on HNX
and +/-15% on UPCoM. A large reaction can be spread over several limit
days, so test a few days after the event as well as day 0:

``` r

fit <- es_fit(d, model = "market")
es_test(fit, test = c("t", "bmp", "grank"), window = list(c(0, 0), c(0, 3)))
#> # A tibble: 6 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (0,0)     20   0.0302      8.87 3.50e-8 ***   Cros… car                0
#> 2 bmp   (0,0)     20   0.0302      8.83 3.73e-8 ***   Boeh… car                0
#> 3 grank (0,0)     20   0.0302      6.49 2.61e-9 ***   Kola… car                0
#> 4 t     (0,3)     20   0.0278      2.45 2.40e-2 **    Cros… car                0
#> 5 bmp   (0,3)     20   0.0278      2.44 2.47e-2 **    Boeh… car                0
#> 6 grank (0,3)     20   0.0278      2.27 2.49e-2 **    Kola… car                0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```

**Thin trading.** Many UPCoM stocks do not trade every day. Missing
returns stay missing and never shift a stock’s event clock. Allow some
with `max_missing_event`, and fill them with the benchmark in BHARs
(`es_bhar(missing = "benchmark")`).

**Settlement.** T+2 settlement does not change the announcement-day
reaction, but it matters for ex-dates: use `ex_date` as the event date
to study the ex-dividend price drop.

``` r

autoplot(fit)
```

![Cumulative average abnormal return around Vietnamese dividend
announcements, with a confidence
band.](vietnam_files/figure-html/unnamed-chunk-9-1.png)

## 4. The risk-free rate

Vietnam has no single standard risk-free series; common proxies are
short government bond yields and the interbank rate. The example files
include a one-year yield (annual, decimal). Convert it into a daily rate
over roughly 250 trading days a year:

``` r

dir60 <- vn_example_files(n_firms = 60)
be <- vn_files(dir60)
yields <- be("yields")
rf_vn <- data.frame(date = as.Date(yields$date),
                    rf = (1 + as.numeric(yields$yield_1y))^(1 / 250) - 1)
head(rf_vn, 3)
#>         date           rf
#> 1 2021-01-04 0.0001191354
#> 2 2021-01-05 0.0001192131
#> 3 2021-01-06 0.0001200284
```

## 5. Factors built from Vietnamese data

US factors do not price the Vietnamese market.
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md)
builds local factors with the Fama and French conventions: 2 x 3 sorts
on size (median) and characteristics (30th/70th percentiles),
value-weighted with lagged market capitalisation. You set the timing.
Below, portfolios are formed each July from end-of-June size, and from
fiscal-year t-1 book equity, profitability and investment over
end-of-December market equity, so the accounts were public at formation.
The example uses 60 synthetic firms, which is enough to show the
mechanics. Real studies have hundreds of firms.

**Daily returns and market capitalisation.** Indices are symbols in the
price table, so
[`vn_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_prices.md)
leaves them out of the stock universe. With split-adjusted shares,
market capitalisation is adjusted close times shares:

``` r

listings <- be("listings")
daily <- vn_prices(be)
shares <- as.numeric(listings$shares[match(daily$firm, listings$symbol)])
daily$mktcap <- daily$adj_close * shares
```

**Sorting characteristics**, one row per firm and formation date:

``` r

# market cap on each firm's last trading day of a given month
month_end_cap <- function(month) {
  x <- daily[format(daily$date, "%m") == month, ]
  x <- x[order(x$firm, x$date), ]
  x <- x[!duplicated(paste(x$firm, format(x$date, "%Y")), fromLast = TRUE), ]
  data.frame(firm = x$firm, year = as.integer(format(x$date, "%Y")),
             mktcap = x$mktcap)
}
june <- month_end_cap("06")  # size; formation in July of the same year
dec <- month_end_cap("12")   # market equity; formation next July

fund <- be("fundamentals")
fund[c("fiscal_year", "book_equity", "op", "inv")] <-
  lapply(fund[c("fiscal_year", "book_equity", "op", "inv")], as.numeric)

chars <- data.frame(firm = june$firm, year = june$year, size = june$mktcap)
chars <- merge(chars, data.frame(firm = dec$firm, year = dec$year + 1,
                                 me = dec$mktcap))
chars <- merge(chars, data.frame(firm = fund$symbol,
                                 year = fund$fiscal_year + 1,
                                 be = fund$book_equity, op = fund$op,
                                 inv = fund$inv))
chars$bm <- chars$be / chars$me
chars$formation_date <- as.Date(paste0(chars$year, "-07-01"))
# breakpoints from HOSE stocks only, the analogue of NYSE breakpoints
chars$is_hose <- listings$exchange[match(chars$firm, listings$symbol)] == "HOSE"
table(chars$formation_date)
#> 
#> 2022-07-01 2023-07-01 
#>         60         60
```

**Factors.** `breakpoint_universe` computes the breakpoints from HOSE
stocks only, so the small HNX and UPCoM stocks do not set the size
median:

``` r

factors_vn <- es_build_factors(daily, chars, rf = rf_vn,
                               bm = "bm", op = "op", inv = "inv",
                               sort = "dependent",
                               breakpoint_universe = "is_hose")
factors_vn[!is.na(factors_vn$hml), ][1:3, ]
#> # A tibble: 3 × 9
#>   date       n_firms  market      rf   mktrf      smb      hml      rmw      cma
#>   <date>       <int>   <dbl>   <dbl>   <dbl>    <dbl>    <dbl>    <dbl>    <dbl>
#> 1 2022-07-01      60 0.0136  1.09e-4 0.0135   2.54e-5  0.0103  -1.18e-2 -2.11e-3
#> 2 2022-07-04      60 0.00266 1.09e-4 0.00255  4.78e-3  0.0124  -8.73e-4 -5.31e-4
#> 3 2022-07-05      60 0.0145  1.09e-4 0.0143  -1.34e-3 -0.00489 -1.70e-2  2.21e-3
```

The columns (`market`, `rf`, `mktrf`, `smb`, `hml`, `rmw`, `cma`) are
the package’s factor roles, so they plug straight into the event study.
The five-factor model uses `mktrf` from the value-weighted market built
from the stocks; the `market` role, used by the market model, stays
VN-Index:

``` r

src <- es_source_vn(be, event_codes = "DIV",
                    factors = factors_vn[c("date", "rf", "mktrf", "smb",
                                           "hml", "rmw", "cma")])
d_ff <- es_data(source = src, estimation_window = c(-120, -11),
                event_window = c(-5, 10), min_estimation = 60)
fit_ff5 <- es_fit(d_ff, model = "ff5")
es_test(fit_ff5, test = c("t", "bmp"), window = c(0, 3))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (0,3)     60   0.0295      5.57 6.66e-7 ***   Cros… car                0
#> 2 bmp   (0,3)     60   0.0295      5.60 5.96e-7 ***   Boeh… car                0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```

## References

Fama, E. F., and French, K. R. (1993). Common risk factors in the
returns on stocks and bonds. *Journal of Financial Economics*, 33(1),
3-56.

Fama, E. F., and French, K. R. (2015). A five-factor asset pricing
model. *Journal of Financial Economics*, 116(1), 1-22.
