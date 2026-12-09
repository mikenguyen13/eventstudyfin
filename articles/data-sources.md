# Free stock market data for event studies, country by country

**Abstract.** Most event studies need three things: daily prices of the
stocks, a market index for the same days, and the dates of the events.
eventstudyfin gets all three free. Yahoo Finance prices stocks on 48
exchanges in 42 countries, and the package adds each exchange’s ticker
format and index for you. Where Yahoo has no index, as for 15 of these
exchanges, the index can come from any other source, such as the
exchange itself. Stock prices can come from any R package or web API.
For U.S. firms, SEC EDGAR gives the date and minute of every earnings
release and other Form 8-K events. This article lists the sources market
by market, with code that was run on 8 December 2026, two worked
examples on real data, and the way to run all of it from an AI assistant
over MCP. In the first example, Polish bank stocks beat the WIG20 by
3.6% on the day after the 2023 election. In the second, dating U.S.
earnings releases by their filing date instead of their acceptance time
moves most of the price reaction to day +1.

## 1. Yahoo Finance: the default

[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)
downloads adjusted daily closes with the quantmod package and needs no
account. Give it the exchange and it adds the Yahoo suffix to local
codes and picks the exchange’s index as the market:

``` r

library(eventstudyfin)
ev <- data.frame(firm = c("7203", "6758"), event_date = as.Date(c("2024-05-08", "2024-05-14")))
d <- es_data(events = ev, source = es_source_yahoo(exchange = "XTKS", cache = es_cache_dir()))
es_test(es_fit(d))
```

