# Create, register and check an exchange profile

`es_exchange_profile()` builds an `es_exchange` object for a market the
package does not cover, or to correct a built-in one for your own work.
`es_register_exchange()` makes it available by MIC and acronym for the
session, replacing a built-in profile of the same MIC if
`overwrite = TRUE`; an adapter package can register its exchanges in
`.onLoad()`.
[`es_unregister()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_register_model.md)
with `what = "exchange"` removes it. `es_check_exchange()` is the
conformance kit: it checks codes and formats against the ISO and IANA
standards, that rules are dated and in range, and that every rule cites
a source. Run it in the tests of any profile you contribute.

## Usage

``` r
es_exchange_profile(
  mic,
  name,
  country,
  currency,
  tz,
  open = NA_character_,
  close = NA_character_,
  acronym = character(),
  settlement = NULL,
  limit_type = NA_character_,
  limits = NULL,
  index = NA_character_,
  index_symbols = character(),
  yahoo_index = NA_character_,
  yahoo_suffix = NA_character_,
  sources = character(),
  notes = ""
)

es_register_exchange(exchange, overwrite = FALSE)

es_check_exchange(exchange, strict = FALSE)
```

## Arguments

- mic:

  ISO 10383 MIC of the equity market: the segment MIC where the operator
  runs several markets (`"XTKS"` for the Tokyo Stock Exchange, operated
  under `"XJPX"`), else the operating MIC (`"XSTC"`).

- name:

  Exchange name.

- country:

  ISO 3166-1 alpha-2 country code.

- currency:

  ISO 4217 code of the trading currency.

- tz:

  IANA time zone, e.g. `"Asia/Ho_Chi_Minh"`; see
  [`OlsonNames()`](https://rdrr.io/r/base/timezones.html).

- open, close:

  Local regular-session open and closing-price times, `"HH:MM"`.

- acronym:

  Other names the exchange is known by (any case), e.g. `"HOSE"`.

- settlement:

  Settlement cycle: data frame with `from` (date the cycle took effect;
  `NA` if unknown, then it is taken to apply to all earlier dates) and
  `days` (n in T+n).

- limit_type:

  `"none"` (no daily price limit), `"flat"` (one percentage limit, in
  `limits`) or `"tiered"` (limits by price level or security; pass them
  to
  [`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
  yourself).

- limits:

  Daily price limits for `limit_type = "flat"`: data frame with `from`,
  `limit` (decimal, 0.07 = 7%) and optionally `board` (default
  `"main"`).

- index:

  Name of the main index, e.g. `"VN-Index"`.

- index_symbols:

  Symbols that local data vendors use for the main indices in price
  tables, e.g. `c("VNINDEX", "VN30")`; the first is the default market
  of
  [`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md).

- yahoo_index, yahoo_suffix:

  Yahoo Finance index ticker and stock ticker suffix (`""` if tickers
  carry none, `NA` if unknown).

- sources:

  Named character vector of source URLs: `identity`, and `hours`,
  `settlement`, `limits`, `index`, `index_symbols`, `yahoo` for the
  rules given.

- notes:

  Free text.

- exchange:

  An `es_exchange` object.

- overwrite:

  Replace an existing registration of the same MIC?

- strict:

  If `TRUE`, raise an error listing the failed checks.

## Value

`es_exchange_profile()`: an `es_exchange` object. `es_check_exchange()`:
an `es_exchange_check` tibble with columns `check`, `status` and
`message`.

## See also

Other exchanges:
[`es_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md),
[`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)

## Examples

``` r
bvc <- es_exchange_profile(
  mic = "XBOG", name = "Bolsa de Valores de Colombia", country = "CO",
  currency = "COP", tz = "America/Bogota", acronym = "BVC",
  sources = c(identity = "https://www.iso20022.org/market-identifier-codes")
)
es_check_exchange(bvc)
#> <es_source_check> 16 passed, 0 failed, 0 skipped
#>   [ok  ] is an es_exchange
#>   [ok  ] MIC is four letters or digits (ISO 10383)
#>   [ok  ] country is ISO 3166-1 alpha-2
#>   [ok  ] currency is ISO 4217
#>   [ok  ] time zone is an IANA name
#>   [ok  ] open and close are HH:MM
#>   [ok  ] settlement is dated, T+n with n >= 0
#>   [ok  ] limit type is none, flat, tiered or NA
#>   [ok  ] flat limits are dated and between 0 and 1
#>   [ok  ] identity cites a source
#>   [ok  ] hours cite a source
#>   [ok  ] settlement cites a source
#>   [ok  ] limits cite a source
#>   [ok  ] index cites a source
#>   [ok  ] index symbols cite a source
#>   [ok  ] Yahoo tickers cite a source
```
