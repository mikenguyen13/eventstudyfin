# US data sources: CRSP, the French data library and Yahoo

These examples need network access or a subscription, so they are not
run when the vignette is built. Each one produces tables in the shape of
[`es_contract()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md),
so the event study code that follows is identical whatever the source.

``` r

library(eventstudyfin)
```

## Factors: the Kenneth French data library

[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md)
downloads factor returns with **frenchdata**, converts them from percent
to decimals, and names them with the package’s roles:

``` r

ff <- es_french_factors(c("ff5_daily", "mom_daily"))
ff
#> date, mktrf, smb, hml, rmw, cma, rf, umd, market
```

## Research data: CRSP through WRDS

[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md)
takes any DBI connection. You open it, so your credentials stay with you
(WRDS reads the password from `~/.pgpass`):

``` r

con <- DBI::dbConnect(RPostgres::Postgres(),
                      host = "wrds-pgdata.wharton.upenn.edu",
                      port = 9737, dbname = "wrds", sslmode = "require",
                      user = Sys.getenv("WRDS_USER"))

events <- data.frame(firm = c(14593, 10107),                      # PERMNOs
                     event_date = as.Date(c("2023-08-03", "2023-07-25")))

d <- es_data(events = events, source = es_source_crsp(con, factors = ff))
fit <- es_fit(d, model = "carhart")
es_test(fit, window = c(-1, 1))
```

The adapter reads `crsp.dsf` (returns), `crsp.dsi` (the value-weighted
market, `vwretd`) and `crsp.dsedelist`. Delisting returns are compounded
into the last return (Shumway 1997), so delisted firms do not silently
drop out. To use the CIZ tables or a local copy, point `stock_table`,
`index_table` and `delist_table` elsewhere.

## Free data: Yahoo Finance

For teaching and quick checks,
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)
uses **quantmod** to download adjusted closes, with the S&P 500
(`^GSPC`) as the market:

``` r

events <- data.frame(firm = c("AAPL", "MSFT"),
                     event_date = as.Date(c("2023-08-03", "2023-07-25")))
d <- es_data(events = events, source = es_source_yahoo())
es_test(es_fit(d), window = c(-1, 1))
```

Yahoo has survivorship bias (delisted firms are missing) and occasional
data errors, so use CRSP for research.

## Combining sources

Sources are just tables, so you can mix them. For example, Yahoo returns
with French factors:

``` r

src <- es_source_yahoo()
res <- src$fetch(events = events)
md <- merge(res$market_data, ff[c("date", "rf", "smb", "hml")], by = "date")
d <- es_data(res$returns, res$events, market_data = md, market = "market",
             rf = "rf", factors = c(smb = "smb", hml = "hml"))
```

## References

Shumway, T. (1997). The delisting bias in CRSP data. *Journal of
Finance*, 52(1), 327-340.
