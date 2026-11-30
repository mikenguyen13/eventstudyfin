#' Vietnamese daily prices and corporate events as a data source
#'
#' An [es_source()] adapter for Vietnamese market data (HOSE, HNX, UPCoM)
#' delivered as two tables: daily prices with a cumulative adjustment factor,
#' and corporate events. It computes returns, parses the event dates and
#' returns tables in the shape of [es_contract()], so
#' `es_data(source = es_source_vn(...))` works like any other input. Column
#' names are set with [vn_columns()], so files from any vendor fit.
#'
#' **Returns.** The return on day t is
#' \eqn{P_t a_t / (P_{t-1} a_{t-1}) - 1}, with \eqn{P} the close price and
#' \eqn{a} the cumulative adjustment factor (splits, stock dividends,
#' rights), computed per symbol over consecutive trading observations.
#' Non-finite returns are set to missing and returns are floored at -99%
#' (limited liability). Quote units (thousand VND for stocks, points for
#' indices) cancel out of returns.
#'
#' **Market index.** Indices are often stored as symbols in the price table;
#' `market = "VNINDEX"` uses the HOSE VN-Index, and `"HNXINDEX"` or `"VN30"`
#' are alternatives (see [vn_index_symbols()]). Index rows are kept out of the
#' stock returns. Vietnamese factors should be built from Vietnamese data
#' with [es_build_factors()] and passed in `factors`, not borrowed from the US.
#'
#' **Market features** that matter for event studies: daily price limits
#' (+/-7% HOSE, +/-10% HNX, +/-15% UPCoM) truncate large reactions, so test
#' windows such as `c(0, 3)` as well as day 0; Tet and national holidays drop
#' out of the trading calendar automatically because it is built from index
#' dates; thin trading on UPCoM shows up as missing returns, which
#' `max_missing_event` and [es_bhar()]'s `missing` handle.
#'
#' @param backend A backend from [vn_files()] or [vn_s3()].
#' @param event_codes Event codes to keep from the event table when the user
#'   does not supply events (e.g. `"DIV"` for cash dividends), or `NULL` for
#'   all.
#' @param market Market index: a symbol in the price table (default
#'   `"VNINDEX"`), a data frame with `date` and `market`, or `NULL`.
#' @param factors Optional date-level table of further roles (`rf`, `mktrf`,
#'   `smb`, ...), e.g. from [es_build_factors()].
#' @param columns Column mapping from [vn_columns()].
#' @param buffer_days Calendar days of prices kept before the first and after
#'   the last event.
#' @return An `es_source` whose `fetch(events = NULL, symbols = NULL, from =
#'   NULL, to = NULL)` returns contract tables. Supplied `events` (`firm` =
#'   symbol, `event_date`) replace the event table; `symbols`, `from` and `to`
#'   restrict it.
#' @family data sources
#' @export
#' @examples
#' src <- es_source_vn(vn_files(vn_example_files()), event_codes = "DIV")
#' d <- es_data(source = src, estimation_window = c(-120, -11),
#'              event_window = c(-5, 10), min_estimation = 60)
#' es_test(es_fit(d), test = c("t", "bmp"), window = c(0, 3))
es_source_vn <- function(backend, event_codes = NULL, market = "VNINDEX", factors = NULL,
                         columns = vn_columns(), buffer_days = 420L) {
  es_check(is.function(backend), "`backend` must be a function from vn_files() or vn_s3().",
           type = "source")
  es_source("vn", label = "Vietnam daily prices and events", version = "0.1.0",
            description = "Adjusted-close returns and corporate events for HOSE, HNX and UPCoM.",
            fetch = function(events = NULL, symbols = NULL, from = NULL, to = NULL, ...) {
    if (is.null(events)) events <- vn_events(backend("events"), columns, event_codes, symbols, from, to)
    es_validate(events, "events")
    events$event_date <- as_date_strict(events$event_date, "event_date", "event_date")
    rng <- range(events$event_date) + c(-1, 1) * buffer_days
    rets <- vn_returns(backend("prices"), columns)
    rets <- rets[rets$date >= rng[1] & rets$date <= rng[2], , drop = FALSE]
    md <- if (is.character(market)) {
      m <- rets[rets$firm == market, ]
      es_check(nrow(m) > 0, sprintf("Market symbol `%s` is not in the price table.", market),
               type = "source", fix = "Use another `market` symbol or pass a data frame.")
      data.frame(date = m$date, market = m$ret)
    } else market
    # indices share the price table with stocks; keep them out of the stock returns
    rets <- rets[!rets$firm %in% c(vn_index_symbols(), market) & rets$firm %in% events$firm, , drop = FALSE]
    if (!is.null(factors)) md <- if (is.null(md)) factors else merge(md, factors, by = "date", all.x = TRUE)
    list(returns = rets, events = events, market_data = md)
  })
}

