# Global event study: automakers and the 2025 US auto tariff

**Abstract.** When the US announced a 25% tariff on imported cars on 26
March 2025, 23 automakers listed on ten exchanges lost two and a half to
five percent over three days, whichever benchmark measures the loss. The
carmakers that lost more were those that had lost more on 3 February
2025, the first session after the US ordered tariffs on imports from
Mexico and Canada. Of 226 days in the year before, 3 February ranks
eighth at predicting which carmakers lost, and its abnormal returns
alone explain a third of the variation across firms (placebo p = 0.03
against 199 earlier windows). They also account for about half of the
gain of the two Chinese makers, which sell almost no cars in the US. The
study needs four kinds of data, none of them from this package: tickers
and prices from Yahoo Finance through quantmod and tidyfinance, exchange
rates and the Treasury bill yield from FRED, and factors from three free
libraries that cover the world, Kenneth French’s regional Fama-French
factors, the 153 factors of Jensen, Kelly and Pedersen (2023) for more
than 90 countries, and AQR’s factors for 24 countries. The benchmarks
differ in what they expected the carmakers to earn, not in what they
earned, and whether the loss is significant depends less on the
benchmark than on whether the test allows for the fact that every firm
had its news on the same day.

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
```

## 1. The event

On 26 March 2025 the US government announced a 25% tariff on imported
cars and light trucks, to take effect on 3 April, with tariffs on
imported parts to follow. The announcement came in the late afternoon in
Washington, after the New York close, so the first trading session that
could price it was 27 March in every market of the sample: Tokyo, Seoul
and Hong Kong open while New York is closed, and Europe opens a few
hours later. Day 0 is 27 March 2025 for every firm. Part of the news may
have reached US investors during the session of 26 March, which the
window (-1, +1) covers.

The sample is 23 carmakers: seven Japanese, two Korean, eight European,
four North American and two Chinese. The Chinese makers sell almost no
cars in the US and serve as a contrast. The event window stops on 1
April, before the broader tariffs announced on 2 April.

## 2. Data from other packages

| Data | Source | Package and function |
|----|----|----|
| Exchange conventions, Yahoo suffixes and indices | Built in, with cited sources | [`es_exchanges()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md) |
| Index members with Yahoo tickers | iShares fund holdings | `tidyfinance::download_data("constituents")` |
| Daily prices, any of 48 exchanges | Yahoo Finance | [`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md) (quantmod), or `tidyfinance::download_data("stock_prices")` with [`es_returns_from_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_returns_from_prices.md) |
| Exchange rates | FRED (`DEXJPUS`, `DEXUSEU`, …) | `quantmod::getSymbols(src = "FRED")`, then [`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md) |
| Risk-free rate | FRED (`DTB3`), or the French library | [`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md), [`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md) |
| Fama-French factors for the US and six regions | Kenneth French data library | `es_french_factors(region = )` (frenchdata) |
| 153 factors and 13 themes for more than 90 countries | JKP Global Factor Data | [`es_jkp_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_jkp_factors.md) |
| Betting against beta, quality minus junk, HML Devil, 24 countries | AQR data library | [`es_aqr_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aqr_factors.md) (readxl) |

Other packages plug in the same way. yfR, tidyquant, riingo (Tiingo) and
alphavantager return long price tables that
[`es_returns_from_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_returns_from_prices.md)
or
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)
read, and any of them can replace the downloader of the Yahoo source
through its `get` argument. tidyfinance also downloads the q-factors of
Hou, Xue and Zhang (2015) and the Open Source Asset Pricing signals of
Chen and Zimmermann (2022), both for the US.

``` r

# any price package can feed the Yahoo source: get(symbol, from, to)
# returns date and adjusted close
src <- es_source_yahoo(exchange = "XTKS", get = function(symbol, from, to) {
  p <- alphavantager::av_get(symbol, av_fun = "TIME_SERIES_DAILY_ADJUSTED", outputsize = "full")
  p <- p[p$timestamp >= from & p$timestamp <= to, ]
  data.frame(date = p$timestamp, adjusted = p$adjusted_close)
})
```

### 2.1 Rebuilding the data

The script `data-raw/case_world.R` downloads everything and saves the
file this article reads. Nothing needs an account or a key:

