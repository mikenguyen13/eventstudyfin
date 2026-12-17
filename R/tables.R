#' Daily prices and corporate events from tables, as a data source
#'
#' Most data vendors deliver two tables: daily prices with a cumulative
#' adjustment factor, and corporate events. `es_source_tables()` turns them
#' into the tables of [es_contract()], so `es_data(source = )` works on any
#' vendor's files in any country. It computes returns, parses event dates
#' with their own formats, takes the market index from the price table and
#' keeps index rows out of the stock returns. Column names are set with
#' [es_columns()].
#'
#' The tables come from a `read` function of one argument, the table name
#' (`"prices"`, `"events"` or any other, such as `"listings"`), returning a
#' data frame. [es_source_files()], [es_source_s3()] and
#' [es_source_datacore()] supply it for local files, object storage and the
#' DataCore API; for another vendor, write `read` and call
#' `es_source_tables()`. [es_read()] and [es_prices()] read further tables
#' from the source.
#'
#' **Returns.** The return on day t is
#' \eqn{(P_t / a_t) / (P_{t-1} / a_{t-1}) - 1}, with \eqn{P} the close price
#' and \eqn{a} the cumulative adjustment factor (cash and stock dividends,
#' splits, rights), computed per symbol over consecutive trading
#' observations. As with DataCore's `adj_ratio` and CRSP's `cfacpr`, prices
#' are divided by the factor, which steps down on each ex-date (it halves at
#' a 2-for-1 split). For a vendor whose factor multiplies, pass its
#' reciprocal.
#' Non-finite returns are set to missing and returns are floored at -99%
#' (limited liability). Quote units cancel out of returns.
#'
#' **Exchange.** With `exchange` (see [es_exchange()]), `market` defaults to
#' the first of the exchange's index symbols and `index_symbols` to those of
#' every exchange in its country, so Vietnamese data need only
#' `exchange = "HOSE"`. Local factors should be built from local data with
#' [es_build_factors()] and passed in `factors`.
#'
#' **Market features** that matter for event studies, such as daily price
#' limits ([es_limit_hits()]), holidays (the trading calendar is built from
#' index dates) and thin trading (`max_missing_event` in [es_data()] and
#' `missing` in [es_bhar()]), are handled downstream.
#'
#' @param read Function of a table name returning that table as a data
#'   frame.
#' @param columns Column mapping from [es_columns()].
#' @param exchange Optional exchange (MIC, acronym or [es_exchange()]) that
#'   supplies the defaults for `market` and `index_symbols`.
#' @param event_codes Event codes to keep from the event table when the user
#'   does not supply events (e.g. `"DIV"`), or `NULL` for all.
#' @param event_types Optional named character vector mapping the vendor's
#'   event codes to the standard types of [es_event_types()], e.g.
#'   `c(DIV = "dividend_cash")`; adds an `event_type` column to the events.
#' @param market Market index: a symbol in the price table, a data frame
#'   with `date` and `market`, or `NULL` (no market return; models then need
#'   `factors`).
#' @param index_symbols Symbols in the price table that are indices, not
#'   stocks.
#' @param factors Optional date-level table of further roles (`rf`, `mktrf`,
#'   `smb`, ...), e.g. from [es_build_factors()].
#' @param buffer_days Calendar days of prices kept before the first and after
#'   the last event.
#' @param name,label Short name and label of the source.
#' @return An `es_source` whose `fetch(events = NULL, symbols = NULL, from =
#'   NULL, to = NULL)` returns contract tables. Supplied `events` (`firm` =
#'   symbol, `event_date`) replace the event table; `symbols`, `from` and `to`
#'   restrict it.
#' @family data sources
#' @export
#' @examples
#' src <- es_source_files(es_example_files("VN"), exchange = "HOSE", event_codes = "DIV")
#' d <- es_data(
#'   source = src, estimation_window = c(-120, -11),
#'   event_window = c(-5, 10), min_estimation = 60
#' )
#' es_test(es_fit(d), test = c("t", "bmp"), window = c(0, 3))
#'
#' # Any vendor: write a read() function
#' dir <- es_example_files("VN")
#' read <- function(table) read.csv(file.path(dir, paste0(table, ".csv")))
#' es_source_tables(read, exchange = "HOSE")
es_source_tables <- function(read, columns = es_columns(), exchange = NULL, event_codes = NULL,
                             event_types = NULL, market = NULL, index_symbols = NULL, factors = NULL,
                             buffer_days = 420L, name = "tables", label = "Price and event tables") {
  es_check(is.function(read), "`read` must be a function of a table name returning a data frame.",
    type = "source"
  )
  es_check(is.null(event_types) || (is.character(event_types) && !is.null(names(event_types))),
    "`event_types` must be a character vector named by event code.",
    type = "source", fix = "Use e.g. `event_types = c(DIV = \"dividend_cash\")`."
  )
  ex <- if (!is.null(exchange)) es_exchange(exchange)
  index_symbols <- index_symbols %||% if (!is.null(ex)) country_indices(ex$country) else character()
  market <- market %||% if (length(ex$index_symbols)) ex$index_symbols[1]
  src <- es_source(name,
    label = label, version = "1.0.0",
    description = "Adjusted-close returns and corporate events from a price table and an event table.",
    fetch = function(events = NULL, symbols = NULL, from = NULL, to = NULL, ...) {
      if (is.null(events)) {
        events <- table_events(read("events"), columns, event_codes, symbols, from, to)
        if (!is.null(event_types)) events$event_type <- unname(event_types[events$event_code])
      }
      es_validate(events, "events")
      events$event_date <- as_date_strict(events$event_date, "event_date", "event_date")
      rng <- range(events$event_date) + c(-1, 1) * buffer_days
      rets <- table_returns(read("prices"), columns)
      rets <- rets[rets$date >= rng[1] & rets$date <= rng[2], , drop = FALSE]
      md <- if (is.character(market)) {
        m <- rets[rets$firm == market, ]
        es_check(nrow(m) > 0, sprintf("Market symbol `%s` is not in the price table.", market),
          type = "source", fix = "Use another `market` symbol or pass a data frame."
        )
        data.frame(date = m$date, market = m$ret)
      } else {
        market
      }
      # indices share the price table with stocks; keep them out of the stock returns
      rets <- rets[!rets$firm %in% c(index_symbols, market) & rets$firm %in% events$firm, , drop = FALSE]
      if (!is.null(factors)) md <- if (is.null(md)) factors else merge(md, factors, by = "date", all.x = TRUE)
      list(returns = rets, events = events, market_data = md)
    }
  )
  src$read <- read
  src$columns <- columns
  src$index_symbols <- index_symbols
  src
}