#' Column mapping for Vietnamese price and event tables
#'
#' Names of the columns [es_source_vn()] reads. The defaults are common
#' Vietnamese data-vendor names; change any of them to match your files.
#'
#' @param symbol,date,close,adj Price table: ticker, trading date, close
#'   price and cumulative adjustment factor (`NULL` if prices are already
#'   adjusted).
#' @param event_symbol,event_date,event_code,event_title,ex_date,record_date,exchange
#'   Event table columns; `NULL` skips an optional one.
#' @param date_format,event_date_format,ex_date_format Date formats
#'   ([strptime()] codes). Ex-dates and record dates are often `dd/mm/yyyy`
#'   while trading dates are ISO, so each has its own format.
#' @return A named list.
#' @family data sources
#' @export
#' @examples
#' vn_columns(close = "close", adj = NULL)
vn_columns <- function(symbol = "symbol", date = "date", close = "close_price", adj = "adj_ratio",
                       event_symbol = "symbol", event_date = "date", event_code = "event_code",
                       event_title = "event_title", ex_date = "date_exr", record_date = "date_record",
                       exchange = "exchange", date_format = "%Y-%m-%d",
                       event_date_format = "%Y-%m-%d", ex_date_format = "%d/%m/%Y") {
  as.list(environment())
}

#' Vietnamese market index symbols
#'
#' Exchange index tickers that often appear as symbols in Vietnamese price
#' tables: `"VNINDEX"` (HOSE), `"HNXINDEX"` (HNX) and `"VN30"`. Exclude them
#' when you build a stock universe, e.g. for [es_build_factors()].
#'
#' @return Character vector.
#' @family data sources
#' @export
#' @examples
#' vn_index_symbols()
vn_index_symbols <- function() c("VNINDEX", "HNXINDEX", "VN30")

# Event table -> contract events, each date parsed with its own format.
vn_events <- function(ev, cl, codes, symbols, from, to) {
  col <- function(nm) if (is.null(cl[[nm]]) || !cl[[nm]] %in% names(ev)) NA else ev[[cl[[nm]]]]
  check_columns(ev, c(event_symbol = cl$event_symbol, event_date = cl$event_date), "events table")
  out <- data.frame(firm = toupper(trimws(ev[[cl$event_symbol]])),
                    event_date = as.Date(as.character(ev[[cl$event_date]]), format = cl$event_date_format),
                    event_code = col("event_code"), event_title = col("event_title"),
                    ex_date = as.Date(as.character(col("ex_date")), format = cl$ex_date_format),
                    record_date = as.Date(as.character(col("record_date")), format = cl$ex_date_format),
                    exchange = col("exchange"), stringsAsFactors = FALSE)
  keep <- !is.na(out$event_date) &
    (if (is.null(codes)) TRUE else out$event_code %in% codes) &
    (if (is.null(symbols)) TRUE else out$firm %in% symbols) &
    (if (is.null(from)) TRUE else out$event_date >= as.Date(from)) &
    (if (is.null(to)) TRUE else out$event_date <= as.Date(to))
  out <- out[keep, , drop = FALSE]
  es_check(nrow(out) > 0, "No events match the requested codes, symbols and dates.", type = "no_events",
           fix = "Check `event_codes`, `symbols`, `from` and `to`.")
  # one event per firm and day (e.g. a dividend and a bonus issue announced together)
  out[!duplicated(out[c("firm", "event_date")]), , drop = FALSE]
}

