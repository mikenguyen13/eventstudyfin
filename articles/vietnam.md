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

[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md)
reads two tables:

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
#> 1    S01 2022-01-03       39.89       0.5 1000
#> 2    S01 2022-01-04          41       0.5 1000
#> 3    S01 2022-01-05       39.94       0.5 1000
head(backend("events"), 3)
#>   symbol       date event_code                event_title   date_exr
#> 1    S01 2023-08-24        DIV Cash dividend announcement 07/09/2023
#> 2    S02 2023-10-06        DIV Cash dividend announcement 20/10/2023
#> 3    S03 2023-09-05        DIV Cash dividend announcement 19/09/2023
#>   date_record exchange
#> 1  08/09/2023     HOSE
#> 2  23/10/2023     HOSE
#> 3  20/09/2023     HOSE
```

Files can also sit in S3-compatible object storage.
[`vn_s3()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md)
reads credentials only from the standard `AWS_*` environment variables,
which you set in `~/.Renviron`:

``` r

#   AWS_ACCESS_KEY_ID=...  AWS_SECRET_ACCESS_KEY=...  AWS_S3_ENDPOINT=...
backend <- vn_s3("my-bucket", tables = list(prices = "prices/", events = "events/"))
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
d <- es_data(source = src, estimation_window = c(-120, -11), event_window = c(-5, 10),
             min_estimation = 60)
d
#> <es_data> finance event study data
#>   Layout:            calendar
#>   Events:            20 usable of 20 (20 firms)
#>   Estimation window: (-120,-11), min 60 obs
#>   Event window:      (-5,10)
#>   Roles available:   market
#>   Trading calendar:  490 days, 2022-02-07 to 2023-12-29
head(d$events[c("event_id", "event_date", "ex_date", "event_code")])
#> # A tibble: 6 × 4
#>   event_id       event_date ex_date    event_code
#>   <chr>          <date>     <date>     <chr>     
#> 1 S01_2023-08-24 2023-08-24 2023-09-07 DIV       
#> 2 S02_2023-10-06 2023-10-06 2023-10-20 DIV       
#> 3 S03_2023-09-05 2023-09-05 2023-09-19 DIV       
#> 4 S04_2023-08-11 2023-08-11 2023-08-25 DIV       
#> 5 S05_2023-05-08 2023-05-08 2023-05-22 DIV       
#> 6 S06_2023-04-19 2023-04-19 2023-05-03 DIV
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
#> Time difference of 8 days
```

**Price limits.** Daily moves are capped at +/-7% on HOSE, +/-10% on HNX
and +/-15% on UPCoM. A large reaction can be spread over several limit
days, so test a few days after the event as well as day 0:

``` r

fit <- es_fit(d, model = "market")
es_test(fit, test = c("t", "bmp", "grank"), window = list(c(0, 0), c(0, 3)))
#> # A tibble: 6 × 14
#>   test  label    measure window window_start window_end     n estimate statistic
#>   <chr> <chr>    <chr>   <chr>         <int>      <int> <int>    <dbl>     <dbl>
#> 1 t     Cross-s… car     (0,0)             0          0    20   0.0276      5.66
#> 2 bmp   Boehmer… car     (0,0)             0          0    20   0.0276      5.51
#> 3 grank Kolari-… car     (0,0)             0          0    20   0.0276      4.64
#> 4 t     Cross-s… car     (0,3)             0          3    20   0.0140      1.79
#> 5 bmp   Boehmer… car     (0,3)             0          3    20   0.0140      1.83
#> 6 grank Kolari-… car     (0,3)             0          3    20   0.0140      1.54
#> # ℹ 5 more variables: df <dbl>, distribution <chr>, p_value <dbl>,
#> #   alternative <chr>, stars <chr>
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

![](vietnam_files/figure-html/unnamed-chunk-9-1.png)

## 4. Factors built from Vietnamese data

US factors do not price the Vietnamese market.
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md)
builds local factors with the Fama and French conventions: 2 x 3 sorts
on size (median) and characteristics (30th/70th percentiles),
value-weighted with lagged market capitalisation. You set the timing.
Here portfolios are formed each July from June size and fiscal-year t-1
accounting data over December market equity, so the accounts were public
at formation:

``` r

# monthly: firm, date, ret, mktcap; fund: firm, fiscal_year, be, op, inv
monthly <- monthly[!monthly$firm %in% vn_index_symbols(), ]
june <- monthly[format(monthly$date, "%m") == "06", ]
dec <- monthly[format(monthly$date, "%m") == "12", ]
chars <- data.frame(firm = june$firm,
                    formation_date = as.Date(paste0(format(june$date, "%Y"), "-07-01")),
                    size = june$mktcap)
dec$formation_date <- as.Date(paste0(as.integer(format(dec$date, "%Y")) + 1, "-07-01"))
fund$formation_date <- as.Date(paste0(fund$fiscal_year + 1, "-07-01"))
chars <- merge(chars, dec[c("firm", "formation_date", "mktcap")], by = c("firm", "formation_date"))
chars <- merge(chars, fund[c("firm", "formation_date", "be", "op", "inv")],
               by = c("firm", "formation_date"))
chars$bm <- chars$be / chars$mktcap   # same units for BE and ME

factors_vn <- es_build_factors(daily, chars, rf = rf_vn, bm = "bm", op = "op", inv = "inv",
                               sort = "dependent", breakpoint_universe = "is_hose")
```

`breakpoint_universe` plays the role of NYSE breakpoints in the US: it
computes breakpoints from HOSE stocks only, so the many small UPCoM
stocks do not set the size median. The output columns (`market`, `rf`,
`mktrf`, `smb`, `hml`, `rmw`, `cma`) plug straight in:

``` r

src <- es_source_vn(backend, event_codes = "DIV",
                    factors = factors_vn[c("date", "rf", "mktrf", "smb", "hml", "rmw", "cma")])
fit_ff5 <- es_fit(es_data(source = src), model = "ff5")
```

## 5. The risk-free rate

Vietnam has no single standard risk-free series. Common proxies are
short government bond yields and the interbank rate. Convert an annual
yield (in decimals) into a daily rate before passing it as `rf`:

``` r

rf_vn <- data.frame(date = yields$date, rf = (1 + yields$yield_1y)^(1 / 250) - 1)
```

## References

Fama, E. F., and French, K. R. (1993). Common risk factors in the
returns on stocks and bonds. *Journal of Financial Economics*, 33(1),
3-56.

Fama, E. F., and French, K. R. (2015). A five-factor asset pricing
model. *Journal of Financial Economics*, 116(1), 1-22.
