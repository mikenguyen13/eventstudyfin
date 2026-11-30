#' DataCore (Vietnam) data source
#'
#' An [es_source()] adapter for [DataCore](https://datacore.vn), a provider
#' of Vietnamese market data (HOSE, HNX and UPCoM). It turns DataCore's
#' daily prices into returns, its corporate-event file into an event table,
#' and returns both in the shape of [es_contract()], so
#' `es_data(source = es_source_datacore(...))` works like any other input.
#'
#' **Backends.** How the rows are fetched is a separate, swappable piece:
#' [datacore_s3()] (the default: DataCore's S3-compatible MinIO storage,
#' the documented access route), [datacore_api()] (JSON query API; configure
#' the endpoint per your DataCore subscription) or [datacore_files()] (files
#' you have downloaded). All three answer the same query, so the adapter code is
#' identical whichever you use.
#'
#' **Returns.** DataCore has no return column. The return on day t is
#' \eqn{P_t a_t / (P_{t-1} a_{t-1}) - 1}, with \eqn{P} = `close_price` and
#' \eqn{a} = `adj_ratio` (the cumulative adjustment for splits, stock
#' dividends and rights), computed per symbol over consecutive trading
#' observations. Prices are quoted in thousand VND (field `unit`), which does
#' not affect returns.
#'
#' **Events.** `dataset_stock_events` lists corporate actions and meetings
#' (`event_code` such as `"DIV"`, `"ISS"`, `"AIS"`, `"AGME"`). Its public
#' date `date` is ISO (`yyyy-mm-dd`), but `date_exr` and `date_record` are
#' `dd/mm/yyyy`; each is parsed with its own format and returned as `event_date`,
#' `ex_date` and `record_date`.
#'
#' **Market and risk-free rate.** Pass the market return as `market` (a data
#' frame `date`, `market`, e.g. VN-Index returns or a value-weighted index
#' from [es_build_factors()]) or as a symbol in the price dataset to
#' fetch. Vietnamese factor returns should be built from Vietnamese data with
#' [es_build_factors()], not borrowed from the US; pass them, with `rf`, in
#' `factors`.
#'
#' **Vietnamese market features** that affect event studies, and what to do:
#' daily price limits (+/-7% HOSE, +/-10% HNX, +/-15% UPCoM) truncate large
#' reactions, so use wider windows such as `c(0, 3)`; Tet and national
#' holidays come out of the trading calendar automatically because the
#' calendar is built from market dates; thin trading on UPCoM shows up as
#' missing returns, which `max_missing_event` and [es_bhar()]'s `missing`
#' handle.
#'
#' @param backend A backend function from [datacore_api()], [datacore_s3()]
#'   or [datacore_files()].
#' @param event_codes Event codes to keep from `dataset_stock_events` when
#'   the user does not supply events, e.g. `"DIV"` (dividends) or `"AGME"`
#'   (annual general meetings).
#' @param market Data frame with `date` and `market`, or a symbol whose
#'   adjusted close in `dataset_historical_price` is the market index. `NULL`
#'   leaves the market role out.
#' @param factors Optional date-level data frame of further roles (`rf`,
#'   `mktrf`, `smb`, `hml`, ...), e.g. from [es_build_factors()].
#' @param buffer_days Calendar days of prices fetched before the first and
#'   after the last event, enough for the default windows.
#' @return An `es_source` whose `fetch(events = NULL, symbols = NULL, from =
#'   NULL, to = NULL)` returns contract tables. `events` (with `firm` =
#'   symbol and `event_date`) overrides the event file; `symbols`, `from` and
#'   `to` (dates) restrict the event file.
#' @family data sources
#' @export
#' @examples
#' # Offline: synthetic files with DataCore's schema
#' dir <- datacore_example_files()
#' src <- es_source_datacore(datacore_files(dir), event_codes = "DIV",
#'                           market = "VNINDEX")
#' d <- es_data(source = src, estimation_window = c(-120, -11),
#'              event_window = c(-5, 10), min_estimation = 60)
#' es_test(es_fit(d), test = c("t", "bmp"), window = c(0, 3))
es_source_datacore <- function(backend = datacore_s3(), event_codes = "DIV", market = NULL,
                               factors = NULL, buffer_days = 420L) {
  es_check(is.function(backend), "`backend` must be a DataCore backend function.", type = "source",
           fix = "Use datacore_api(), datacore_s3() or datacore_files().")
  es_source("datacore", label = "DataCore (Vietnam)", version = "0.1.0",
            description = "Daily prices and corporate events for HOSE, HNX and UPCoM from DataCore.",
            fetch = function(events = NULL, symbols = NULL, from = NULL, to = NULL, ...) {
    if (is.null(events)) {
      events <- datacore_events(backend, event_codes, symbols, from, to)
    }
    es_validate(events, "events")
    events$event_date <- as_date_strict(events$event_date, "event_date", "event_date")
    rng <- range(events$event_date) + c(-1, 1) * buffer_days
    prices <- datacore_prices(backend, unique(c(events$firm, if (is.character(market)) market)), rng)
    rets <- datacore_returns(prices)
    md <- if (is.character(market)) {
      m <- rets[rets$firm == market, ]
      data.frame(date = m$date, market = m$ret)
    } else market
    if (is.character(market)) rets <- rets[rets$firm != market, , drop = FALSE]
    if (!is.null(factors)) md <- if (is.null(md)) factors else merge(md, factors, by = "date", all.x = TRUE)
    list(returns = rets, events = events, market_data = md)
  })
}