#' Table sources for files, object storage and DataCore
#'
#' [es_source_tables()] for three places the price and event tables live.
#' Tables may be split over several CSV or XLSX files (partitions); all files
#' whose path contains the table's pattern are read and stacked.
#'
#' * `es_source_files()` reads a local folder.
#' * `es_source_s3()` reads S3-compatible object storage with \pkg{aws.s3}.
#'   Credentials come only from the standard environment variables
#'   `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_S3_ENDPOINT` and
#'   optionally `AWS_DEFAULT_REGION`, set in `~/.Renviron`; they are never
#'   stored in objects or printed.
#' * `es_source_datacore()` queries the [DataCore](https://datacore.vn) API
#'   for Vietnamese data with the \pkg{datacore} client
#'   (`pak::pak("DataCore-VietNam/datacore-r")`). Its price and event tables
#'   use the default [es_columns()] names. The API key comes only from
#'   `DATACORE_API_KEY` in the environment (e.g. `~/.Renviron`); a free key
#'   is available at <https://datacore.vn>.
#'
#' @param dir Local folder.
#' @param bucket Bucket name.
#' @param tables Named list: file-name pattern (local), key prefix (S3) or
#'   dataset id (DataCore) of the `prices` and `events` tables; any other
#'   table name (e.g. `"listings"`) defaults to its own name.
#' @param list_keys,read_object Functions listing keys under a prefix and
#'   reading one object into a data frame; default \pkg{aws.s3}. Replace them
#'   in tests.
#' @param start,end,symbols Optional date range and tickers sent to the API,
#'   so only that slice is downloaded. Index symbols are always added for the
#'   price table, which holds the market index.
#' @param collect Function of a dataset id and a symbol vector (or `NULL`)
#'   returning the rows; default `datacore::dc_collect()`. Replace it in
#'   tests.
#' @param exchange,... Passed to [es_source_tables()], e.g. `exchange`,
#'   `event_codes`, `columns`, `market`, `factors`.
#' @return An `es_source`.
#' @family data sources
#' @export
#' @examples
#' src <- es_source_files(es_example_files("VN"), exchange = "HOSE", event_codes = "DIV")
#' head(es_read(src, "listings"))
#' \dontrun{
#' # DATACORE_API_KEY set in ~/.Renviron
#' src <- es_source_datacore(start = "2020-01-01", symbols = c("VNM", "FPT"))
#' d <- es_data(source = src)
#' }
es_source_files <- function(dir, tables = list(prices = "prices", events = "events"), exchange = NULL, ...) {
  es_source_tables(files_reader(dir, tables),
    exchange = exchange, ..., name = "files",
    label = "Price and event files"
  )
}