# Price table -> adjusted-close returns per symbol.
vn_returns <- function(p, cl) {
  check_columns(p, c(symbol = cl$symbol, date = cl$date, close = cl$close, adj = cl$adj), "prices table")
  adj <- if (is.null(cl$adj)) 1 else as.numeric(p[[cl$adj]])
  p <- data.frame(firm = toupper(trimws(p[[cl$symbol]])),
                  date = as.Date(as.character(p[[cl$date]]), format = cl$date_format),
                  px = as.numeric(p[[cl$close]]) * adj, stringsAsFactors = FALSE)
  p <- p[!is.na(p$date) & !duplicated(p[c("firm", "date")], fromLast = TRUE), , drop = FALSE]
  p <- p[order(p$firm, p$date), , drop = FALSE]
  p$px[!is.finite(p$px) | p$px <= 0] <- NA
  p$ret <- stats::ave(p$px, p$firm, FUN = function(x) c(NA, x[-1] / x[-length(x)] - 1))
  p$ret[!is.finite(p$ret)] <- NA
  p$ret <- pmax(p$ret, -0.99)
  p[!is.na(p$ret), c("firm", "date", "ret")]
}

#' Backends for Vietnamese price and event tables
#'
#' A backend is a function of one argument, `"prices"` or `"events"`,
#' returning that table as a data frame. Tables may be split over several
#' CSV or XLSX files (partitions); all files whose path contains the table's
#' file pattern are read and stacked.
#'
#' * `vn_files()` reads from a local folder.
#' * `vn_s3()` reads from S3-compatible object storage with \pkg{aws.s3}.
#'   Credentials come only from the standard environment variables
#'   `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_S3_ENDPOINT` and
#'   optionally `AWS_DEFAULT_REGION`, set in `~/.Renviron`; they are never
#'   stored in objects or printed.
#'
#' @param dir Local folder.
#' @param bucket Bucket name.
#' @param tables Named list: file-name pattern (local) or key prefix (S3) of
#'   the `prices` and `events` tables.
#' @param list_keys,read_object Functions listing keys under a prefix and
#'   reading one object into a data frame; default \pkg{aws.s3}. Replace them
#'   in tests.
#' @return A backend function.
#' @name vn_backends
#' @family data sources
#' @examples
#' be <- vn_files(vn_example_files())
#' head(be("prices"))
NULL

#' @rdname vn_backends
#' @export
vn_files <- function(dir, tables = list(prices = "prices", events = "events")) {
  es_check(dir.exists(dir), sprintf("Folder `%s` does not exist.", dir), type = "source")
  function(table) {
    fs <- list.files(dir, pattern = "\\.(csv|xlsx)$", recursive = TRUE, full.names = TRUE,
                     ignore.case = TRUE)
    fs <- fs[grepl(tables[[table]], basename(dirname(fs)), fixed = TRUE) |
               grepl(tables[[table]], basename(fs), fixed = TRUE)]
    es_check(length(fs) > 0, sprintf("No CSV/XLSX files for the %s table in `%s`.", table, dir),
             type = "source", fix = "Name files or folders after the table, or set `tables`.")
    do.call(rbind, lapply(fs, read_table_file))
  }
}

#' @rdname vn_backends
#' @export
vn_s3 <- function(bucket, tables = list(prices = "prices/", events = "events/"),
                  list_keys = NULL, read_object = NULL) {
  check_string(bucket, "bucket")
  if (is.null(list_keys) || is.null(read_object)) {
    es_check(requireNamespace("aws.s3", quietly = TRUE), "vn_s3() needs the aws.s3 package.",
             type = "source", fix = "install.packages(\"aws.s3\")")
    es_check(all(nzchar(Sys.getenv(c("AWS_ACCESS_KEY_ID", "AWS_SECRET_ACCESS_KEY")))),
             "S3 credentials are not set.", type = "source",
             fix = "Set AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY and AWS_S3_ENDPOINT in ~/.Renviron.")
    list_keys <- list_keys %||% function(prefix) aws.s3::get_bucket_df(bucket, prefix = prefix, max = Inf)$Key
    read_object <- read_object %||% function(k) aws.s3::s3read_using(read_table_file, object = k, bucket = bucket)
  }
  function(table) {
    ks <- list_keys(tables[[table]])
    ks <- ks[grepl("\\.(csv|xlsx)$", ks, ignore.case = TRUE)]
    es_check(length(ks) > 0, sprintf("No CSV/XLSX objects for the %s table in the bucket.", table),
             type = "source", fix = "Set `tables` to the table's key prefix.")
    do.call(rbind, lapply(ks, read_object))
  }
}