# Event file -> contract events. Dates come in two formats (see docs).
datacore_events <- function(backend, codes, symbols, from, to) {
  fields <- c("symbol", "date", "event_code", "event_title", "date_exr", "date_record", "exchange")
  ev <- do.call(rbind, lapply(codes, function(code) {
    cond <- c(list(dc_cond("event_code", "EQUAL", code)), dc_date_conds("date", from, to))
    backend("dataset_stock_events", fields, cond)
  }))
  es_check(!is.null(ev) && nrow(ev) > 0, sprintf("DataCore returned no events for codes %s.", fmt_vec(codes)),
           type = "no_events", fix = "Check `event_codes`, `from` and `to`.")
  if (!is.null(symbols)) ev <- ev[ev$symbol %in% symbols, , drop = FALSE]
  out <- data.frame(firm = toupper(trimws(ev$symbol)),
                    event_date = as.Date(ev$date, format = "%Y-%m-%d"),
                    event_code = ev$event_code, event_title = ev$event_title,
                    ex_date = as.Date(ev$date_exr, format = "%d/%m/%Y"),
                    record_date = as.Date(ev$date_record, format = "%d/%m/%Y"),
                    exchange = ev$exchange, stringsAsFactors = FALSE)
  out <- out[!is.na(out$event_date), , drop = FALSE]
  # one event per firm and day (e.g. a dividend and a bonus issue announced together)
  out[!duplicated(out[c("firm", "event_date")]), , drop = FALSE]
}

datacore_prices <- function(backend, symbols, rng) {
  fields <- c("symbol", "date", "close_price", "adj_ratio")
  do.call(rbind, lapply(symbols, function(s) {
    backend("dataset_historical_price", fields,
            c(list(dc_cond("symbol", "EQUAL", s)), dc_date_conds("date", rng[1], rng[2])))
  }))
}

# Adjusted-close returns per symbol over consecutive trading observations.
datacore_returns <- function(p) {
  es_check(!is.null(p) && nrow(p) > 0, "DataCore returned no prices.", type = "no_events",
           fix = "Check the symbols and date range.")
  p <- data.frame(firm = toupper(trimws(p$symbol)), date = as.Date(p$date, format = "%Y-%m-%d"),
                  adj = as.numeric(p$close_price) * as.numeric(p$adj_ratio), stringsAsFactors = FALSE)
  p <- p[!is.na(p$date) & !duplicated(p[c("firm", "date")], fromLast = TRUE), , drop = FALSE]
  p <- p[order(p$firm, p$date), , drop = FALSE]
  p$adj[!is.finite(p$adj) | p$adj <= 0] <- NA
  p$ret <- stats::ave(p$adj, p$firm, FUN = function(x) c(NA, x[-1] / x[-length(x)] - 1))
  # as in the data chapter of Tidy Finance Vietnam: non-finite returns are
  # missing, and returns are floored at -99% (limited liability)
  p$ret[!is.finite(p$ret)] <- NA
  p$ret <- pmax(p$ret, -0.99)
  p[!is.na(p$ret), c("firm", "date", "ret")]
}

dc_cond <- function(field, operator, value) {
  list(field = field, operator = operator, conditionValue = as.character(value))
}
dc_date_conds <- function(field, from, to) {
  c(if (!is.null(from)) list(dc_cond(field, "GREATER_THAN_EQUAL", format(as.Date(from)))),
    if (!is.null(to)) list(dc_cond(field, "LESS_THAN_EQUAL", format(as.Date(to)))))
}