#' @rdname es_source_files
#' @export
es_source_s3 <- function(bucket, tables = list(prices = "prices/", events = "events/"), list_keys = NULL,
                         read_object = NULL, exchange = NULL, ...) {
  es_source_tables(s3_reader(bucket, tables, list_keys, read_object),
    exchange = exchange, ..., name = "s3",
    label = "Price and event files in object storage"
  )
}

#' @rdname es_source_files
#' @export
es_source_datacore <- function(tables = list(prices = "dataset_historical_price", events = "dataset_stock_events"),
                               start = NULL, end = NULL, symbols = NULL, collect = NULL, exchange = "XSTC", ...) {
  idx <- country_indices(es_exchange(exchange)$country)
  es_source_tables(datacore_reader(tables, start, end, symbols, collect, idx),
    exchange = exchange, index_symbols = idx, ..., name = "datacore",
    label = "DataCore Vietnamese prices and events"
  )
}

#' Column mapping for price and event tables
#'
#' Names of the columns [es_source_tables()] reads. The defaults are the
#' DataCore names, common among Vietnamese vendors; change any of them to
#' match your files.
#'
#' @param symbol,date,close,adj Price table: ticker, trading date, close
#'   price and cumulative adjustment factor that divides the close (`NULL`
#'   if prices are already adjusted).
#' @param event_symbol,event_date,event_code,event_title,ex_date,record_date,exchange
#'   Event table columns; `NULL` skips an optional one.
#' @param date_format,event_date_format,ex_date_format Date formats
#'   ([strptime()] codes). Ex-dates and record dates are often `dd/mm/yyyy`
#'   while trading dates are ISO, so each has its own format. Dates that do
#'   not match their format are read as ISO `yyyy-mm-dd`.
#' @return A named list.
#' @family data sources
#' @export
#' @examples
#' es_columns(close = "close", adj = NULL)
es_columns <- function(symbol = "symbol", date = "date", close = "close_price", adj = "adj_ratio",
                       event_symbol = "symbol", event_date = "date", event_code = "event_code",
                       event_title = "event_title", ex_date = "date_exr", record_date = "date_record",
                       exchange = "exchange", date_format = "%Y-%m-%d",
                       event_date_format = "%Y-%m-%d", ex_date_format = "%d/%m/%Y") {
  as.list(environment())
}

#' Read tables and adjusted prices from a table source
#'
#' `es_read()` returns any table of a source built with [es_source_tables()]
#' (or [es_source_files()], [es_source_s3()], [es_source_datacore()]) as the
#' vendor delivers it, e.g. `"listings"` or `"fundamentals"`. `es_prices()`
#' returns daily `firm`, `date`, `adj_close` (close divided by the adjustment
#' factor) and the simple return `ret`, computed as for the event study. Use
#' them to build stock universes, market capitalisation and inputs for
#' [es_build_factors()].
#'
#' @param source A table source.
#' @param table Table name.
#' @param indices Keep index symbols?
#' @return A data frame (`es_read()`) or a tibble (`es_prices()`).
#' @family data sources
#' @export
#' @examples
#' src <- es_source_files(es_example_files("VN"), exchange = "HOSE")
#' head(es_read(src, "listings"))
#' head(es_prices(src))
es_read <- function(source, table) {
  es_check(inherits(source, "es_source") && is.function(source$read),
    "`source` must be a table source, e.g. from es_source_tables() or es_source_files().",
    type = "source"
  )
  check_string(table, "table")
  source$read(table)
}

