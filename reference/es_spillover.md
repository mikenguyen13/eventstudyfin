# Spillover portfolios: rivals, suppliers and customers

Builds, for each event, a portfolio of firms related to the event firm,
so the standard pipeline measures how the event moves *them*: industry
rivals (contagion versus competitive effects; Lang and Stulz 1992), or
suppliers and customers from a link table (Cohen and Frazzini 2008).
Each portfolio is one pseudo-firm whose return on a date is the
(`weight`-weighted) mean return of the related firms that traded.
Portfolio returns average away firm-specific noise and keep the
cross-sectional dependence of related firms out of the test statistics.

## Usage

``` r
es_spillover(
  returns,
  events,
  firm = "firm",
  date = "date",
  ret = "ret",
  event_date = "event_date",
  event_id = NULL,
  industry = NULL,
  links = NULL,
  weight = NULL,
  exclude_days = 10,
  min_firms = 1L,
  span = 550
)
```

## Arguments

- returns:

  Data frame of firm returns, one row per firm and date.

- events:

  Data frame of events with `firm` and `event_date`.

- firm, date, ret, event_date:

  Column names.

- event_id:

  Optional column of `events` with event ids; default
  `"<firm>_<event_date>"`.

- industry:

  Column of `returns` with the industry code; rivals are firms with the
  event firm's industry (each firm's last non-missing value).

- links:

  Alternative to `industry`: a data frame with columns `firm` (named as
  in `returns`) and `related`, one row per related pair, e.g. major
  customers of each supplier.

- weight:

  Optional column of `returns` with portfolio weights, such as the
  previous day's market value; equal weights if `NULL`.

- exclude_days:

  Related firms with an event of their own within this many calendar
  days of the event are left out (`NULL` keeps them).

- min_firms:

  Events with fewer related firms are dropped.

- span:

  Calendar days of portfolio returns kept on each side of the event,
  enough for the estimation window; `NULL` keeps all dates.

## Value

A list with `returns` (`firm`, `date`, `ret`, `n_firms`; `firm` is
`"<event_id>|related"`) and `events` (`event_id`, `firm`, `event_date`,
`event_firm`, `n_related`), ready for
`es_data(s$returns, s$events, market_data = ...)`.

## References

Cohen, L., & Frazzini, A. (2008). Economic links and predictable
returns. *Journal of Finance*, 63(4), 1977-2011.

Lang, L. H. P., & Stulz, R. M. (1992). Contagion and competitive
intra-industry effects of bankruptcy announcements. *Journal of
Financial Economics*, 32(1), 45-60.

## See also

Other analyses:
[`es_adjustment()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_adjustment.md),
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md),
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md),
[`es_intraday_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_returns.md),
[`es_intraday_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_test.md),
[`es_market_event()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_event.md),
[`es_market_response()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_response.md),
[`es_model_check()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_check.md),
[`es_operating()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_operating.md),
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md),
[`es_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_portfolio.md),
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md),
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md),
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md),
[`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)

## Examples

``` r
sim <- es_simulate(n_events = 20, seed = 3)
r <- sim$returns
r$industry <- as.integer(factor(r$firm)) %% 2
s <- es_spillover(r, sim$events[1:4, ], industry = "industry", exclude_days = NULL)
mkt <- unique(sim$returns[c("date", "mkt")])
d <- es_data(s$returns, s$events, market_data = mkt, market = "mkt")
#> Dropped 1 of 4 events (missing event-window returns: 1). See `$events` for details.
es_test(es_fit(d), window = c(0, 0))
#> # A tibble: 7 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (0,0)      3  5.17e-5    0.0145   0.990 ""    Cros… car                0
#> 2 pate… (0,0)      3  5.17e-5   -0.0750   0.940 ""    Pate… car                0
#> 3 bmp   (0,0)      3  5.17e-5   -0.112    0.921 ""    Boeh… car                0
#> 4 kp    (0,0)      3  5.17e-5   -0.0736   0.948 ""    Kola… car                0
#> 5 corr… (0,0)      3  5.17e-5   -0.260    0.795 ""    Corr… car                0
#> 6 gen_… (0,0)      3  5.17e-5   -0.635    0.525 ""    Gene… car                0
#> 7 grank (0,0)      3  5.17e-5   -0.288    0.774 ""    Kola… car                0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