#' DataCore backends
#'
#' A backend answers one query: `backend(dataset, fields, conditions)`,
#' returning a data frame with the requested `fields` of `dataset` that
#' satisfy all `conditions` (each a list of `field`, `operator` in
#' `EQUAL`, `GREATER_THAN`, `LESS_THAN`, `GREATER_THAN_EQUAL`,
#' `LESS_THAN_EQUAL`, and `conditionValue`). [es_source_datacore()] uses
#' any of them.
#'
#' * `datacore_s3()` (the primary, documented route) reads DataCore's
#'   partitioned CSV/XLSX files from its S3-compatible MinIO storage. Needs
#'   \pkg{aws.s3} (and \pkg{readxl} for XLSX).
#' * `datacore_api()` sends the query as JSON to DataCore's query API and
#'   follows its pages (at most 1000 rows, 20 fields and 20 conditions per
#'   request). The endpoint, method and auth header depend on your DataCore
#'   subscription: set `url`, `auth_header` and `auth_prefix` to match it.
#'   Needs \pkg{httr2}.
#' * `datacore_files()` reads the same files from a local folder, one file
#'   or sub-folder per dataset (e.g. `dataset_historical_price.csv`).
#'
#' Credentials are read from environment variables, never stored in
#' objects, written to disk, or printed: `DATACORE_API_URL` and
#' `DATACORE_API_KEY` for the API; `MINIO_ENDPOINT`, `MINIO_ACCESS_KEY`,
#' `MINIO_SECRET_KEY`, `MINIO_BUCKET` and optionally `MINIO_REGION` for S3.
#' Set them in `~/.Renviron`, not in scripts.
#'
#' @param url,key API endpoint and key; default from the environment.
#' @param auth_header,auth_prefix How the key is sent, e.g.
#'   `Authorization: Bearer <key>`.
#' @param page_size Rows per request (1 to 1000).
#' @param perform Function sending one request body (a list) and returning
#'   the parsed response: `data` holding `fields`, `dataDetail` (rows as
#'   positional arrays of strings; `null` for missing) and `totalPage`.
#'   Default: a JSON POST with \pkg{httr2}. Replace it in tests to avoid the
#'   network.
#' @param bucket S3 bucket; default `MINIO_BUCKET`.
#' @param keys Named list mapping dataset codes to object-key prefixes in the
#'   bucket. The default maps prices to DataCore's `historycal_price/` folder
#'   (sic); other datasets default to their own name as prefix.
#' @param list_keys,read_object Functions listing keys under a prefix and
#'   reading one object into a data frame; default \pkg{aws.s3}. Replace
#'   them in tests.
#' @param dir Local folder holding the dataset files.
#' @return A backend function.
#' @name datacore_backends
#' @family data sources
#' @examples
#' be <- datacore_files(datacore_example_files())
#' head(be("dataset_historical_price", c("symbol", "date", "close_price"),
#'         list(list(field = "symbol", operator = "EQUAL", conditionValue = "AAA"))))
NULL

#' @rdname datacore_backends
#' @export
datacore_api <- function(url = Sys.getenv("DATACORE_API_URL"), key = Sys.getenv("DATACORE_API_KEY"),
                         auth_header = "Authorization", auth_prefix = "Bearer ",
                         page_size = 1000L, perform = NULL) {
  page_size <- check_count(page_size, "page_size", min = 1)
  es_check(page_size <= 1000, "`page_size` must be at most 1000.", fix = "Use `page_size = 1000`.")
  perform <- perform %||% function(body) .datacore_request(body, url, key, auth_header, auth_prefix)
  function(dataset, fields, conditions) {
    es_check(length(fields) <= 20, "The DataCore API returns at most 20 fields per query.",
             type = "source", fix = "Request fewer fields.")
    es_check(length(conditions) <= 20, "The DataCore API accepts at most 20 conditions per query.",
             type = "source", fix = "Split the query.")
    pages <- list()
    page <- 1L
    repeat {
      res <- perform(list(dataSetCode = dataset, selectFields = as.list(fields),
                          conditions = conditions, limit = page_size, page = page))
      res <- res$data %||% res   # rows sit under `data` in API responses
      pages[[page]] <- dc_rows(res, fields)
      if (page >= (res$totalPage %||% 1L)) break
      page <- page + 1L
    }
    do.call(rbind, pages)
  }
}