#' @rdname es_read
#' @export
es_prices <- function(source, indices = FALSE) {
  out <- table_returns(es_read(source, "prices"), source$columns, keep_price = TRUE)
  if (!indices) out <- out[!out$firm %in% source$index_symbols, , drop = FALSE]
  rownames(out) <- NULL
  tibble::as_tibble(out)
}

#' Flag daily price-limit hits
#'
#' Many exchanges cap each day's move at a share of the reference price
#' (Vietnam, mainland China, Taiwan, Korea, Thailand and others). A stock
#' that closes at its limit has not finished reacting, so its event-day
#' return understates the news and the rest arrives on later days. Use the
#' flags to count such events, to widen the event window for them, or to
#' report results with and without them.
#'
#' By default the limit is the one in force on each date in the exchange's
#' profile ([es_exchange()]), for exchanges with a single (`"flat"`)
#' main-board limit; pass `limits` for other boards, tiered regimes or
#' limits of your own. A day is flagged when its close-to-close return is
#' within `tolerance` of the limit. The flag is approximate: rounding to the
#' price tick keeps the largest possible move a little under the limit, some
#' exchanges set the reference price from something other than the previous
#' close, and newly listed or long-suspended stocks often trade under wider
#' limits on their first day. If your data have ceiling and floor prices,
#' compare the close with those instead.
#'
#' @param prices Data frame with `firm`, `date` and `ret`, e.g. from
#'   [es_prices()].
#' @param exchange Exchange of each firm (MIC or acronym): one for all
#'   firms, or a vector named by firm, e.g.
#'   `setNames(listings$exchange, listings$symbol)`.
#' @param limits Optional daily limits (decimal) named by exchange, used
#'   instead of the profiles, e.g. `c(HOSE = 0.07, HNX = 0.10)`.
#' @param tolerance How close to the limit a return must be to count as a hit.
#' @return `prices` with logical columns `limit_up` and `limit_down` (`NA`
#'   when the return, the exchange or its limit on that date is missing).
#' @family exchanges
#' @export
#' @examples
#' src <- es_source_files(es_example_files("VN"), exchange = "HOSE")
#' listings <- es_read(src, "listings")
#' hits <- es_limit_hits(es_prices(src), setNames(listings$exchange, listings$symbol))
#' table(hits$limit_up)
es_limit_hits <- function(prices, exchange, limits = NULL, tolerance = 0.005) {
  check_data_frame(prices, "prices")
  check_columns(prices, c(firm = "firm", ret = "ret"), "prices")
  es_check(is.character(exchange) && (length(exchange) == 1 || !is.null(names(exchange))),
    "`exchange` must be one exchange, or a vector of exchanges named by firm.",
    fix = "Use e.g. `exchange = setNames(listings$exchange, listings$symbol)`."
  )
  ex <- if (is.null(names(exchange))) rep(exchange, nrow(prices)) else exchange[as.character(prices$firm)]
  ex <- toupper(unname(ex))
  if (is.null(limits)) {
    check_columns(prices, c(date = "date"), "prices")
    mic <- unname(exchange_aliases()[ex])
    bad <- unique(ex[!is.na(ex) & is.na(mic)])
    es_check(!length(bad), sprintf("Unknown exchange %s.", fmt_vec(bad, 5)),
      type = "exchange", fix = "Use MICs or acronyms from es_exchanges(), or pass `limits`."
    )
    lim <- rep(NA_real_, nrow(prices))
    for (m in unique(stats::na.omit(mic))) {
      i <- which(mic == m)
      e <- es_exchange(m)
      es_check(identical(e$limit_type, "flat"),
        sprintf("%s has no single daily price limit in its profile (limit type: %s).", m, e$limit_type),
        type = "exchange", fix = sprintf("Pass `limits`, e.g. `limits = c(%s = 0.1)`.", m)
      )
      lim[i] <- exchange_limit(e, as_date_strict(prices$date[i], "date", "prices"))
    }
  } else {
    es_check(is.numeric(limits) && !is.null(names(limits)) && all(limits > 0 & limits < 1),
      "`limits` must be named daily limits between 0 and 1.",
      fix = "Use e.g. `limits = c(HOSE = 0.07, HNX = 0.10, UPCOM = 0.15)`."
    )
    bad <- setdiff(stats::na.omit(ex), toupper(names(limits)))
    es_check(!length(bad), sprintf("No price limit for exchange %s.", fmt_vec(bad, 5)),
      fix = "Add it to `limits`, e.g. `limits = c(HOSE = 0.07, HNX = 0.10, UPCOM = 0.15)`."
    )
    lim <- unname(limits[match(ex, toupper(names(limits)))])
  }
  smallest <- if (all(is.na(lim))) Inf else min(lim, na.rm = TRUE)
  es_check(is.numeric(tolerance) && length(tolerance) == 1 && tolerance >= 0 && tolerance < smallest,
    "`tolerance` must be a number between 0 and the smallest limit.",
    fix = "Use e.g. `tolerance = 0.005`."
  )
  prices$limit_up <- prices$ret >= lim - tolerance
  prices$limit_down <- prices$ret <= -lim + tolerance
  prices
}

