# Stock exchanges for event studies: world map, trading hours, price limits and settlement

An event study counts returns in trading days, so it needs the rules of
the market where each stock trades. Four of them change results:

- **Hours and time zone** set day 0. News released after the close moves
  the event to the next session, and news from another time zone often
  lands overnight.
- **Weekends and holidays** decide which days exist. Saudi Arabia trades
  Sunday to Thursday, and markets in Muslim-majority countries close for
  several days at Eid, sometimes in the middle of an event window.
- **Daily price limits** cap the return a stock can earn in one day. A
  large reaction then spreads over several days, and a one-day window
  misses part of it.
- **Settlement** sets how many days before the record date a buyer must
  trade to receive a dividend, and so where the ex-date falls.

eventstudyfin keeps a profile of 48 exchanges, keyed by their ISO 10383
market identifier code (MIC), with a source for every rule. This page
maps and lists them, and the map and tables are built from those
profiles each time the site is built.

``` r

library(eventstudyfin)
```

## 1. World map

Each dot is an exchange the package profiles. Click one for its rules
and the case studies from its country, which have a dark ring.

The colors come from your clock, each exchange’s time zone, trading week
and continuous session, and update while the page is open. They do not
know about holidays, lunch breaks or half days, which
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
and the trading calendar of your data handle in an event study.

## 2. One exchange