# The only code that knows the endpoint, HTTP method and auth scheme. These
# depend on your DataCore subscription: configure them via `url`,
# `auth_header` and `auth_prefix` (or replace `perform` in datacore_api()).
.datacore_request <- function(body, url, key, auth_header, auth_prefix) {
  es_check(requireNamespace("httr2", quietly = TRUE), "datacore_api() needs the httr2 package.",
           type = "source", fix = "install.packages(\"httr2\")")
  es_check(nzchar(url) && nzchar(key), "DataCore API credentials are not set.", type = "source",
           fix = "Set DATACORE_API_URL and DATACORE_API_KEY in ~/.Renviron (per your DataCore subscription), then restart R.")
  req <- httr2::req_body_json(httr2::request(url), body)
  # redacted header: the key never appears when a request is printed
  req <- do.call(httr2::req_headers, c(list(req), stats::setNames(list(paste0(auth_prefix, key)), auth_header),
                                       list(.redact = auth_header)))
  httr2::resp_body_json(httr2::req_perform(req), simplifyVector = FALSE)
}

# API page -> data frame of the requested fields. Rows are positional arrays
# keyed by `fields` (named lists are accepted too); every value arrives as a
# string and missing values as JSON null.
dc_rows <- function(res, fields) {
  nm <- unlist(res$fields %||% fields)
  rows <- res$dataDetail %||% res$rows %||% list()
  if (!length(rows)) return(as.data.frame(stats::setNames(rep(list(character()), length(fields)), fields)))
  cols <- lapply(seq_along(nm), function(j) {
    vapply(rows, function(r) {
      v <- if (is.null(names(r))) r[[j]] else r[[nm[j]]]
      if (is.null(v)) NA_character_ else as.character(v)
    }, "")
  })
  as.data.frame(stats::setNames(cols, nm), stringsAsFactors = FALSE)[fields]
}

#' @rdname datacore_backends
#' @export
datacore_s3 <- function(bucket = Sys.getenv("MINIO_BUCKET"),
                        keys = list(dataset_historical_price = "historycal_price/"),
                        list_keys = NULL, read_object = NULL) {
  if (is.null(list_keys) || is.null(read_object)) {
    es_check(requireNamespace("aws.s3", quietly = TRUE), "datacore_s3() needs the aws.s3 package.",
             type = "source", fix = "install.packages(\"aws.s3\")")
    env <- Sys.getenv(c("MINIO_ENDPOINT", "MINIO_ACCESS_KEY", "MINIO_SECRET_KEY"))
    es_check(all(nzchar(env)) && nzchar(bucket), "DataCore MinIO credentials are not set.",
             type = "source",
             fix = "Set MINIO_ENDPOINT, MINIO_ACCESS_KEY, MINIO_SECRET_KEY and MINIO_BUCKET in ~/.Renviron.")
    # aws.s3 expects the host without a scheme; credentials stay in env vars
    host <- sub("^https?://", "", env[["MINIO_ENDPOINT"]])
    region <- Sys.getenv("MINIO_REGION", "")
    s3 <- function(f, ...) f(..., base_url = host, region = region, key = env[["MINIO_ACCESS_KEY"]],
                             secret = env[["MINIO_SECRET_KEY"]], use_https = !grepl("^http://", env[["MINIO_ENDPOINT"]]))
    list_keys <- list_keys %||% function(prefix) {
      s3(aws.s3::get_bucket_df, bucket = bucket, prefix = prefix, max = Inf)$Key
    }
    read_object <- read_object %||% function(k) {
      s3(aws.s3::s3read_using, FUN = dc_read_file, object = k, bucket = bucket)
    }
  }
  function(dataset, fields, conditions) {
    ks <- list_keys(keys[[dataset]] %||% dataset)
    ks <- ks[grepl("\\.(csv|xlsx)$", ks, ignore.case = TRUE)]
    es_check(length(ks) > 0, sprintf("No CSV/XLSX files for `%s` in the bucket.", dataset),
             type = "source", fix = "Set `keys` to the dataset's folder prefix.")
    dc_filter(do.call(rbind, lapply(ks, function(k) read_object(k)[fields])), conditions)
  }
}