#' Synthetic example files
#'
#' Writes small synthetic tables in the default [es_columns()] layout to a
#' temporary folder, for examples and tests that must run offline. Read them
#' with [es_source_files()]. `country = "VN"` writes Vietnamese-style data:
#'
#' * `prices.csv`: daily `symbol`, `date`, `close_price` (thousand VND),
#'   `adj_ratio`, `unit`, from January 2021 to December 2023, plus a
#'   `VNINDEX` series. The calendar skips Tet, returns respect a +/-7% price
#'   limit, and each stock has one 2-for-1 split handled by `adj_ratio`.
#' * `events.csv`: one cash-dividend announcement (`DIV`) per stock in 2023,
#'   with a positive abnormal return, and `dd/mm/yyyy` ex- and record dates.
#' * `listings.csv`: `symbol`, `exchange` (HOSE, HNX, UPCOM) and `shares`
#'   (millions, split-adjusted to the latest share count, so market
#'   capitalisation is adjusted close times shares).
#' * `fundamentals.csv`: `symbol`, `fiscal_year` (2020 to 2022),
#'   `book_equity` (same units as market capitalisation), operating
#'   profitability `op` and asset growth `inv`.
#' * `yields.csv`: `date` and a one-year government bond yield `yield_1y`
#'   (annual, decimal).
#'
#' @param country ISO 3166-1 alpha-2 code of the market to imitate;
#'   currently `"VN"`.
#' @param n_firms Number of synthetic symbols.
#' @param seed Random seed (the global RNG state is restored).
#' @return The folder path.
#' @family data sources
#' @export
#' @examples
#' list.files(es_example_files("VN"))
es_example_files <- function(country = "VN", n_firms = 20L, seed = 1L) {
  match_choice(toupper(country), "VN", "country")
  example_files_vn(n_firms, seed)
}

#' Standard event types
#'
#' A shared vocabulary for corporate events, so that the same study runs on
#' any vendor's data in any country. Sources map their own event codes to
#' these types (the `event_types` argument of [es_source_tables()]), which
#' adds an `event_type` column to the events; filter on it to pick the same
#' events everywhere.
#'
#' @return A tibble with `type` and `description`.
#' @family data sources
#' @export
#' @examples
#' es_event_types()
es_event_types <- function() {
  tibble::tribble(
    ~type, ~description,
    "earnings", "Periodic earnings or results announcement.",
    "guidance", "Earnings or sales forecast by the firm.",
    "dividend_cash", "Cash dividend declaration or announcement.",
    "dividend_stock", "Stock dividend or bonus share issue.",
    "split", "Stock split or reverse split.",
    "rights_issue", "Rights offering to existing shareholders.",
    "equity_issue", "Seasoned equity offering or private placement.",
    "listing", "Initial or additional listing of shares.",
    "delisting", "Delisting or transfer to another market.",
    "buyback", "Share repurchase.",
    "merger", "Merger or acquisition announcement.",
    "shareholder_meeting", "Annual or extraordinary general meeting.",
    "management_change", "Change of chief executive, chair or board.",
    "insider_trade", "Trade or registered trade by an insider or large shareholder.",
    "index_change", "Addition to or deletion from an index.",
    "rating_change", "Credit rating or analyst recommendation change.",
    "regulatory", "Regulatory decision, sanction or disclosure.",
    "other", "Any other event."
  )
}