Here `7203` becomes `7203.T` and the market is the Nikkei 225. The
[exchanges
article](https://mikenguyen13.github.io/eventstudyfin/articles/exchanges.md)
shows every exchange on a world map, with its suffix, index, hours and
price limits.

Yahoo is fine for teaching, first drafts and quick checks. It is not a
research database: delisted firms are missing, so samples lean toward
survivors, prices have occasional gaps and errors, and Yahoo’s terms
limit automated use. For a paper, take the prices from a research
database (section 4).

## 2. When Yahoo has no index, take it from anywhere

[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)
and the general
[`es_source_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_prices.md)
accept the market index as a Yahoo ticker, as a data frame of index
levels with `date` and `close`, or as a function `(from, to)` that
downloads them. The stocks and the index then need not come from the
same place. Yahoo has no index for these exchanges, and no stock prices
either where the suffix is missing:

| MIC | Exchange | Country | Index | Yahoo suffix | Free daily index history |
|:---|:---|:---|:---|:---|:---|
| XDFM | Dubai Financial Market | AE | DFM General Index (DFMGI) | .AE | CNBC (`.DFMGI`) |
| XBUE | Bolsas y Mercados Argentinos | AR | S&P Merval | .BA | None found |
| XDHA | Dhaka Stock Exchange | BD | DSEX | NA | Not checked |
| XSGO | Santiago Stock Exchange (Bolsa de Comercio de Santiago) | CL | MSCI IPSA | .SN | FINDIC (`ipsa`), back to 2000 |
| XCAI | Egyptian Exchange | EG | EGX 30 | .CA | CNBC (`.EGX30`) |
| XCOL | Colombo Stock Exchange | LK | S&P Sri Lanka 20 | NA | Banco de la Republica (series 2500), or CNBC (`.COLCAP`) |
| XNSA | Nigerian Exchange (NGX) | NG | NGX All-Share Index | NA | CNBC (`.NGSEINDEX`) |
| XPHS | Philippine Stock Exchange | PH | PSEi | NA | CNBC (`.PSI`) |
| XKAR | Pakistan Stock Exchange | PK | KSE-100 | NA | None found |
| XWAR | Warsaw Stock Exchange (GPW) | PL | WIG20 | .WA | GPW Benchmark (`PL9999999987` is WIG20) |
| XSAU | Saudi Stock Exchange (Tadawul) | SA | Tadawul All Share Index (TASI) | .SR | CNBC (`.TASI`) |
| XBKK | Stock Exchange of Thailand | TH | SET Index | .BK | CNBC (`.SETI`) |
| HSTC | Hanoi Stock Exchange | VN | HNX-Index | NA | VNDirect (`HNX`) |
| XHNX | Unlisted Public Company Market (UPCoM) | VN | UPCoM-Index | NA | VNDirect (`UPCOM`) |
| XSTC | Ho Chi Minh City Stock Exchange | VN | VN-Index | .VN | VNDirect (`VNINDEX`), back to about 2017 |

The FINDIC, GPW Benchmark and VNDirect sources answered with full daily
histories when this was written, and the functions below use them. The
CNBC chart service is undocumented, gives only about two years of daily
data and has no stated licence, so the package does not build it in. For
the Merval (Argentina) and the KSE-100 (Pakistan) we found no free
source that a program can read.

``` r

# Vietnam: VN-Index, HNX-Index or UPCoM-Index from VNDirect
vn_index <- function(code = "VNINDEX") {
  function(from, to) {
    url <- sprintf(paste0(
      "https://api-finfo.vndirect.com.vn/v4/vnmarket_prices?sort=date&size=9999",
      "&q=code:%s~date:gte:%s~date:lte:%s"
    ), code, from, to)
    x <- jsonlite::fromJSON(url)$data
    data.frame(date = as.Date(x$date), close = x$close)
  }
}

# Chile: IPSA from FINDIC, one request per year
ipsa <- function(from, to) {
  years <- seq(as.integer(format(from, "%Y")), as.integer(format(to, "%Y")))
  x <- do.call(rbind, lapply(years, function(y) {
    jsonlite::fromJSON(sprintf("https://findic.cl/api/ipsa/%d", y))$serie
  }))
  data.frame(date = as.Date(x$fecha), close = x$valor)
}

# Poland: any GPW index by ISIN from GPW Benchmark (WIG20 by default)
gpw_index <- function(isin = "PL9999999987") {
  function(from, to) {
    req <- sprintf('[{"isin":"%s","mode":"RANGE","from":"%s","to":"%s"}]', isin, from, to)
    x <- jsonlite::fromJSON(paste0(
      "https://gpwbenchmark.pl/chart-json.php?req=", utils::URLencode(req, reserved = TRUE)
    ))$data[[1]]
    data.frame(date = as.Date(.POSIXct(x$t, tz = "Europe/Warsaw"), tz = "Europe/Warsaw"), close = x$c)
  }
}

src_vn <- es_source_yahoo(exchange = "XSTC", market = vn_index())
src_cl <- es_source_yahoo(exchange = "XSGO", market = ipsa)
src_pl <- es_source_yahoo(exchange = "XWAR", market = gpw_index())
```

Yahoo has no suffix for the two Hanoi markets, so their stocks need
another source, such as
[`es_source_datacore()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md).
Yahoo also pads some Vietnamese holidays with a price.
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
drops those days with a warning, because the VN-Index from VNDirect
shows the market was closed.

### Worked example: Poland’s 2023 election

Poland voted on Sunday 15 October 2023, and the opposition parties won a
majority of seats. The WIG20 rose 5.3% on Monday the 16th. We price
twelve large Warsaw stocks from Yahoo against WIG20 levels from GPW
Benchmark, with the market model fitted on the year before.

``` r

x <- readRDS("data/data-sources.rds")
pl <- es_data(x$pl_returns, x$pl_events, market_data = x$pl_market, market = "market", quiet = TRUE)
es_test(es_fit(pl), window = c(0, 0), test = c("t", "bmp"))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (0,0)     12  -0.0113   -0.760    0.463 ""    Cros… car                0
#> 2 bmp   (0,0)     12  -0.0113    0.0857   0.933 ""    Boeh… car                0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```

The average stock moved with the index. The sectors did not:

``` r

ggplot(pl_car, aes(reorder(name, ar0), ar0, fill = sector)) +
  geom_col() +
  coord_flip() +
  scale_y_continuous(labels = scales::percent) +
  labs(
    title = "Abnormal return against the WIG20 on 16 October 2023",
    subtitle = "Market model, estimation window of 240 trading days",
    x = NULL, y = NULL, fill = NULL,
    caption = "Prices: Yahoo Finance. WIG20: GPW Benchmark."
  )
```

**Abnormal return against the WIG20 on 16 October 2023**  
Market model, estimation window of 240 trading days

Prices: Yahoo Finance. WIG20: GPW Benchmark.

The four banks gained 3.6% more than the index implied, led by Bank
Pekao at 6.5%. Consumer and technology stocks lost 5.6% against it, with
CD Projekt at -8.8%. The same twelve firms dominate the WIG20 itself, so
these abnormal returns measure how the reaction was spread across the
index rather than a reaction the index missed.

## 3. Other providers and R packages

[`es_source_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_prices.md)
takes any function `(symbol, from, to)` that returns `date` and
`adjusted` (or `close`). That is all an R package or a web API needs to
supply. These packages were on CRAN when we checked on 8 December 2026:

| Package | Provider | Markets | Key | Free tier |
|----|----|----|----|----|
| quantmod, yfR, yahoofinancer | Yahoo Finance | most of the world | no | unofficial, terms limit automated use |
| eodhdR2 | EODHD | 70+ exchanges, with indices | yes | 20 calls a day, one year of history |
| riingo | Tiingo | U.S. and China | yes | 1,000 calls a day, internal use only |
| alphavantagepf | Alpha Vantage | U.S. and some others | yes | 25 calls a day, last 100 days only |
| td | Twelve Data | U.S. on the free plan | yes | 800 calls a day, not for commercial use |
| fredr | FRED | U.S. indices and rates | yes | S&P series limited to ten years |
| rb3 | B3 public files | Brazil | no | official files, adjustment not stated |
| nser | NSE and BSE files | India | no | official daily files |
| Tushare | Tushare Pro | China | token | unadjusted prices on the basic tier |

Free tiers are small for event studies. A 250-day estimation window
needs more than the last 100 days that Alpha Vantage gives free, and
EODHD’s free 20 calls a day cover only a few stocks. EODHD’s paid plan,
about \$20 a month, covers most of the world with indices, dividends and
splits:

``` r

eodhdR2::set_token("YOUR_TOKEN")
eodhd <- function(exchange) {
  function(symbol, from, to) {
    x <- eodhdR2::get_prices(symbol, exchange)
    data.frame(date = x$date, adjusted = x$adjusted_close, volume = x$volume)
  }
}
src <- es_source_prices(eodhd("US"), market = "SPY", name = "eodhd")
```

`eodhdR2::get_exchanges()` lists the exchange codes. Tiingo works the
same way with
`riingo::riingo_prices(symbol, start_date = from, end_date = to)` and
its `adjClose` column.

## 4. Research databases and your own files

For published work, use data with delisted firms and checked prices:
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md)
reads CRSP through WRDS with delisting returns,
[`es_source_datacore()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md)
reads Vietnamese markets from DataCore, and
[`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md)
or
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)
read any vendor’s price and event tables saved as CSV, Parquet or Excel.
Factors for any country come from
[`es_jkp_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_jkp_factors.md),
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md)
and
[`es_aqr_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aqr_factors.md).

## 5. Event dates from SEC EDGAR

[`es_edgar_filings()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_edgar_filings.md)
reads the SEC’s free EDGAR API and returns one row per Form 8-K item.
Item 2.02 is the earnings release, 5.02 a change of officers, 1.01 a
material agreement. EDGAR needs no key, but the SEC asks each program to
give a name and email, which you set once:

``` r

Sys.setenv(EDGAR_USER_AGENT = "Jane Doe jane.doe@university.edu") # or in ~/.Renviron
firms <- c("AAPL", "MSFT", "NVDA", "AMZN", "GOOGL", "META", "JPM", "34088", "JNJ", "WMT")
ev <- es_edgar_filings(firms, items = "2.02", from = as.Date("2023-01-01"), to = as.Date("2025-12-31"))
```

The SEC maps today’s tickers only. The ticker `XOM` passed to Exxon
Mobil’s new holding company in 2026, so its earlier filings are found
under the old CIK, `34088`. Our ten firms filed 123 earnings releases
from 2023 to 2025, each at a fixed time of day:

``` r

e <- x$edgar
at <- format(e$accepted, "%H:%M")
e$when <- ifelse(at >= "16:00", "After the close", ifelse(at < "09:30", "Before the open", "During trading"))
table(e$firm, e$when)
#>        
#>         After the close Before the open
#>   AAPL               12               0
#>   AMZN               12               0
#>   GOOGL              13               0
#>   JNJ                 0              14
#>   JPM                 0              12
#>   META               12               0
#>   MSFT               12               0
#>   NVDA               12               0
#>   WMT                 0              12
#>   XOM                 0              12
```

The minute matters. The technology firms release after the close, at
about 4:30 p.m. in New York, so the market reacts the next day.
[`es_edgar_filings()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_edgar_filings.md)
sets `event_date` to the first trading day after acceptance. Day 0 taken
from the filing date instead would come a day early for every
after-close release:

``` r

dated <- function(day0) {
  ev <- data.frame(firm = e$firm, event_date = day0, when = e$when)
  d <- es_data(x$us_returns, ev, market_data = x$us_market, market = "market", quiet = TRUE)
  es_ar(es_fit(d))
}
ar_event <- dated(e$event_date)
ar_filed <- dated(e$file_date)
mean_abs <- function(a, day, when = NULL) {
  keep <- a$event_time == day & (is.null(when) | a$when %in% when)
  mean(abs(a$ar[keep]))
}
days <- -3:3
avg <- rbind(
  data.frame(day = days, dating = "Event date from the acceptance time", ar = vapply(days, mean_abs, 1, a = ar_event)),
  data.frame(day = days, dating = "Filing date", ar = vapply(days, mean_abs, 1, a = ar_filed))
)
ggplot(avg, aes(day, ar, colour = dating)) +
  geom_line() +
  geom_point() +
  scale_y_continuous(labels = scales::percent) +
  labs(
    title = "Mean absolute abnormal return around earnings releases",
    subtitle = "Ten large U.S. firms, 2023 to 2025, market model against the S&P 500",
    x = "Trading day relative to day 0", y = NULL, colour = NULL,
    caption = "Event dates: SEC EDGAR, Form 8-K Item 2.02. Prices: Yahoo Finance."
  ) +
  theme(legend.position = "bottom")
```

**Mean absolute abnormal return around earnings releases**  
Ten large U.S. firms, 2023 to 2025, market model against the S&P 500

Event dates: SEC EDGAR, Form 8-K Item 2.02. Prices: Yahoo Finance.

Dated by acceptance time, the mean absolute abnormal return on day 0 is
4.1%, against about 0.9% the day before. Dated by filing date, the
after-close releases show only 1.1% on day 0 and 5.2% on day +1. A test
window of `c(0, 0)` would then miss the news.

## 6. AI assistants and MCP

The Model Context Protocol (MCP) lets an AI assistant call tools. The
package serves its own:
[`es_mcp_server()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tools.md)
lets Claude, ChatGPT, Copilot, Cursor or any other MCP client run event
studies, read exchange profiles and pull EDGAR filings through R. It
needs the mcptools and ellmer packages. For Claude Code:

``` bash
claude mcp add eventstudyfin -- Rscript -e "eventstudyfin::es_mcp_server()"
```

For Claude Desktop and other clients configured with an `mcpServers`
file:

``` json
{"mcpServers": {"eventstudyfin": {
  "command": "Rscript", "args": ["-e", "eventstudyfin::es_mcp_server()"]}}}
```

Then ask, for example, “Did Toyota’s stock react to its results on 8 May
2024?” The assistant calls the `es_event_study` tool, which downloads
the prices, fits the market model and returns the tests as JSON. Inside
R,
[`es_tools()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tools.md)
gives the same tools to an ellmer chat:

``` r

chat <- ellmer::chat_anthropic()
chat$register_tools(es_tools())
chat$chat("Run an event study of NVIDIA's earnings releases in 2024, dated from EDGAR.")
```

Market-data vendors run MCP servers of their own. An assistant can fetch
prices with one of them and pass them to the `es_event_study_prices`
tool, which takes prices, the index and the events as CSV text:

| MCP server | Maintainer | Free tier | Markets |
|----|----|----|----|
| EODHD | official | 20 calls a day, one year | global |
| Alpha Vantage | official | 25 calls a day, last 100 days | U.S. and some others |
| Massive (formerly Polygon) | official | 5 calls a minute, two years | U.S. |
| Twelve Data | official | 800 calls a day | U.S. on the free plan |
| Financial Modeling Prep | official | about 250 calls a day (not confirmed on its pricing page) | mostly U.S. |
| Yahoo Finance | community | no key | global |
| SEC EDGAR, FRED | community | no key, or a free FRED key | U.S. |

R can also be the client.
[`mcptools::mcp_tools()`](https://posit-dev.github.io/mcptools/reference/client.html)
connects to the servers listed in a configuration file and returns their
tools as R functions, so a vendor’s MCP tool can be wrapped as the `get`
of
[`es_source_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_prices.md).
What a tool returns differs by server, so check its output before you
wrap it.

## 7. Licences and limits

Every free tier we read is for personal or internal use, and none allows
you to redistribute the data. Yahoo’s terms also restrict automated
collection. Read the terms of the source you use before you share data
from it. The package on CRAN contains none of these data. Each user
downloads with their own access, and cached copies stay on their
computer
([`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md)).
The case studies on this site keep the returns they use in the GitHub
repository so the pages can be rebuilt, with the script that downloads
them in `data-raw/`.