[`es_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md)
takes a MIC or a common acronym and returns the profile:

``` r

hose <- es_exchange("HOSE")
hose
#> <es_exchange> XSTC (HOSE): Ho Chi Minh City Stock Exchange
#>   VN, VND, Asia/Ho_Chi_Minh, 09:15-14:45 local
#>   Settlement T+2; price limit 7%
#>   Index: VN-Index (symbols VNINDEX, VN30)
#>   Yahoo: suffix ".VN"
```

Price limits change over time, so the profile keeps their history.
[`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
uses the limit in force on each day.

``` r

hose$limits
#>          from limit board
#> 1  2000-07-20  0.05  main
#> 2  2000-08-01  0.02  main
#> 3  2001-06-13  0.07  main
#> 4  2001-10-10  0.02  main
#> 5  2002-08-01  0.03  main
#> 6  2003-01-02  0.05  main
#> 7  2008-03-27  0.01  main
#> 8  2008-04-07  0.02  main
#> 9  2008-06-19  0.03  main
#> 10 2008-08-18  0.05  main
#> 11 2013-01-15  0.07  main
```

Each rule cites where it comes from:

``` r

names(hose$sources)
#> [1] "identity"      "hours"         "settlement"    "limits"       
#> [5] "index"         "index_symbols" "yahoo"
```

## 3. All exchanges

Hours are the continuous session in local time (`tz` in the profile).
“Tiered” limits depend on the price band, board or security type, and
[`es_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md)
describes them. “None” means the exchange has no daily limit for
ordinary shares, though most have volatility auctions or circuit
breakers. The profile’s `notes` give the details.

### Asia Pacific

| Country | Exchange | MIC | Currency | Hours | Settlement | Price limit | Index | Yahoo suffix |
|:---|:---|:---|:---|:---|:---|:---|:---|:---|
| Australia | Australian Securities Exchange | XASX | AUD | 10:00 to 16:10 | T+2 | Not recorded | S&P/ASX 200 | .AX |
| Bangladesh | Dhaka Stock Exchange | XDHA | BDT | 10:00 to 14:20 | T+2 | Tiered | DSEX |  |
| China | Shanghai Stock Exchange | XSHG | CNY | 09:30 to 15:00 | T+1 | ±10% | SSE Composite Index | .SS |
| China | Shenzhen Stock Exchange | XSHE | CNY | 09:30 to 15:00 | T+1 | ±10% | SZSE Component Index | .SZ |
| Hong Kong | Hong Kong Exchanges and Clearing | XHKG | HKD | 09:30 to 16:08 | T+2 | None | Hang Seng Index | .HK |
| India | BSE Ltd | XBOM | INR | 09:15 to 15:30 | T+1 | Tiered | SENSEX | .BO |
| India | National Stock Exchange of India | XNSE | INR | 09:15 to 15:30 | T+1 | Tiered | NIFTY 50 | .NS |
| Indonesia | Indonesia Stock Exchange | XIDX | IDR | 09:00 to 16:00 | T+2 | Tiered | IDX Composite (JCI) | .JK |
| Japan | Tokyo Stock Exchange | XTKS | JPY | 09:00 to 15:30 | T+2 | Tiered | Nikkei 225 | .T |
| Malaysia | Bursa Malaysia | XKLS | MYR | 09:00 to 16:50 | T+2 | Tiered | FTSE Bursa Malaysia KLCI | .KL |
| New Zealand | NZX | XNZE | NZD | Not recorded | T+2 | Not recorded | S&P/NZX 50 | .NZ |
| Pakistan | Pakistan Stock Exchange | XKAR | PKR | 09:32 to 15:30 | T+1 | ±10% | KSE-100 |  |
| Philippines | Philippine Stock Exchange | XPHS | PHP | 09:30 to 14:50 | T+2 | Tiered | PSEi |  |
| Singapore | Singapore Exchange | XSES | SGD | 09:00 to 17:06 | T+2 | Not recorded | Straits Times Index | .SI |
| South Korea | Korea Exchange (KOSDAQ) | XKOS | KRW | 09:00 to 15:30 | T+2 | ±30% | KOSDAQ Composite Index | .KQ |
| South Korea | Korea Exchange (Stock Market) | XKRX | KRW | 09:00 to 15:30 | T+2 | ±30% | KOSPI | .KS |
| Sri Lanka | Colombo Stock Exchange | XCOL | LKR | 09:30 to 14:30 | T+2 | Tiered | S&P Sri Lanka 20 |  |
| Taiwan | Taiwan Stock Exchange | XTAI | TWD | 09:00 to 13:30 | T+2 | ±10% | TAIEX | .TW |
| Thailand | Stock Exchange of Thailand | XBKK | THB | 10:00 to 16:35 | T+2 | ±30% | SET Index | .BK |
| Vietnam | Hanoi Stock Exchange | HSTC | VND | 09:00 to 14:45 | T+2 | ±10% | HNX-Index |  |
| Vietnam | Ho Chi Minh City Stock Exchange | XSTC | VND | 09:15 to 14:45 | T+2 | ±7% | VN-Index | .VN |
| Vietnam | Unlisted Public Company Market (UPCoM) | XHNX | VND | 09:00 to 15:00 | T+2 | ±15% | UPCoM-Index |  |

### Europe

| Country | Exchange | MIC | Currency | Hours | Settlement | Price limit | Index | Yahoo suffix |
|:---|:---|:---|:---|:---|:---|:---|:---|:---|
| Denmark | Nasdaq Copenhagen | XCSE | DKK | 09:00 to 17:00 | T+2 | Not recorded | OMX Copenhagen 25 | .CO |
| Finland | Nasdaq Helsinki | XHEL | EUR | 10:00 to 18:30 | T+2 | Not recorded | OMX Helsinki 25 | .HE |
| France | Euronext Paris | XPAR | EUR | 09:00 to 17:35 | T+2 | None | CAC 40 | .PA |
| Germany | Xetra (Deutsche Boerse) | XETR | EUR | 09:00 to 17:35 | T+2 | None | DAX | .DE |
| Italy | Borsa Italiana (Euronext Milan) | XMIL | EUR | 09:00 to 17:35 | T+2 | None | FTSE MIB | .MI |
| Netherlands | Euronext Amsterdam | XAMS | EUR | 09:00 to 17:35 | T+2 | None | AEX | .AS |
| Norway | Oslo Bors (Euronext Oslo) | XOSL | NOK | 09:00 to 16:25 | T+2 | None | Oslo Bors Benchmark Index (OSEBX) | .OL |
| Poland | Warsaw Stock Exchange (GPW) | XWAR | PLN | 09:00 to 17:00 | T+2 | None | WIG20 | .WA |
| Spain | Bolsa de Madrid (BME) | XMAD | EUR | 09:00 to 17:35 | T+2 | None | IBEX 35 | .MC |
| Sweden | Nasdaq Stockholm | XSTO | SEK | 09:00 to 17:30 | T+2 | Not recorded | OMX Stockholm 30 | .ST |
| Switzerland | SIX Swiss Exchange | XSWX | CHF | 09:00 to 17:30 | T+2 | None | SMI | .SW |
| United Kingdom | London Stock Exchange | XLON | GBP | 08:00 to 16:35 | T+2 | None | FTSE 100 | .L |

### Middle East and Africa

| Country | Exchange | MIC | Currency | Hours | Settlement | Price limit | Index | Yahoo suffix |
|:---|:---|:---|:---|:---|:---|:---|:---|:---|
| Egypt | Egyptian Exchange | XCAI | EGP | 10:00 to 14:23 | T+2 | Tiered | EGX 30 | .CA |
| Israel | Tel Aviv Stock Exchange | XTAE | ILS | 10:00 to 17:24 | Not recorded | Not recorded | TA-35 | .TA |
| Nigeria | Nigerian Exchange (NGX) | XNSA | NGN | 09:30 to 16:00 | T+1 | ±10% | NGX All-Share Index |  |
| Saudi Arabia | Saudi Stock Exchange (Tadawul) | XSAU | SAR | 10:00 to 15:10 | T+2 | ±10% | Tadawul All Share Index (TASI) | .SR |
| South Africa | Johannesburg Stock Exchange | XJSE | ZAR | 09:00 to 17:00 | T+3 | Not recorded | FTSE/JSE All Share Index (J203) | .JO |
| Turkey | Borsa Istanbul | XIST | TRY | 10:00 to 18:05 | T+2 | ±10% | BIST 100 | .IS |
| United Arab Emirates | Dubai Financial Market | XDFM | AED | 10:00 to 14:55 | T+2 | Tiered | DFM General Index (DFMGI) | .AE |

### Americas

| Country | Exchange | MIC | Currency | Hours | Settlement | Price limit | Index | Yahoo suffix |
|:---|:---|:---|:---|:---|:---|:---|:---|:---|
| Argentina | Bolsas y Mercados Argentinos | XBUE | ARS | 10:30 to 18:00 | T+1 | None | S&P Merval | .BA |
| Brazil | B3 S.A. - Brasil, Bolsa, Balcao | BVMF | BRL | 10:00 to 18:00 | T+2 | None | Ibovespa | .SA |
| Canada | Toronto Stock Exchange | XTSE | CAD | 09:30 to 16:00 | T+1 | None | S&P/TSX Composite | .TO |
| Chile | Santiago Stock Exchange (Bolsa de Comercio de Santiago) | XSGO | CLP | 09:05 to 16:00 | Not recorded | Not recorded | MSCI IPSA | .SN |
| Mexico | Bolsa Mexicana de Valores | XMEX | MXN | 08:30 to 15:00 | T+1 | None | S&P/BMV IPC | .MX |
| United States | Nasdaq Stock Market | XNAS | USD | 09:30 to 16:00 | T+1 | None | NASDAQ Composite |  |
| United States | New York Stock Exchange | XNYS | USD | 09:30 to 16:00 | T+1 | None | S&P 500 |  |

## 4. From profile to event study

The profile feeds the rest of the package.
`es_source_yahoo(exchange = )` turns local codes into Yahoo tickers and
downloads the exchange’s index as the market:

``` r

src <- es_source_yahoo(exchange = "XTKS") # Toyota is 7203, Yahoo's 7203.T
```

For a sample that spans exchanges, `es_data(market_by = )` gives each
firm its home market and its home calendar, so day 0 is each market’s
first session after the news.
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
flags gaps in a trading calendar, such as a holiday longer than expected
or a missing week, before they shift event windows.
[`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
marks days on which a stock closed at its daily limit, where the
observed return understates the reaction.

``` r

src <- es_source_files(es_example_files("VN"), exchange = "HOSE")
listings <- es_read(src, "listings")
hits <- es_limit_hits(es_prices(src), setNames(listings$exchange, listings$symbol))
table(limit_up = hits$limit_up, limit_down = hits$limit_down)
#>         limit_down
#> limit_up FALSE  TRUE
#>    FALSE 15223    29
#>    TRUE     28     0
```

## 5. Case studies by country

Each case study uses real data that anyone can download and shows what
one market’s rules do to an event study.

- United States: [FOMC announcements and industry
  returns](https://mikenguyen13.github.io/eventstudyfin/articles/fomc-industries.md)
- Brazil: [State-controlled firms and the 2022 presidential
  election](https://mikenguyen13.github.io/eventstudyfin/articles/brazil-election-2022.md)
- United Kingdom: [The Brexit
  referendum](https://mikenguyen13.github.io/eventstudyfin/articles/uk-brexit.md)
- Germany: [Bayer and the Roundup
  verdicts](https://mikenguyen13.github.io/eventstudyfin/articles/germany-bayer-roundup.md)
- China: [The 2018 US tariff
  announcements](https://mikenguyen13.github.io/eventstudyfin/articles/china-trade-war.md)
- Japan: [The Bank of Japan’s negative interest
  rate](https://mikenguyen13.github.io/eventstudyfin/articles/japan-boj-negative-rates.md)
- India: [The Hindenburg report on the Adani
  Group](https://mikenguyen13.github.io/eventstudyfin/articles/india-adani-hindenburg.md)
- South Korea: [Martial law and the impeachment votes of
  2024](https://mikenguyen13.github.io/eventstudyfin/articles/korea-martial-law.md)
- Vietnam: [Cash dividend announcements on
  HOSE](https://mikenguyen13.github.io/eventstudyfin/articles/vietnam-dividends.md),
  [Thông báo cổ tức tiền mặt trên HOSE (tiếng
  Việt)](https://mikenguyen13.github.io/eventstudyfin/articles/vietnam-dividends-vi.md)
- Indonesia, Thailand, Malaysia, the Philippines and Vietnam: [The 2025
  US tariffs and the 90-day
  pause](https://mikenguyen13.github.io/eventstudyfin/articles/asean-liberation-day-tariffs.md)
- Saudi Arabia: [The MSCI emerging-market upgrade of
  2018](https://mikenguyen13.github.io/eventstudyfin/articles/saudi-arabia-msci-upgrade.md)
- Turkey: [The lira crash of August
  2018](https://mikenguyen13.github.io/eventstudyfin/articles/turkey-lira-crisis-2018.md)
- South Africa: [A finance minister fired and replaced in four
  days](https://mikenguyen13.github.io/eventstudyfin/articles/south-africa-nenegate.md)
- Global: [Automakers on ten exchanges and the 2025 US auto
  tariff](https://mikenguyen13.github.io/eventstudyfin/articles/global-autos.md)

## 6. Adding an exchange

A profile is a short list of fields with a source for each. Write one
for a market the package does not cover with
[`es_exchange_profile()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md),
and see `CONTRIBUTING.md` to add it to the package.