# ---------------------------------------------------------------------------

# Index symbols of every exchange in a country.
country_indices <- function(country) {
  mics <- es_exchanges(country = country)$mic
  unique(unlist(lapply(mics, function(m) es_exchange(m)$index_symbols), use.names = FALSE))
}

files_reader <- function(dir, tables) {
  es_check(dir.exists(dir), sprintf("Folder `%s` does not exist.", dir), type = "source")
  function(table) {
    fs <- list.files(dir,
      pattern = "\\.(csv|xlsx)$", recursive = TRUE, full.names = TRUE,
      ignore.case = TRUE
    )
    pat <- tables[[table]] %||% table # other tables default to their own name
    fs <- fs[grepl(pat, basename(dirname(fs)), fixed = TRUE) | grepl(pat, basename(fs), fixed = TRUE)]
    es_check(length(fs) > 0, sprintf("No CSV/XLSX files for the %s table in `%s`.", table, dir),
      type = "source", fix = "Name files or folders after the table, or set `tables`."
    )
    do.call(rbind, lapply(fs, read_table_file))
  }
}

s3_reader <- function(bucket, tables, list_keys, read_object) {
  check_string(bucket, "bucket")
  if (is.null(list_keys) || is.null(read_object)) {
    es_check(requireNamespace("aws.s3", quietly = TRUE), "Reading S3 needs the aws.s3 package.",
      type = "source", fix = "install.packages(\"aws.s3\")"
    )
    es_check(all(nzchar(Sys.getenv(c("AWS_ACCESS_KEY_ID", "AWS_SECRET_ACCESS_KEY")))),
      "S3 credentials are not set.",
      type = "source",
      fix = "Set AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY and AWS_S3_ENDPOINT in ~/.Renviron."
    )
    list_keys <- list_keys %||% function(prefix) aws.s3::get_bucket_df(bucket, prefix = prefix, max = Inf)$Key
    read_object <- read_object %||% function(k) aws.s3::s3read_using(read_table_file, object = k, bucket = bucket)
  }
  function(table) {
    ks <- list_keys(tables[[table]] %||% paste0(table, "/"))
    ks <- ks[grepl("\\.(csv|xlsx)$", ks, ignore.case = TRUE)]
    es_check(length(ks) > 0, sprintf("No CSV/XLSX objects for the %s table in the bucket.", table),
      type = "source", fix = "Set `tables` to the table's key prefix."
    )
    do.call(rbind, lapply(ks, read_object))
  }
}

datacore_reader <- function(tables, start, end, symbols, collect, index_symbols) {
  if (is.null(collect)) {
    es_check(requireNamespace("datacore", quietly = TRUE), "es_source_datacore() needs the datacore package.",
      type = "source", fix = "pak::pak(\"DataCore-VietNam/datacore-r\")"
    )
    es_check(nzchar(Sys.getenv("DATACORE_API_KEY")), "The DataCore API key is not set.",
      type = "source",
      fix = "Set DATACORE_API_KEY in ~/.Renviron (free key from https://datacore.vn)."
    )
    client <- datacore::datacore_client()
    collect <- function(id, symbols) {
      datacore::dc_collect(client, id, start = start, end = end, symbols = symbols, verbose = FALSE)
    }
  }
  function(table) {
    # the market index lives in the price table, so a symbol filter must keep it
    syms <- if (is.null(symbols) || table != "prices") symbols else union(symbols, index_symbols)
    out <- as.data.frame(collect(tables[[table]] %||% table, syms))
    es_check(nrow(out) > 0, sprintf("DataCore returned no rows for the %s table.", table),
      type = "source", fix = "Check `tables`, `start`, `end` and `symbols`."
    )
    out
  }
}