``` r

# Data for the article "Global: automakers and the 2025 US auto tariff".
# Every source is free and needs no account. Prices come from Yahoo Finance
# through es_source_yahoo() (quantmod) and tidyfinance, exchange rates and
# the Treasury bill yield from FRED through quantmod, index members from
# iShares through tidyfinance, and factors from the libraries of Kenneth
# French, Jensen, Kelly and Pedersen, and AQR. Saves
# the file the article reads, vignettes/articles/data/world.rds.
library(eventstudyfin)
cache <- es_cache_dir()
from <- as.Date("2023-06-01")
to <- as.Date("2025-06-30")
keep <- function(x) x[x$date >= from & x$date <= to, , drop = FALSE]

# Automakers by home exchange. Firms carry local codes; es_source_yahoo()
# adds each exchange's Yahoo suffix (7203 -> 7203.T).
firms <- data.frame(
  firm = c(
    "7203", "7267", "7201", "7261", "7270", "7211", "7269", "005380", "000270",
    "VOW3", "BMW", "MBG", "P911", "STLAM", "RACE", "RNO", "VOLCAR-B", "MG", "GM", "F", "TSLA",
    "1211", "0175"
  ),
  name = c(
    "Toyota", "Honda", "Nissan", "Mazda", "Subaru", "Mitsubishi Motors", "Suzuki", "Hyundai",
    "Kia", "Volkswagen", "BMW", "Mercedes-Benz", "Porsche", "Stellantis", "Ferrari", "Renault",
    "Volvo Cars", "Magna", "General Motors", "Ford", "Tesla", "BYD", "Geely"
  ),
  exchange = c(
    rep("XTKS", 7), rep("XKRX", 2), rep("XETR", 4), rep("XMIL", 2), "XPAR", "XSTO", "XTSE",
    "XNYS", "XNYS", "XNAS", "XHKG", "XHKG"
  ),
  region = c(rep("Japan", 7), rep("Korea", 2), rep("Europe", 8), rep("North America", 4), rep("China", 2))
)
firms$currency <- vapply(firms$exchange, function(x) es_exchange(x)$currency, "")
firms$event_date <- as.Date("2025-03-27")

# One Yahoo source per exchange: stock returns plus the exchange's index
got <- lapply(split(firms, firms$exchange), function(e) {
  ex <- e$exchange[1]
  x <- es_source_yahoo(exchange = ex, cache = cache)$fetch(events = e[c("firm", "event_date")])
  list(returns = x$returns, index = stats::setNames(x$market_data, c("date", ex)))
})
returns <- keep(do.call(rbind, lapply(got, `[[`, "returns")))
returns$currency <- firms$currency[match(returns$firm, firms$firm)]
indices <- keep(Reduce(function(a, b) merge(a, b, by = "date", all = TRUE), lapply(got, `[[`, "index")))
rownames(returns) <- NULL

# The same prices through another package, to check the two routes agree
tf_prices <- tidyfinance::download_data("stock_prices",
  symbols = c("7203.T", "GM"),
  start_date = "2025-01-01", end_date = "2025-03-31"
)

# Index members with Yahoo tickers (iShares fund holdings)
nikkei <- tidyfinance::download_data("constituents", index = "Nikkei 225")

# FRED quotes foreign currency per US dollar, except the euro (dollars per
# euro); es_convert_currency() wants dollars per unit of local currency.
fred <- function(id) {
  x <- quantmod::getSymbols(id, src = "FRED", auto.assign = FALSE)
  keep(data.frame(date = as.Date(zoo::index(x)), value = as.numeric(x)))
}
fx_ids <- c(JPY = "DEXJPUS", KRW = "DEXKOUS", EUR = "DEXUSEU", SEK = "DEXSDUS", CAD = "DEXCAUS", HKD = "DEXHKUS")
fx <- do.call(rbind, lapply(names(fx_ids), function(cur) {
  x <- fred(fx_ids[[cur]])
  data.frame(date = x$date, currency = cur, rate = if (cur == "EUR") x$value else 1 / x$value)
}))
dtb3 <- fred("DTB3")

# Factor libraries
# keyed as world.rds and the article name them
regions <- c(
  us = "US", developed = "Developed", europe = "Europe", japan = "Japan",
  asia_pacific_ex_japan = "Asia Pacific ex Japan", north_america = "North America"
)
french <- lapply(regions, function(r) {
  keep(es_french_factors(c("ff5_daily", "mom_daily"), region = r, cache = cache))
})
# JKP's default capped value weights tilt the market toward smaller stocks;
# value weights give the usual market portfolio
jkp_countries <- c("jpn", "kor", "deu", "ita", "fra", "swe", "can", "usa", "hkg")
jkp_markets <- keep(es_jkp_factors(c(jkp_countries, "world"), "mkt", weighting = "vw", cache = cache))
jkp_usa_capped <- keep(es_jkp_factors("usa", "mkt", cache = cache))
jkp_world <- keep(es_jkp_factors("world", c("mkt", "all_themes"), cache = cache))
aqr_global <- keep(merge(
  es_aqr_factors("bab_daily", "Global", cache = cache),
  es_aqr_factors("qmj_daily", "Global", cache = cache)[c("date", "qmj")],
  by = "date"
))
aqr_markets <- keep(es_aqr_factors("bab_daily", c("JPN", "DEU", "USA"), cache = cache))

saveRDS(
  list(
    firms = firms, returns = returns, indices = indices, tf_prices = tf_prices,
    nikkei = nikkei, fx = fx, dtb3 = dtb3, french = french,
    jkp_markets = jkp_markets, jkp_usa_capped = jkp_usa_capped, jkp_world = jkp_world, aqr_global = aqr_global,
    aqr_markets = aqr_markets
  ),
  "vignettes/articles/data/world.rds",
  compress = "xz"
)
```

``` r

x <- readRDS("data/world.rds")
x$firms[c("firm", "name", "exchange", "region", "currency")]
#>        firm              name exchange        region currency
#> 1      7203            Toyota     XTKS         Japan      JPY
#> 2      7267             Honda     XTKS         Japan      JPY
#> 3      7201            Nissan     XTKS         Japan      JPY
#> 4      7261             Mazda     XTKS         Japan      JPY
#> 5      7270            Subaru     XTKS         Japan      JPY
#> 6      7211 Mitsubishi Motors     XTKS         Japan      JPY
#> 7      7269            Suzuki     XTKS         Japan      JPY
#> 8    005380           Hyundai     XKRX         Korea      KRW
#> 9    000270               Kia     XKRX         Korea      KRW
#> 10     VOW3        Volkswagen     XETR        Europe      EUR
#> 11      BMW               BMW     XETR        Europe      EUR
#> 12      MBG     Mercedes-Benz     XETR        Europe      EUR
#> 13     P911           Porsche     XETR        Europe      EUR
#> 14    STLAM        Stellantis     XMIL        Europe      EUR
#> 15     RACE           Ferrari     XMIL        Europe      EUR
#> 16      RNO           Renault     XPAR        Europe      EUR
#> 17 VOLCAR-B        Volvo Cars     XSTO        Europe      SEK
#> 18       MG             Magna     XTSE North America      CAD
#> 19       GM    General Motors     XNYS North America      USD
#> 20        F              Ford     XNYS North America      USD
#> 21     TSLA             Tesla     XNAS North America      USD
#> 22     1211               BYD     XHKG         China      HKD
#> 23     0175             Geely     XHKG         China      HKD
```

## 3. Tickers

Yahoo names a stock by its local code plus a suffix for the exchange.
The exchange profiles hold the suffix, the index and the trading
currency, so `es_source_yahoo(exchange = "XTKS")` turns Toyota’s code
7203 into `7203.T` and benchmarks it against the Nikkei 225:

``` r

ex <- es_exchanges()
ex[ex$mic %in% x$firms$exchange, c("mic", "acronym", "currency", "index", "yahoo_index", "yahoo_suffix")]
#> # A tibble: 10 × 6
#>    mic   acronym currency index             yahoo_index yahoo_suffix
#>    <chr> <chr>   <chr>    <chr>             <chr>       <chr>       
#>  1 XTSE  TSX     CAD      S&P/TSX Composite ^GSPTSE     ".TO"       
#>  2 XETR  Xetra   EUR      DAX               ^GDAXI      ".DE"       
#>  3 XPAR  NA      EUR      CAC 40            ^FCHI       ".PA"       
#>  4 XHKG  HKEX    HKD      Hang Seng Index   ^HSI        ".HK"       
#>  5 XMIL  NA      EUR      FTSE MIB          FTSEMIB.MI  ".MI"       
#>  6 XTKS  TSE     JPY      Nikkei 225        ^N225       ".T"        
#>  7 XKRX  KRX     KRW      KOSPI             ^KS11       ".KS"       
#>  8 XSTO  NA      SEK      OMX Stockholm 30  ^OMX        ".ST"       
#>  9 XNAS  Nasdaq  USD      NASDAQ Composite  ^IXIC       ""          
#> 10 XNYS  NYSE    USD      S&P 500           ^GSPC       ""
```

Index members are a convenient way to build a sample. The holdings files
of iShares funds, read by tidyfinance, list them with Yahoo tickers. The
Japanese carmakers of the sample are all in the Nikkei 225:

``` r

autos <- "^(TOYOTA|HONDA|NISSAN|MAZDA|SUZUKI) MOTOR$|^SUBARU$|^MITSUBISHI MOTORS$"
x$nikkei[grepl(autos, x$nikkei$name), ]
#> # A tibble: 7 × 5
#>   symbol name              location exchange             currency
#>   <chr>  <chr>             <chr>    <chr>                <chr>   
#> 1 7203.T TOYOTA MOTOR      Japan    Tokyo Stock Exchange JPY     
#> 2 7267.T HONDA MOTOR       Japan    Tokyo Stock Exchange JPY     
#> 3 7269.T SUZUKI MOTOR      Japan    Tokyo Stock Exchange JPY     
#> 4 7270.T SUBARU            Japan    Tokyo Stock Exchange JPY     
#> 5 7201.T NISSAN MOTOR      Japan    Tokyo Stock Exchange JPY     
#> 6 7261.T MAZDA MOTOR       Japan    Tokyo Stock Exchange JPY     
#> 7 7211.T MITSUBISHI MOTORS Japan    Tokyo Stock Exchange JPY
```

## 4. Prices from two packages agree

The Yahoo source downloads adjusted closes with quantmod and computes
simple returns. tidyfinance reads the same Yahoo series and returns a
long price table, which
[`es_returns_from_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_returns_from_prices.md)
turns into returns. On the first quarter of 2025 the two routes give the
same returns for Toyota and General Motors:

``` r

tf <- es_returns_from_prices(x$tf_prices, firm = "symbol", price = "adjusted_close")
yh <- x$returns[x$returns$firm %in% c("7203", "GM"), ]
yh$symbol <- ifelse(yh$firm == "GM", "GM", "7203.T")
both <- merge(tf, yh, by = c("symbol", "date"), suffixes = c("_tidyfinance", "_yahoo"))
nrow(both)
#> [1] 116
max(abs(both$ret_tidyfinance - both$ret_yahoo), na.rm = TRUE)
#> [1] 3.25686e-07
```

Yahoo keeps no delisted firms, and its histories are sometimes revised
or wrong, so for published work use a research database such as CRSP
([`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md))
or a vendor’s files
([`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)).
For a case study of large, listed carmakers it is enough.

## 5. Currencies and the risk-free rate

The three factor libraries report US-dollar returns. A Japanese stock’s
yen return plus the change in the dollar price of the yen is its dollar
return, which
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md)
computes from daily rates. FRED publishes them for the main currencies,
quoted as foreign currency per dollar except the euro. The data script
inverts them to dollars per unit of local currency:

``` r

usd <- es_convert_currency(x$returns, x$fx, firm = "firm")
toyota <- merge(x$returns[x$returns$firm == "7203", ], usd[usd$firm == "7203", ], by = c("firm", "date"))
c(
  sd_yen = sd(toyota$ret.x, na.rm = TRUE), sd_usd = sd(toyota$ret.y, na.rm = TRUE),
  correlation = cor(toyota$ret.x, toyota$ret.y, use = "complete.obs")
)
#>      sd_yen      sd_usd correlation 
#>  0.02372076  0.02342551  0.95869386
```

FRED’s rates are noon buying rates in New York, hours after Tokyo closes
and before New York does. The currency return therefore covers a
slightly different period than the stock return, which adds noise to
dollar returns in Asia. That is one reason to prefer local returns
against a local index when the question allows it (Campbell, Cowan and
Salotti 2010), as Section 7 does.

The risk-free rate in the French library is the one-month Treasury bill.
[`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md)
turns any annual yield into a daily rate, for example the three-month
bill from FRED, or a local government bill for a local excess return.
The two US rates differ by a fraction of a basis point a day:

``` r

rf_bill <- es_rf_from_yield(x$dtb3, yield = "value", percent = TRUE, dates = x$french$us$date)
rf <- merge(rf_bill, x$french$us[c("date", "rf")], by = "date", suffixes = c("_dtb3", "_french"))
summary(1e4 * (rf$rf_dtb3 - rf$rf_french)) # basis points per day
#>     Min.  1st Qu.   Median     Mean  3rd Qu.     Max. 
#> -0.37868 -0.34060  0.01561 -0.11074  0.03069  0.07215
```

## 6. Three factor libraries

All three libraries build factors the same way in every country, so a
multi-country study can use one definition everywhere.

- **French**
  ([`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md)):
  market, size, value, profitability, investment and momentum, daily
  from 1990 for developed markets as a whole, developed markets outside
  the US, Europe, Japan, Asia Pacific outside Japan and North America
  (Fama and French 2012, 2017), plus monthly factors for emerging
  markets. Pass `region =`.
- **JKP**
  ([`es_jkp_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_jkp_factors.md)):
  the market, 153 factors from the anomalies literature and 13 themes
  that average them, for more than 90 countries and five regions, daily
  and monthly (Jensen, Kelly and Pedersen 2023). Licensed for
  non-commercial use with credit.
- **AQR**
  ([`es_aqr_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aqr_factors.md)):
  betting against beta (Frazzini and Pedersen 2014), quality minus junk
  (Asness, Frazzini and Pedersen 2019) and value with the current price
  (Asness and Frazzini 2013), with market, size, value and momentum, for
  24 countries and five aggregates, daily from 1926 for the US market.

The country markets of the three libraries track each other and the
local index closely. Daily correlations over the sample, with each index
turned into dollars (Europe for France’s regional factor, which has no
German one):

``` r

in_usd <- function(mic, cur) es_convert_currency(x$indices[c("date", mic)], x$fx, ret = mic, currency = cur)
lib_cor <- function(mic, cur, french, jkp, aqr) {
  m <- Reduce(function(a, b) merge(a, b, by = "date"), list(
    in_usd(mic, cur), x$french[[french]][c("date", "market")],
    x$jkp_markets[c("date", jkp)], x$aqr_markets[c("date", aqr)]
  ))
  stats::setNames(round(cor(m[[2]], m[3:5], use = "complete.obs")[1, ], 2), c("French", "JKP", "AQR"))
}
lc <- rbind(
  "Japan (Nikkei 225)" = lib_cor("XTKS", "JPY", "japan", "jpn_mktrf", "jpn_market"),
  "Germany (DAX)" = lib_cor("XETR", "EUR", "europe", "deu_mktrf", "deu_market"),
  "US (S&P 500)" = lib_cor("XNYS", "USD", "us", "usa_mktrf", "usa_market")
)
lc
#>                    French  JKP  AQR
#> Japan (Nikkei 225)   0.95 0.95 0.96
#> Germany (DAX)        0.90 0.97 0.97
#> US (S&P 500)         1.00 1.00 1.00
```

``` r

capped <- merge(x$indices[c("date", "XNYS")], x$jkp_usa_capped, by = "date")
cor(capped$XNYS, capped$mktrf, use = "complete.obs")
#> [1] 0.9234212
```

The JKP markets above are value weighted (`weighting = "vw"`). The JKP
default caps each stock’s weight at the NYSE 80th size percentile, which
suits factors but tilts the market toward smaller stocks: the capped US
market correlates only 0.92 with the S&P 500, against 1.00 for the
value-weighted one. The Japanese and German correlations are lower than
the US ones mostly because of the currency timing above, and because the
Nikkei 225 is a price-weighted index of 225 stocks rather than the whole
market.

The JKP themes give a compact global factor model. The world market and
five themes, with the sample’s last months:

``` r

tail(x$jkp_world[c("date", "mktrf", "value", "momentum", "quality", "low_risk", "size")], 3)
#> # A tibble: 3 × 7
#>   date         mktrf     value  momentum  quality   low_risk     size
#>   <date>       <dbl>     <dbl>     <dbl>    <dbl>      <dbl>    <dbl>
#> 1 2025-06-27 0.00356  0.000914 -0.000952 0.00246  -0.0000417 -0.00322
#> 2 2025-06-29 0.0138   0.00149   0.000674 0.00133  -0.00240    0.00157
#> 3 2025-06-30 0.00408 -0.00396   0.00485  0.000220 -0.00209   -0.00114
```

## 7. The event study

Before any model, the raw prices. One carmaker from each region, in its
own currency, each set to 100 at its close of 26 March 2025:

``` r

pick <- c(Toyota = "7203", Hyundai = "005380", Volkswagen = "VOW3", "General Motors" = "GM", BYD = "1211")
lev <- do.call(rbind, lapply(names(pick), function(n) {
  r <- x$returns[x$returns$firm == pick[[n]] & !is.na(x$returns$ret), ]
  r <- r[r$date >= as.Date("2025-03-10") & r$date <= as.Date("2025-04-01"), ]
  v <- cumprod(1 + r$ret[order(r$date)])
  data.frame(name = n, date = sort(r$date), value = 100 * v / v[sort(r$date) == as.Date("2025-03-26")])
}))
lev$name <- factor(lev$name, names(pick))
ggplot(lev, aes(date, value, colour = name)) +
  geom_hline(yintercept = 100, colour = "grey80") +
  geom_vline(xintercept = as.Date("2025-03-26") + 0.5, linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  scale_colour_manual(values = c("#1d5f99", "#5b8fc7", "#9e2a2b", "#d08c60", "#6b8e23")) +
  labs(
    x = NULL, y = "Close of 26 March 2025 = 100", colour = NULL,
    title = "Five carmakers around the tariff announcement"
  ) +
  theme(legend.position = "bottom")
```

**Five carmakers around the tariff announcement**  

On 27 March General Motors fell 7.4%, Hyundai 4.3%, Toyota 2.0% and
Volkswagen 1.5%, while BYD rose 2.3%. General Motors had already fallen
on 26 March, in the New York session that part of the news reached. By 1
April all five were below their close of 26 March, BYD by the least.

### 7.1 Local returns against the home index

The first design keeps each stock in its own currency and measures it
against its home index, the market model of Campbell, Cowan and Salotti
(2010). `market_by = "exchange"` gives each firm the index of its
exchange, and each event’s days follow that index’s trading calendar, so
the Japanese holiday of 20 March does not shift the Japanese event
clock.

``` r

ev <- x$firms
mics <- unique(ev$exchange)
d_local <- es_data(x$returns, ev,
  market_data = x$indices, factors = stats::setNames(mics, mics),
  market_by = "exchange", event_window = c(-4, 3)
)
d_local
#> <es_data> finance event study data
#>   Layout:            calendar
#>   Events:            23 usable of 23 (23 firms)
#>   Estimation window: (-250,-11), min 100 obs
#>   Event window:      (-4,3)
#>   Returns:           simple
#>   Roles available:   XTKS, XKRX, XETR, XMIL, XPAR, XSTO, XTSE, XNYS, XNAS, XHKG, market
#>   Trading calendar:  366 days, 2024-02-02 to 2025-06-30
fit_local <- es_fit(d_local, "market")
```

### 7.2 One date for every firm

Every firm had its news on the same day, so their abnormal returns share
that day’s industry and macro shocks. Tests that treat the 23 abnormal
returns as independent then overstate the evidence (Brown and Warner
1985). The crude dependence adjustment uses the time series of average
abnormal returns, and the test of Kolari and Pynnonen (2010) corrects
the standardized test of Boehmer, Musumeci and Poulsen (1991) for the
average correlation of the firms’ estimation-window residuals:

``` r

residual_correlation(fit_local)
#> [1] 0.1218407
tests <- c("t", "crude", "bmp", "kp")
es_table(es_test(fit_local, test = tests, window = list(c(0, 0), c(-1, 1), c(-4, -2))))
#>  Window  N  CAAR (%) Median (%) % positive t        Crude t  BMP t    KP t  
#>  (0,0)   23 -2.123   -1.739     21.7       -3.96*** -3.28*** -3.82*** -1.87*
#>  (-1,1)  23 -2.538   -2.613     17.4       -4.14*** -2.27**  -4.20*** -2.05*
#>  (-4,-2) 23 0.980    0.342      52.2       1.12     0.87     1.11     0.54  
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Over (-1, +1) the average carmaker lost 2.5% against its home index. The
residual correlation is small, but with 23 firms on one date it shrinks
the standardized statistic from -4.20 to -2.05. The days before the
announcement show nothing.

### 7.3 Benchmarks from each library

The same events in dollars, against five benchmarks built from the
libraries:

- **JKP home market**: each firm’s country market from JKP, again
  through `market_by`.
- **World market model**: local return on the home index and the JKP
  world market, with the world’s previous day for markets that close
  before New York (Park 2004,
  [`es_model_world()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_world.md)).
- **French developed FF5**: the five factors of developed markets.
- **AQR global**: market, size, HML Devil, momentum, betting against
  beta and quality minus junk, plus the previous day’s market.
- **JKP world themes**: the world market and five themes, plus the
  previous day’s market.

The world and AQR aggregates mix markets that close at different times,
so a Tokyo close on day t has not seen day t’s New York session but has
seen day t-1’s. The lagged market
([`es_lag_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_lag_returns.md))
picks that up (Dimson 1979). The French developed file fills Christmas
and New Year’s Day, when most of its markets are closed, with a zero
total return, which
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
flags as filled holidays, and the JKP world file has Sunday rows from
markets that trade then. Both are dropped. JKP returns are in excess of
the US bill, so the risk-free rate comes from the FRED bill yield on
every JKP date, not only on US trading days.

``` r

country <- c(
  XTKS = "jpn", XKRX = "kor", XETR = "deu", XMIL = "ita", XPAR = "fra", XSTO = "swe",
  XTSE = "can", XNYS = "usa", XNAS = "usa", XHKG = "hkg"
)
ev$home <- paste0(country[ev$exchange], "_mktrf")
homes <- unique(ev$home)
d_jkp <- es_data(usd, ev,
  market_data = x$jkp_markets, factors = stats::setNames(homes, homes),
  market_by = "home", event_window = c(-4, 3), quiet = TRUE
)

weekday <- function(m) m[!format(m$date, "%u") %in% c("6", "7"), , drop = FALSE]
world <- es_lag_returns(weekday(x$jkp_markets[c("date", "world_mktrf")]), "world_mktrf")
d_world <- es_data(x$returns, ev,
  market_data = merge(x$indices, world, by = "date", all.x = TRUE),
  factors = c(stats::setNames(mics, mics), world = "world_mktrf", world_lag1 = "world_mktrf_lag1"),
  market_by = "exchange", event_window = c(-4, 3), quiet = TRUE
)

ff <- x$french$developed
ff <- ff[!format(ff$date, "%m-%d") %in% c("12-25", "01-01"), ]
ff_roles <- c(smb = "smb", hml = "hml", rmw = "rmw", cma = "cma")
d_ff <- es_data(usd, ev,
  market_data = ff, market = "market", rf = "rf",
  factors = c(mktrf = "mktrf", ff_roles), event_window = c(-4, 3), quiet = TRUE
)
#> Warning in es_data(usd, ev, market_data = ff, market = "market", rf = "rf", : 7 firm returns fall on dates missing from the trading calendar (e.g. firm `7203` on 2024-12-25) and are ignored. If the market data lack a day the market was open, that return is lost and later days shift in event time.
#> i Fix: Fill the missing days in the market data, pass `calendar =` with every trading day, or use `market_by =` for firms on other exchanges.

aqr <- es_lag_returns(x$aqr_global, "mktrf")
d_aqr <- es_data(usd, ev,
  market_data = aqr, rf = "rf", event_window = c(-4, 3), quiet = TRUE,
  factors = c(
    mktrf = "mktrf", mktrf_lag1 = "mktrf_lag1", smb = "smb", hml_devil = "hml_devil",
    umd = "umd", bab = "bab", qmj = "qmj"
  )
)
aqr6 <- es_linear_model("aqr6",
  regressors = c("mktrf", "mktrf_lag1", "smb", "hml_devil", "umd", "bab", "qmj"),
  excess = TRUE, label = "AQR global"
)

themes <- c("value", "momentum", "quality", "low_risk", "size")
jw <- es_lag_returns(weekday(x$jkp_world), "mktrf")
jw$rf <- es_rf_from_yield(x$dtb3, yield = "value", percent = TRUE, dates = jw$date)$rf
d_themes <- es_data(usd, ev,
  market_data = jw, rf = "rf", event_window = c(-4, 3), quiet = TRUE,
  factors = stats::setNames(c("mktrf", "mktrf_lag1", themes), c("mktrf", "mktrf_lag1", themes))
)
jkp6 <- es_linear_model("jkp6",
  regressors = c("mktrf", "mktrf_lag1", themes), excess = TRUE, label = "JKP world themes"
)

fits <- list(
  "Home index (local currency)" = fit_local,
  "JKP home market (USD)" = es_fit(d_jkp, "market"),
  "World market model" = es_fit(d_world, es_model_world(extra = "world_lag1")),
  "French developed FF5 (USD)" = es_fit(d_ff, "ff5"),
  "AQR global (USD)" = es_fit(d_aqr, aqr6),
  "JKP world themes (USD)" = es_fit(d_themes, jkp6)
)
cmp <- es_compare(fits, test = c("t", "kp"), windows = list(c(0, 0), c(-1, 1), c(-4, -2)))
es_table(cmp)
#>  Model                       Window  N  CAAR (%) Median (%) % positive t       
#>  Home index (local currency) (0,0)   23 -2.123   -1.739     21.7       -3.96***
#>  Home index (local currency) (-1,1)  23 -2.538   -2.613     17.4       -4.14***
#>  Home index (local currency) (-4,-2) 23 0.980    0.342      52.2       1.12    
#>  JKP home market (USD)       (0,0)   23 -2.292   -1.992     21.7       -4.16***
#>  JKP home market (USD)       (-1,1)  23 -3.164   -3.177     17.4       -5.07***
#>  JKP home market (USD)       (-4,-2) 23 1.017    0.475      52.2       1.13    
#>  World market model          (0,0)   23 -2.204   -1.809     21.7       -4.07***
#>  World market model          (-1,1)  23 -2.787   -3.090     17.4       -4.40***
#>  World market model          (-4,-2) 23 1.155    0.276      52.2       1.31    
#>  French developed FF5 (USD)  (0,0)   23 -2.942   -2.866     17.4       -4.81***
#>  French developed FF5 (USD)  (-1,1)  23 -5.316   -6.596     17.4       -5.41***
#>  French developed FF5 (USD)  (-4,-2) 23 1.470    1.643      78.3       1.43    
#>  AQR global (USD)            (0,0)   23 -2.024   -1.849     26.1       -3.36***
#>  AQR global (USD)            (-1,1)  23 -2.373   -3.173     21.7       -3.04***
#>  AQR global (USD)            (-4,-2) 23 0.703    -0.523     47.8       0.63    
#>  JKP world themes (USD)      (0,0)   23 -2.041   -2.220     26.1       -3.23***
#>  JKP world themes (USD)      (-1,1)  23 -2.796   -3.839     21.7       -3.30***
#>  JKP world themes (USD)      (-4,-2) 23 0.273    -0.833     43.5       0.23    
#>  KP t   
#>  -1.87* 
#>  -2.05* 
#>  0.54   
#>  -2.04* 
#>  -2.57**
#>  0.56   
#>  -1.96* 
#>  -2.19**
#>  0.65   
#>  -2.16**
#>  -2.71**
#>  0.77   
#>  -1.47  
#>  -1.48  
#>  0.36   
#>  -1.43  
#>  -1.59  
#>  0.11   
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

The chart keeps the Kolari-Pynnonen rows, so filled points are the
estimates that remain significant at 5% once the shared date is allowed
for:

``` r

cmp_kp <- cmp
cmp_kp$results <- cmp$results[cmp$results$test == "kp", ]
autoplot(cmp_kp) +
  scale_y_continuous(labels = scales::label_percent()) +
  scale_colour_manual(
    values = setNames(c("#1d5f99", "#5b8fc7", "#9e2a2b", "#d08c60", "#6b8e23", "grey45"), names(fits)),
    breaks = names(fits)
  ) +
  labs(
    x = "Window (trading days relative to 27 March 2025)", colour = NULL, shape = "Kolari-Pynnonen",
    title = "CAAR of 23 automakers by benchmark and window"
  )
```

**CAAR of 23 automakers by benchmark and window**  

[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
warns that seven Japanese returns of 25 December 2024, a trading day in
Tokyo, have no factor data once the filled holiday is dropped. They fall
in the estimation window and only shorten it by a day.

Over (-1, +1) the benchmarks put the average loss between 2.4 and 5.3
percent, and none finds anything in the days before. With the naive t
test every benchmark rejects at the 1% level. The Kolari-Pynnonen
statistic is about half as large, and with it 4 of the six benchmarks
reject at 10%. The two richest global factor models, AQR’s and JKP’s, do
not.

The benchmarks agree on what the carmakers earned and disagree on what
they should have earned. Over the three days, in percent:

``` r

three_days <- function(fit) {
  a <- es_ar(fit)
  a <- a[a$event_time >= -1 & a$event_time <= 1, ]
  100 * c(return = mean(tapply(a$ret, a$firm, sum)), expected = mean(tapply(a$expected, a$firm, sum)))
}
expected <- t(sapply(fits, three_days))
round(expected, 2)
#>                             return expected
#> Home index (local currency)  -5.35    -2.81
#> JKP home market (USD)        -5.39    -2.23
#> World market model           -5.35    -2.57
#> French developed FF5 (USD)   -5.39    -0.08
#> AQR global (USD)             -5.39    -3.02
#> JKP world themes (USD)       -5.39    -2.60
```

``` r

ex <- data.frame(
  benchmark = factor(rownames(expected), rev(rownames(expected))),
  what = rep(c("Return", "Expected return"), each = nrow(expected)),
  value = c(expected[, "return"], expected[, "expected"])
)
ggplot(ex, aes(value, benchmark, fill = what)) +
  geom_vline(xintercept = 0, colour = "grey40") +
  geom_col(position = position_dodge(width = 0.7), width = 0.65) +
  scale_fill_manual(
    values = c(Return = "#1d5f99", "Expected return" = "grey65"), breaks = c("Return", "Expected return")
  ) +
  labs(x = "Average over days -1 to +1 (%)", y = NULL, fill = NULL, title = "Return and expected return by benchmark") +
  theme(legend.position = "bottom")
```

**Return and expected return by benchmark**  

The return column is the same up to currency. In the expected column,
five benchmarks expected a fall, because markets fell those days in
every region. The developed-market five-factor model expected about
nothing. Its average loadings, and the factors’ returns over the three
days, show why:

``` r

ff5 <- fits[["French developed FF5 (USD)"]]$params
b <- colMeans(ff5[c("beta_mktrf", "beta_smb", "beta_hml", "beta_rmw", "beta_cma")])
days3 <- ff$date >= as.Date("2025-03-26") & ff$date <= as.Date("2025-03-28")
f3 <- colSums(ff[days3, c("mktrf", "smb", "hml", "rmw", "cma")])
round(rbind(loading = b, "factor return (%)" = 100 * f3, "contribution (%)" = 100 * b * f3), 2)
#>                   beta_mktrf beta_smb beta_hml beta_rmw beta_cma
#> loading                 1.22     1.37     0.36     1.23     0.05
#> factor return (%)      -2.81     1.27     1.48     0.85     0.94
#> contribution (%)       -3.44     1.74     0.53     1.04     0.05
```

The fall of the market is offset by large loadings on size and
profitability, odd for the world’s biggest carmakers, on days when small
and profitable stocks rose. Loadings like these partly come from fitting
the dollar returns of Asian and European stocks to factors that mostly
trade in US hours. The regional factors below avoid that.

All benchmarks share one more limit. Carmakers and their suppliers are
part of every market benchmark, most of all the Nikkei 225 and the DAX,
so a market that fell on the news takes some of the effect with it.

The regional French factors are a seventh benchmark. They need one
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
per region, since each region has its own factors. Korea is an emerging
market in the library, whose factors are monthly only, so Korean firms
use the developed factors. The regional files trip the filled-holiday
check of
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
on a few dates outside the event window (holidays in one of a region’s
markets, and days whose rounded market return is zero), so the loop
silences it:

``` r

region_of <- c(
  Japan = "japan", Korea = "developed", China = "asia_pacific_ex_japan",
  Europe = "europe", "North America" = "north_america"
)
regional <- suppressWarnings(do.call(rbind, lapply(names(region_of), function(r) {
  f <- x$french[[region_of[[r]]]]
  d <- es_data(usd, ev[ev$region == r, ],
    market_data = f, market = "market", rf = "rf",
    factors = c(mktrf = "mktrf", ff_roles), event_window = c(-4, 3), quiet = TRUE
  )
  es_car(es_fit(d, "ff5", quiet = TRUE), c(-1, 1))
})))
round(100 * tapply(regional$car, regional$region, mean), 2)
#>         China        Europe         Japan         Korea North America 
#>         -0.54         -4.08         -2.62         -6.45         -3.80
round(100 * mean(regional$car), 2)
#> [1] -3.48
```

Regional factors put the average loss at 3.5 percent. Korea, the one
region benchmarked on developed-market factors, shows the largest loss.

### 7.4 Who lost

``` r

by_region <- es_split(fit_local, by = "region", test = c("t", "kp"), window = c(-1, 1))
by_region$results[c("group", "n", "estimate", "test", "statistic")]
#> # A tibble: 10 × 5
#>    group             n estimate test  statistic
#>    <chr>         <int>    <dbl> <chr>     <dbl>
#>  1 China             2   0.0159 t         0.698
#>  2 China             2   0.0159 kp        0.498
#>  3 Europe            8  -0.0279 t        -3.04 
#>  4 Europe            8  -0.0279 kp       -1.56 
#>  5 Japan             7  -0.0264 t        -2.74 
#>  6 Japan             7  -0.0264 kp       -1.08 
#>  7 Korea             2  -0.0383 t        -5.34 
#>  8 Korea             2  -0.0383 kp       -3.72 
#>  9 North America     4  -0.0327 t        -1.57 
#> 10 North America     4  -0.0327 kp       -1.24
```

Japanese, Korean, European and North American makers lost between 2.6
and 3.8 percent against their home markets. The two Chinese makers, with
almost no US sales, gained 1.6 percent. With two firms in some groups
the differences cannot be tested with any power, so read the point
estimates.

``` r

car <- es_car(fit_local, c(-1, 1)) # carries the event columns, name and region among them
car$name <- stats::reorder(car$name, car$car)
ggplot(car, aes(100 * car, name, fill = region)) +
  geom_col() +
  geom_vline(xintercept = 0, colour = "grey40") +
  scale_fill_manual(values = c(
    Japan = "#1d5f99", Korea = "#5b8fc7", Europe = "#9e2a2b", "North America" = "#d08c60",
    China = "#6b8e23"
  )) +
  labs(
    x = "CAR(-1, +1) against the home index (%)", y = NULL, fill = NULL,
    title = "Automakers around the US auto tariff, 27 March 2025"
  )
```

**Automakers around the US auto tariff, 27 March 2025**  

The path by region shows what the three-day window leaves out. Korean
and North American makers rose in the days before the announcement, and
every region except China fell between day -1 and day 0:

``` r

ar <- es_ar(fit_local) # keeps each event's region
path <- aggregate(ar ~ region + event_time, ar[ar$window == "event", ], mean)
path <- path[order(path$region, path$event_time), ]
path$caar <- ave(path$ar, path$region, FUN = cumsum)
ggplot(path, aes(event_time, 100 * caar, colour = region)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(xintercept = -0.5, linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  geom_point() +
  scale_colour_manual(values = c(
    Japan = "#1d5f99", Korea = "#5b8fc7", Europe = "#9e2a2b", "North America" = "#d08c60",
    China = "#6b8e23"
  )) +
  labs(x = "Trading day relative to 27 March 2025", y = "CAAR from day -4 (%)", colour = NULL)
```

## 8. Why some carmakers lost more

A tariff on imported cars taxes the cars a firm sells in the US and
builds elsewhere, so a firm’s loss should grow with that exposure. The
sample has no data on where each firm builds and sells its cars. It does
have a measure taken before the event: how each firm reacted to earlier
news of US tariffs on goods that carmakers ship to the US. Two days in
the timeline qualify, and we chose them before looking at the results.
On the evening of 25 November 2024, after the New York close, Donald
Trump said he would put a 25% tariff on all imports from Mexico and
Canada on his first day in office. On Saturday 1 February 2025 the US
ordered those tariffs, with 10% on imports from China. In each case the
next session, 26 November and 3 February, was the first in which every
market of the sample could price the news. If one exposure was priced on
these days and on 27 March, firms that lost more on them should lose
more after the auto tariff. As a falsification we chose 5 August 2024, a
large global sell-off with nothing to do with tariffs, on which the
Nikkei 225 fell 12.4%.

### 8.1 Earlier tariff news

As in the other case studies, `es_ar(estimation = TRUE)` gives every
firm’s abnormal return on every day of the estimation window, from the
same market model on the home index. For each day on which at least 18
of the 23 firms traded, we regress the three-day CAR of the auto tariff
on that day’s abnormal returns and rank the days by the t statistic of
the slope:

``` r

k3 <- es_car(fit_local, c(-1, 1))
pre_ar <- es_ar(fit_local, estimation = TRUE)
pre_ar <- pre_ar[pre_ar$window == "estimation", ]
rehearsal <- do.call(rbind, lapply(split(pre_ar, pre_ar$date), function(g) {
  ar <- g$ar[match(k3$event_id, g$event_id)]
  if (sum(!is.na(ar)) < 18) {
    return(NULL)
  }
  s <- summary(lm(k3$car ~ ar))$coefficients
  data.frame(date = g$date[1], firms = sum(!is.na(ar)), slope = s[2, 1], t = s[2, 3])
}))
rehearsal$rank <- rank(-abs(rehearsal$t))
picked <- as.Date(c("2024-11-26", "2025-02-03", "2024-08-05"))
looked <- as.Date(c("2024-11-06", "2024-11-27", "2025-02-04", "2025-03-04", "2025-03-05", "2025-03-06"))
rehearsal[rehearsal$date %in% c(picked, looked), ]
#>                  date firms       slope          t rank
#> 2024-08-05 2024-08-05    22  0.41487253  1.1647534   85
#> 2024-11-06 2024-11-06    23  0.20977675  1.4126746   60
#> 2024-11-26 2024-11-26    23  0.38335407  1.6038216   48
#> 2024-11-27 2024-11-27    23 -0.21272210 -0.5858332  145
#> 2025-02-03 2025-02-03    23  0.77888792  3.1213535    8
#> 2025-02-04 2025-02-04    23  0.03168877  0.1919805  198
#> 2025-03-04 2025-03-04    23 -0.29000808 -0.8533748  112
#> 2025-03-05 2025-03-05    23 -0.62889321 -2.6002923   16
#> 2025-03-06 2025-03-06    23 -0.51285490 -1.2382285   73
```

Of 226 days, 3 February ranks 8 (t = 3.1), with the positive slope that
one exposure implies. 26 November has the same sign but ranks only 48 (t
= 1.6). The falsification day, 5 August, ranks 85. As in the UK case,
the t statistics are not tests, since many ordinary days have large
ones. The rank is. A day chosen in advance that ranks 8 of 226 has a
placebo p-value of about 0.035, and with two days chosen, the chance
that one of them ranks this high by luck is about twice that.

We also looked at six other days, shown in the table: the US election of
November 2024, the sessions after the two news days, and 4 to 6 March
2025, when the tariffs on Canada and Mexico took effect and cars from
North America were exempted for a month. The highest of them, 5 March,
ranks 16 with a negative slope, but the exemption came during New York
hours, after the Asian markets had closed, so their returns of 5 March
predate it.

``` r

ggplot(k3, aes(100 * ar_0203, 100 * car, colour = region)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_smooth(aes(group = 1), method = "lm", formula = y ~ x, se = FALSE, colour = "grey60", linewidth = 0.6) +
  geom_point(size = 2) +
  geom_text(aes(label = name), size = 2.8, vjust = -0.7, show.legend = FALSE) +
  scale_colour_manual(values = c(
    Japan = "#1d5f99", Korea = "#5b8fc7", Europe = "#9e2a2b", "North America" = "#d08c60",
    China = "#6b8e23"
  )) +
  labs(
    x = "Abnormal return on 3 February 2025 (%)", y = "CAR(-1, +1) of the auto tariff (%)", colour = NULL,
    title = "Losers of the February tariff orders lost again in March"
  )
```

**Losers of the February tariff orders lost again in March**  

### 8.2 How much the February reaction explains

As a regressor, the abnormal return of 3 February explains 32% of the
variation in the three-day CAR across firms. A firm that lost one
percent more than its beta predicted on 3 February lost about 0.78
percent more after the auto tariff. The standard error of that slope
treats firms on one date as independent. A test that does not compares
the slope with the same regression of raw returns on the February
reaction in each of 199 earlier three-day windows (Cohn, Johnson, Liu
and Wardlaw 2026):

``` r

exposure <- data.frame(firm = k3$firm, ar_0203 = k3$ar_0203)
cd_feb <- es_cross_section_days(x$returns, ret ~ ar_0203,
  event_date = "2025-03-27", data = exposure, window = c(-1, 1)
)
cd_feb
#> <es_cross_section_days> ret on 2025-03-27, window (-1,1), 23 firms; OLS against 199 placebo windows
#>  term        effect   event    placebo_mean t     p_t   p_placebo sig
#>  (Intercept) -0.03728 -0.03516 0.00212      -1.56 0.120 0.095     *  
#>  ar_0203     1.12597  1.20276  0.07679      2.35  0.020 0.030     ** 
#>   95% intervals and p_placebo from the placebo slopes; t uses their standard deviation
```

Net of the placebo mean the slope is 1.13, and 5 of the 199 placebo
windows were as far from their mean (placebo p = 0.030). The placebo
windows include the three that contain 3 February itself, whose slopes
are large by construction, so the test is if anything conservative. The
slope is larger than in abnormal returns, since raw returns also carry
each home market’s move.

The February reaction also accounts for part of the Chinese makers’
gain. Alone, a dummy for China says the two Chinese makers did 4.5
points better than the rest. Next to the February reaction it falls to
2.2 points, so their February moves account for about 52% of the gap.
Hong Kong reopened on 3 February after the Lunar New Year holiday, so
the Chinese makers’ returns that day also carry the news of the days it
was closed, which makes their February measure noisier than the others’.
The mechanism is exposure to US tariffs on cars built outside the US for
American buyers, which the market priced the same way in February and in
March. A study with firm data should measure it directly, from each
maker’s US sales by plant of origin. Without them, a firm’s reaction to
an earlier tariff shock is a free measure taken before the event.

## 9. Every check at once

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
reruns the result of Section 7.2, the market-model CAAR over (-1, +1) of
all 23 carmakers against their home indices with the Kolari-Pynnonen
test, under every standard alternative:

``` r

rob <- es_robustness(d_local,
  model = "market", test = "kp", window = c(-1, 1), n_sims = 100, seed = 1, quiet = TRUE
)
rob
#> <es_robustness> baseline CAAR(-1,1) = -0.0254 (market, kp test, p = 0.052), 23 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      7     7/7       5/7        
#>  models     4     4/4       3/4        
#>  windows    3     3/3       0/3        
#>  estimation 9     9/9       3/9        
#>  bootstrap  1     1/1       1/1        
#>  placebo    7     7/7       0/7        
#>   Diagnostics flag `correlation`, `sample_size`, `event_dates`. Tests robust to them: `crude`, `kp`, `grank`, `dutta`, `kp_overlap`, `sq`, `pooled`, `fama_macbeth`
#>   Minimum detectable CAR(-1,1): 0.0180 (power 80%, alpha 0.05)
#>   Skipped bootstrap: the wild bootstrap by date needs at least 5 event dates, and the sample has 1.
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

``` r

autoplot(rob)
```

**Specification curve**  
Dashed line: baseline estimate

All 31 specifications find a loss. Whether it is significant at 5%
depends on the same thing as in Section 7.2. The t, Patell, BMP and
generalized sign tests, which treat the 23 firms as independent, reject
with p-values of at most 0.0026. The Kolari-Pynnonen baseline sits at p
= 0.052, none of the shorter windows gets below 5%, and 3 of the 9
estimation windows do. The bootstrap-t resamples firms as if they were
independent, so like the t test it rejects (p = 0.003). The wild
bootstrap by date is skipped because the whole sample has one event
date, and one cluster cannot be resampled.

The placebo speaks to the single date directly. Every pseudo-event moves
all 23 firms to the same date, so the placebo samples include days on
which the whole industry fell together. Against them the t statistic of
-4.14 has an empirical p-value of 0.089, and none of the 7 tests stays
below 5%. The diagnostics flag the residual correlation, the small
sample and the single event date. The data in local currency have no
risk-free rate or factors, so the model check compares only the 4 models
that need the market alone. The factor models are those of Section 7.3.

## 10. What the evidence says

Carmakers lost on the US auto tariff. Over (-1, +1) the average maker
lost 2.5% against its home index, and between 2.4 and 5.3 percent across
the six benchmarks. Every specification finds a loss, but its
significance is marginal once the shared date is allowed for. The
Kolari-Pynnonen baseline gives p = 0.052, and against placebo dates the
t test gives p = 0.089.

Who lost follows exposure to US tariffs. A firm’s abnormal return on 3
February 2025 ranks 8 of 226 days at predicting its March loss and
explains 32% of the variation across firms, and the slope passes a
placebo test (p = 0.030). The falsification day, the global sell-off of
5 August, ranks 85, so sensitivity to a broad sell-off does not explain
who lost. The February reaction also accounts for about 52% of the
Chinese makers’ gain. The verdict is suggestive. The other day chosen in
advance ranks only 48, and with two days chosen the chance that one
ranks this high by luck about doubles.

One event date makes the 23 firms a single cluster. Carmakers are part
of every market benchmark, most of all the Nikkei 225 and the DAX, so
the benchmark absorbs some of the effect. Part of the news may have
reached New York on 26 March. The February reaction is a proxy for where
each firm builds and sells, and for the Chinese makers it also carries
the days Hong Kong was closed. With two firms in some regions, regional
gaps cannot be tested.

Each maker’s US sales by plant of origin would measure the exposure
directly. A benchmark without carmakers would show how much of the loss
the home indices absorb, and more makers per region would let the
regional gaps be tested.

## 11. Notes for your own study

- **Licences.** The JKP data are licensed CC BY-NC 4.0, so cite Jensen,
  Kelly and Pedersen (2023) and use them for non-commercial work. AQR
  and the French library ask for citation of the papers that define the
  factors.
- **Currency.** Use local returns with local indices when the question
  is about the firm, and dollar returns with dollar factors when it is
  about a dollar investor or when the model needs global factors. Do not
  mix a dollar factor with a local return.
- **Calendars.** A common calendar puts local holidays inside event
  windows. `market_by` gives each event its own exchange’s calendar, and
  [`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
  flags filled-in holidays.
- **Mechanism.** Firm data on exposure, such as US sales by plant of
  origin, are rarely free. A firm’s reaction to an earlier shock of the
  same kind, on a day the news timeline names in advance, is a free
  measure taken before the event. Rank that day among all pre-event
  days, and test the slope against placebo windows with
  [`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md).
- **Caching.** `cache = es_cache_dir()` keeps every download, so the 30
  MB AQR files and the French and JKP files are fetched once.

## References

Asness, C., & Frazzini, A. (2013). The devil in HML’s details. *Journal
of Portfolio Management*, 39(4), 49-68.

Asness, C. S., Frazzini, A., & Pedersen, L. H. (2019). Quality minus
junk. *Review of Accounting Studies*, 24(1), 34-112.

Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Campbell, C. J., Cowan, A. R., & Salotti, V. (2010). Multi-country
event-study methods. *Journal of Banking and Finance*, 34(12),
3078-3090.

Chen, A. Y., & Zimmermann, T. (2022). Open source cross-sectional asset
pricing. *Critical Finance Review*, 11(2), 207-264.

Cohn, J. B., Johnson, T. L., Liu, Z., & Wardlaw, M. I. (2026). Past is
prologue: Inference from the cross section of returns around an event.
*Journal of Financial Economics*, 180, 104278.
<https://doi.org/10.1016/j.jfineco.2026.104278>

Dimson, E. (1979). Risk measurement when shares are subject to
infrequent trading. *Journal of Financial Economics*, 7(2), 197-226.

Fama, E. F., & French, K. R. (2012). Size, value, and momentum in
international stock returns. *Journal of Financial Economics*, 105(3),
457-472.

Fama, E. F., & French, K. R. (2017). International tests of a
five-factor asset pricing model. *Journal of Financial Economics*,
123(3), 441-463.

Frazzini, A., & Pedersen, L. H. (2014). Betting against beta. *Journal
of Financial Economics*, 111(1), 1-25.

Hou, K., Xue, C., & Zhang, L. (2015). Digesting anomalies: An investment
approach. *Review of Financial Studies*, 28(3), 650-705.

Jensen, T. I., Kelly, B., & Pedersen, L. H. (2023). Is there a
replication crisis in finance? *Journal of Finance*, 78(5), 2465-2518.

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025.

Park, N. K. (2004). A guide to using event study methods in
multi-country settings. *Strategic Management Journal*, 25(7), 655-668.