#' @rdname datacore_backends
#' @export
datacore_files <- function(dir) {
  es_check(dir.exists(dir), sprintf("Folder `%s` does not exist.", dir), type = "source")
  function(dataset, fields, conditions) {
    fs <- list.files(dir, pattern = "\\.(csv|xlsx)$", recursive = TRUE, full.names = TRUE,
                     ignore.case = TRUE)
    fs <- fs[grepl(dataset, fs, fixed = TRUE)]
    es_check(length(fs) > 0, sprintf("No CSV/XLSX files for `%s` in `%s`.", dataset, dir),
             type = "source", fix = "Name files or folders after the dataset code.")
    dc_filter(do.call(rbind, lapply(fs, function(f) dc_read_file(f)[fields])), conditions)
  }
}

dc_read_file <- function(f) {
  if (grepl("\\.xlsx$", f, ignore.case = TRUE)) {
    es_check(requireNamespace("readxl", quietly = TRUE), "Reading XLSX files needs the readxl package.",
             type = "source", fix = "install.packages(\"readxl\")")
    return(as.data.frame(readxl::read_excel(f, col_types = "text")))
  }
  utils::read.csv(f, colClasses = "character", check.names = FALSE)
}

# Apply API-style conditions locally. Values are compared as text, which is
# correct for codes and ISO dates (the only fields the adapter filters on).
dc_filter <- function(df, conditions) {
  for (cd in conditions) {
    x <- df[[cd$field]]
    v <- cd$conditionValue
    keep <- switch(cd$operator, EQUAL = x == v, GREATER_THAN = x > v, LESS_THAN = x < v,
                   GREATER_THAN_EQUAL = x >= v, LESS_THAN_EQUAL = x <= v,
                   es_abort(sprintf("Unknown DataCore operator `%s`.", cd$operator), type = "source"))
    df <- df[!is.na(keep) & keep, , drop = FALSE]
  }
  df
}

#' Synthetic DataCore-style example files
#'
#' Writes small CSV files with the column layout of DataCore's
#' `dataset_historical_price` and `dataset_stock_events` (synthetic data, not
#' DataCore data) to a temporary folder, for examples and tests that must
#' run offline. Prices follow a market model against a `VNINDEX` series and
#' include a Tet break in the trading calendar; dividend announcements carry
#' a positive abnormal return.
#'
#' @param n_firms Number of synthetic symbols.
#' @param seed Random seed (the global RNG state is restored).
#' @return The folder path.
#' @family data sources
#' @export
#' @examples
#' dir <- datacore_example_files()
#' list.files(dir)
datacore_example_files <- function(n_firms = 20L, seed = 1L) {
  dir <- file.path(tempdir(), paste0("datacore_example_", n_firms, "_", seed))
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
    syms <- c(sprintf("S%02d", seq_len(n_firms)))
    ev_day <- sample(300:(n - 40), n_firms, replace = TRUE)
    rows <- lapply(seq_len(n_firms), function(i) {
      r <- stats::runif(1, 0.6, 1.4) * mkt + stats::rnorm(n, 0, 0.02)
      r[ev_day[i]] <- r[ev_day[i]] + 0.03
      r <- pmin(pmax(r, -0.07), 0.07)                      # HOSE-style price limit
      price <- 20000 * cumprod(1 + r)
      adj <- rep(1, n)
      split <- sample(50:(n - 50), 1)
      adj[seq_len(split - 1)] <- 0.5                         # 2-for-1 split adjustment
      data.frame(symbol = syms[i], date = format(days), close_price = round(price / adj),
                 adj_ratio = adj, basic_price = round(price / adj), vol_total = 1e5)
    })
    idx <- data.frame(symbol = "VNINDEX", date = format(days), close_price = 1000 * cumprod(1 + mkt),
                      adj_ratio = 1, basic_price = NA, vol_total = NA)
    utils::write.csv(do.call(rbind, c(rows, list(idx))),
                     file.path(dir, "dataset_historical_price.csv"), row.names = FALSE)
    ev <- data.frame(symbol = syms, date = format(days[ev_day]), event_code = "DIV",
                     event_name = "Cash dividend", event_title = "Cash dividend announcement",
                     date_exr = format(days[pmin(ev_day + 10, n)], "%d/%m/%Y"),
                     date_record = format(days[pmin(ev_day + 11, n)], "%d/%m/%Y"),
                     date_issue = NA, exchange = "HOSE")
    utils::write.csv(ev, file.path(dir, "dataset_stock_events.csv"), row.names = FALSE)
  })
  dir
}