# Dates in `format`, or ISO where they do not match it: vendors change
# formats (DataCore moved its ex-dates from dd/mm/yyyy to ISO in 2026).
parse_date <- function(x, format) {
  x <- as.character(x)
  d <- as.Date(x, format = format)
  miss <- is.na(d) & !is.na(x)
  d[miss] <- as.Date(x[miss], format = "%Y-%m-%d")
  d
}

# Event table -> contract events, each date parsed with its own format.
table_events <- function(ev, cl, codes, symbols, from, to) {
  col <- function(nm) if (is.null(cl[[nm]]) || !cl[[nm]] %in% names(ev)) NA else ev[[cl[[nm]]]]
  check_columns(ev, c(event_symbol = cl$event_symbol, event_date = cl$event_date), "events table")
  out <- data.frame(
    firm = toupper(trimws(ev[[cl$event_symbol]])),
    event_date = parse_date(ev[[cl$event_date]], cl$event_date_format),
    event_code = col("event_code"), event_title = col("event_title"),
    ex_date = parse_date(col("ex_date"), cl$ex_date_format),
    record_date = parse_date(col("record_date"), cl$ex_date_format),
    exchange = col("exchange"), stringsAsFactors = FALSE
  )
  keep <- !is.na(out$event_date) &
    (if (is.null(codes)) TRUE else out$event_code %in% codes) &
    (if (is.null(symbols)) TRUE else out$firm %in% symbols) &
    (if (is.null(from)) TRUE else out$event_date >= as.Date(from)) &
    (if (is.null(to)) TRUE else out$event_date <= as.Date(to))
  out <- out[keep, , drop = FALSE]
  es_check(nrow(out) > 0, "No events match the requested codes, symbols and dates.",
    type = "no_events",
    fix = "Check `event_codes`, `symbols`, `from` and `to`."
  )
  # one event per firm and day (e.g. a dividend and a bonus issue announced together)
  out[!duplicated(out[c("firm", "event_date")]), , drop = FALSE]
}

# Price table -> adjusted-close returns per symbol (and the adjusted close).
table_returns <- function(p, cl, keep_price = FALSE) {
  check_columns(p, c(symbol = cl$symbol, date = cl$date, close = cl$close, adj = cl$adj), "prices table")
  adj <- if (is.null(cl$adj)) 1 else as.numeric(p[[cl$adj]])
  p <- data.frame(
    firm = toupper(trimws(p[[cl$symbol]])),
    date = parse_date(p[[cl$date]], cl$date_format),
    px = as.numeric(p[[cl$close]]) / adj, stringsAsFactors = FALSE
  )
  p <- p[!is.na(p$date) & !duplicated(p[c("firm", "date")], fromLast = TRUE), , drop = FALSE]
  p <- p[order(p$firm, p$date), , drop = FALSE]
  p$px[!is.finite(p$px) | p$px <= 0] <- NA
  p$ret <- stats::ave(p$px, p$firm, FUN = function(x) c(NA, x[-1] / x[-length(x)] - 1))
  p$ret[!is.finite(p$ret)] <- NA
  p$ret <- pmax(p$ret, -0.99)
  if (keep_price) {
    names(p)[names(p) == "px"] <- "adj_close"
    return(p[!is.na(p$ret), c("firm", "date", "adj_close", "ret")])
  }
  p[!is.na(p$ret), c("firm", "date", "ret")]
}

read_table_file <- function(f) {
  if (grepl("\\.xlsx$", f, ignore.case = TRUE)) {
    es_check(requireNamespace("readxl", quietly = TRUE), "Reading XLSX files needs the readxl package.",
      type = "source", fix = "install.packages(\"readxl\")"
    )
    return(as.data.frame(readxl::read_excel(f, col_types = "text")))
  }
  utils::read.csv(f, colClasses = "character", check.names = FALSE)
}