read_table_file <- function(f) {
  if (grepl("\\.xlsx$", f, ignore.case = TRUE)) {
    es_check(requireNamespace("readxl", quietly = TRUE), "Reading XLSX files needs the readxl package.",
             type = "source", fix = "install.packages(\"readxl\")")
    return(as.data.frame(readxl::read_excel(f, col_types = "text")))
  }
  utils::read.csv(f, colClasses = "character", check.names = FALSE)
}

#' Synthetic Vietnamese example files
#'
#' Writes small synthetic `prices.csv` and `events.csv` files in the default
#' [vn_columns()] layout to a temporary folder, for examples and tests that
#' must run offline. Prices follow a market model against a `VNINDEX` series,
#' the calendar skips Tet, returns respect a +/-7% price limit, one split
#' per stock is handled through the adjustment factor, and cash-dividend
#' announcements carry a positive abnormal return.
#'
#' @param n_firms Number of synthetic symbols.
#' @param seed Random seed (the global RNG state is restored).
#' @return The folder path.
#' @family data sources
#' @export
#' @examples
#' list.files(vn_example_files())
vn_example_files <- function(n_firms = 20L, seed = 1L) {
  dir <- file.path(tempdir(), paste0("vn_example_", n_firms, "_", seed))
  if (dir.exists(dir)) return(dir)
  dir.create(dir)
  with_seed(seed, {
    days <- seq(as.Date("2022-01-03"), as.Date("2023-12-29"), by = "day")
    days <- days[as.POSIXlt(days)$wday %in% 1:5]
    # Tet holidays (approximate) are not trading days
    days <- days[!(days >= as.Date("2022-01-31") & days <= as.Date("2022-02-04")) &
                   !(days >= as.Date("2023-01-20") & days <= as.Date("2023-01-26"))]
    n <- length(days)
    mkt <- stats::rnorm(n, 0.0003, 0.012)
    syms <- sprintf("S%02d", seq_len(n_firms))
    ev_day <- sample(300:(n - 40), n_firms, replace = TRUE)
    rows <- lapply(seq_len(n_firms), function(i) {
      r <- stats::runif(1, 0.6, 1.4) * mkt + stats::rnorm(n, 0, 0.02)
      r[ev_day[i]] <- r[ev_day[i]] + 0.03
      r <- pmin(pmax(r, -0.07), 0.07)                     # HOSE-style price limit
      price <- 20 * cumprod(1 + r)                        # thousand VND
      adj <- rep(1, n)
      adj[seq_len(sample(50:(n - 50), 1) - 1)] <- 0.5    # 2-for-1 split
      data.frame(symbol = syms[i], date = format(days), close_price = round(price / adj, 2),
                 adj_ratio = adj, unit = 1000)
    })
    idx <- data.frame(symbol = "VNINDEX", date = format(days), close_price = 1000 * cumprod(1 + mkt),
                      adj_ratio = 1, unit = 1)
    utils::write.csv(do.call(rbind, c(rows, list(idx))), file.path(dir, "prices.csv"), row.names = FALSE)
    ev <- data.frame(symbol = syms, date = format(days[ev_day]), event_code = "DIV",
                     event_title = "Cash dividend announcement",
                     date_exr = format(days[pmin(ev_day + 10, n)], "%d/%m/%Y"),
                     date_record = format(days[pmin(ev_day + 11, n)], "%d/%m/%Y"),
                     exchange = "HOSE")
    utils::write.csv(ev, file.path(dir, "events.csv"), row.names = FALSE)
  })
  dir
}