# Vietnamese-style synthetic tables for es_example_files().
example_files_vn <- function(n_firms, seed) {
  dir <- file.path(tempdir(), paste0("es_example_vn_", n_firms, "_", seed))
  if (dir.exists(dir)) {
    return(dir)
  }
  dir.create(dir)
  with_seed(seed, {
    days <- seq(as.Date("2021-01-04"), as.Date("2023-12-29"), by = "day")
    days <- days[as.POSIXlt(days)$wday %in% 1:5]
    tet <- list(
      c("2021-02-10", "2021-02-16"), c("2022-01-31", "2022-02-04"),
      c("2023-01-20", "2023-01-26")
    ) # approximate Tet closures
    for (h in tet) days <- days[days < as.Date(h[1]) | days > as.Date(h[2])]
    n <- length(days)
    mkt <- stats::rnorm(n, 0.0003, 0.012)
    syms <- sprintf("S%02d", seq_len(n_firms))
    ev_day <- sample((n - 220):(n - 40), n_firms, replace = TRUE) # events in 2023
    shares <- round(exp(stats::rnorm(n_firms, 4, 1)), 1)
    rows <- lapply(seq_len(n_firms), function(i) {
      r <- stats::runif(1, 0.6, 1.4) * mkt + stats::rnorm(n, 0, 0.02)
      r[ev_day[i]] <- r[ev_day[i]] + 0.03
      r <- pmin(pmax(r, -0.07), 0.07) # HOSE-style price limit
      price <- 20 * cumprod(1 + r) # thousand VND
      adj <- rep(1, n)
      adj[seq_len(sample(50:(n - 50), 1) - 1)] <- 2 # 2-for-1 split
      data.frame(
        symbol = syms[i], date = format(days), close_price = round(price * adj, 2),
        adj_ratio = adj, unit = 1000
      )
    })
    idx <- data.frame(
      symbol = "VNINDEX", date = format(days), close_price = 1000 * cumprod(1 + mkt),
      adj_ratio = 1, unit = 1
    )
    prices <- do.call(rbind, rows)
    utils::write.csv(rbind(prices, idx), file.path(dir, "prices.csv"), row.names = FALSE)
    ev <- data.frame(
      symbol = syms, date = format(days[ev_day]), event_code = "DIV",
      event_title = "Cash dividend announcement",
      date_exr = format(days[pmin(ev_day + 10, n)], "%d/%m/%Y"),
      date_record = format(days[pmin(ev_day + 11, n)], "%d/%m/%Y"),
      exchange = "HOSE"
    )
    utils::write.csv(ev, file.path(dir, "events.csv"), row.names = FALSE)
    utils::write.csv(
      data.frame(
        symbol = syms, exchange = sample(c("HOSE", "HNX", "UPCOM"), n_firms,
          replace = TRUE, prob = c(.5, .3, .2)
        ),
        shares = shares
      ),
      file.path(dir, "listings.csv"),
      row.names = FALSE
    )
    # book equity scaled to each firm's December market capitalisation
    dec <- prices[format(as.Date(prices$date), "%m") == "12", ]
    dec_cap <- tapply(
      dec$close_price / dec$adj_ratio * shares[match(dec$symbol, syms)],
      list(dec$symbol, format(as.Date(dec$date), "%Y")), mean
    )
    fund <- expand.grid(symbol = syms, fiscal_year = 2020:2022, stringsAsFactors = FALSE)
    cap <- dec_cap[cbind(fund$symbol, as.character(pmax(fund$fiscal_year, 2021)))]
    fund$book_equity <- round(cap * exp(stats::rnorm(nrow(fund), -0.3, 0.5)), 1)
    fund$op <- round(stats::rnorm(nrow(fund), 0.12, 0.06), 4)
    fund$inv <- round(stats::rnorm(nrow(fund), 0.08, 0.10), 4)
    utils::write.csv(fund, file.path(dir, "fundamentals.csv"), row.names = FALSE)
    utils::write.csv(data.frame(date = format(days), yield_1y = round(0.03 + cumsum(stats::rnorm(n, 0, 2e-4)), 5)),
      file.path(dir, "yields.csv"),
      row.names = FALSE
    )
  })
  dir
}
