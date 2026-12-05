#' Read EventStudyTools abnormal return calculator files
#'
#' Reads the three input files of the Abnormal Return Calculator (ARC) at
#' [EventStudyTools](https://www.eventstudytools.com) (EST), computes returns
#' from the closing prices, and returns the arguments of [es_data()], so a
#' study prepared for EST runs in R with `do.call(es_data, arc)`.
#' [es_write_arc()] writes the files.
#'
#' @section File format:
#' Each file has one record per line, fields separated by `;`, no header row
#' (a header row is detected and skipped) and dates as `DD.MM.YYYY` or
#' `YYYY-MM-DD`.
#' * `01_RequestFile.csv`, one line per event: event id; firm id; market id;
#'   event date; grouping variable; start of the event window; end of the
#'   event window; end of the estimation window; length of the estimation
#'   window. Window bounds are trading days relative to the event day 0, so
#'   `-10;10;-11;120` is the event window (-10, 10) and the estimation window
#'   (-130, -11).
#' * `02_FirmData.csv`: firm id; date; closing price.
#' * `03_MarketData.csv`: market id; date; closing price. For EST's factor
#'   models it has further columns of daily decimal returns, read as roles by
#'   their number: `rf` (4 columns); `rf`, `smb`, `hml` (6); plus `umd` (7);
#'   or plus `rmw`, `cma` (8).
#'
#' Ids are matched as text. Empty, `NA` and `NULL` prices are missing; a
#' decimal comma is read as a decimal point. Files may be UTF-8 or Latin-1
#' (Excel's "CSV" in Western locales); a byte-order mark is ignored.
#'
#' @section Returns:
#' Returns are computed for each id from consecutive price rows sorted by
#' date, \eqn{R_t = P_t / P_{t-1} - 1}; a missing price leaves the returns of
#' its day and the next day missing rather than spanning the gap. `ret` and
#' the market columns are simple returns, which [es_data()] requires; with
#' `return_type = "log"` the list asks [es_data()] for log returns, which are
#' then exactly \eqn{\log(P_t / P_{t-1})}.
#'
#' @section Market indices:
#' Each event uses the index named in its request line. With one index in the
#' request, that index is the `market` role. With several, each index is a
#' factor role named by its id and `market_by = "market_id"` gives every event
#' its own index (see [es_data()]); the trading calendar is then every date
#' on which any of these indices has a price, so pass `calendar =` when
#' exchanges differ.
#'
#' @section Windows that differ across events:
#' When every request line has the same windows they are returned as
#' `estimation_window` and `event_window` pairs. Otherwise they name the
#' window columns of `events`, so [es_data()] fits each event on its own
#' windows (see its per-event windows).
#'
#' @param request Path of the request file, a data frame with its nine
#'   columns in order (names are ignored), or a directory holding the three
#'   files under EST's names (`01_RequestFile.csv`, `02_FirmData.csv`,
#'   `03_MarketData.csv`).
#' @param firm_data,market_data Paths of the firm and market price files, or
#'   data frames with their columns in order. Not needed when `request` is a
#'   directory.
#' @param return_type `"simple"` (default) or `"log"`, passed on to
#'   [es_data()].
#'
#' @return A named list of [es_data()] arguments:
#' \describe{
#'   \item{returns}{tibble: `firm`, `date`, `ret` (simple return) and
#'     `market`, the return of the firm's index on that date (`NA` for a
#'     firm paired with more than one index). Firms not in the request are
#'     dropped.}
#'   \item{events}{tibble: `event_id`, `firm`, `event_date`, `group`,
#'     `market_id`, and the event's windows `event_start`, `event_end`,
#'     `estimation_start`, `estimation_end`. Ids are character.}
#'   \item{market_data}{tibble: `date`, one column of simple returns per
#'     index of the request, named by its id, and any factor columns.}
#'   \item{market, rf, factors, market_by}{the role arguments (see "Market
#'     indices"); `NULL` when not used.}
#'   \item{event_id, event_date}{`"event_id"` and `"event_date"`.}
#'   \item{estimation_window, event_window}{the windows shared by all
#'     events, or the names of the per-event window columns of `events`.}
#'   \item{return_type}{as given.}
#' }
#'
#' @references
#' EventStudyTools. Instructions for the event study calculators.
#' <https://www.eventstudytools.com/instructions-axc>
#' @seealso [es_write_arc()], [es_data()].
#' @family pipeline
#' @export
#' @examples
#' # EST files for ten simulated events, with prices built from returns
#' ev <- sim_events[1:10, ]
#' r <- sim_returns[sim_returns$firm %in% ev$firm, ]
#' px <- data.frame(firm = r$firm, date = r$date,
#'                  price = 100 * ave(1 + r$ret, r$firm, FUN = cumprod))
#' mk <- unique(sim_returns[c("date", "mkt")])
#' mk <- mk[order(mk$date), ]
#' mk <- data.frame(market_id = "SIM", date = mk$date, price = 50 * cumprod(1 + mk$mkt))
#' dir <- file.path(tempdir(), "est")
#' es_write_arc(dir, ev, px, mk, event_window = c(-5, 5),
#'              estimation_window = c(-130, -11), overwrite = TRUE)
#'
#' arc <- es_read_arc(dir)
#' arc$events
#' d <- do.call(es_data, arc)
#' es_test(es_fit(d), test = "t", window = c(-1, 1))
es_read_arc <- function(request, firm_data = NULL, market_data = NULL,
                        return_type = c("simple", "log")) {
  return_type <- match_choice(return_type, c("simple", "log"), "return_type")
  if (is.character(request) && length(request) == 1 && dir.exists(request)) {
    es_check(is.null(firm_data) && is.null(market_data),
             "`request` is a directory, so `firm_data` and `market_data` are not used.",
             fix = "Pass the three file paths, or only the directory.")
    f <- file.path(request, arc_files)
    request <- f[1]
    firm_data <- f[2]
    market_data <- f[3]
  }
  es_check(!is.null(firm_data) && !is.null(market_data),
           "`firm_data` and `market_data` are required.",
           fix = "Pass the firm and market price files, or a directory holding all three files.")
  rq <- arc_table(request, "request", 9L, date_col = 4L)
  fd <- arc_table(firm_data, "firm_data", 3L, date_col = 2L)
  md <- arc_table(market_data, "market_data", c(3L, 4L, 6L, 7L, 8L), date_col = 2L)

  ev <- arc_request(rq)
  ids <- unique(ev$market_id)
  multi <- length(ids) > 1
  roles <- arc_factor_roles[[as.character(ncol(md))]]
  # With several indices each one becomes an es_data() role, so it must not
  # take the name of another role or column.
  clash <- intersect(ids, if (multi) arc_reserved else c("date", roles))
  es_check(!length(clash), sprintf("Market id%s %s clash%s with es_data() roles or columns.",
                                   plural(length(clash)), fmt_vec(clash),
                                   if (length(clash) == 1) "es" else ""),
           fix = "Rename the index in the request and market files.")
  firms <- arc_prices(fd, "firm_data", unique(ev$firm))
  mkts <- arc_prices(md, "market_data", ids)

  # Market returns by date, one column per index; factors are date-level.
  dates <- sort(unique(mkts$date))
  mkey <- paste(mkts$id, as.integer(mkts$date))
  mdat <- tibble::tibble(date = dates)
  for (i in ids) mdat[[i]] <- mkts$ret[match(paste(i, as.integer(dates)), mkey)]
  for (j in seq_along(roles)) mdat[[roles[j]]] <- arc_factor(mkts, 3L + j, roles[j], dates)

  # A firm's own index; ambiguous when the request pairs it with several.
  pairs <- unique(ev[c("firm", "market_id")])
  own <- pairs$market_id[match(firms$id, pairs$firm)]
  own[firms$id %in% pairs$firm[duplicated(pairs$firm)]] <- NA
  returns <- tibble::tibble(firm = firms$id, date = firms$date, ret = firms$ret,
                            market = mkts$ret[match(paste(own, as.integer(firms$date)), mkey)])

  w <- unique(ev[c("event_start", "event_end", "estimation_start", "estimation_end")])
  common <- nrow(w) == 1
  fac <- c(if (multi) ids, setdiff(roles, "rf"))
  list(returns = returns, events = ev, market_data = mdat,
       market = if (!multi) ids,
       rf = if ("rf" %in% roles) "rf",
       factors = if (length(fac)) stats::setNames(fac, fac),
       market_by = if (multi) "market_id",
       event_id = "event_id", event_date = "event_date",
       estimation_window = if (common) c(w$estimation_start, w$estimation_end) else
         c("estimation_start", "estimation_end"),
       event_window = if (common) c(w$event_start, w$event_end) else c("event_start", "event_end"),
       return_type = return_type)
}

#' Write EventStudyTools abnormal return calculator files
#'
#' Writes events and closing prices as the three input files of the Abnormal
#' Return Calculator at [EventStudyTools](https://www.eventstudytools.com)
#' (EST), ready to upload: `01_RequestFile.csv`, `02_FirmData.csv` and
#' `03_MarketData.csv`. The format is described in [es_read_arc()], which
#' reads the files back.
#'
#' Only price rows of the firms and indices in `events` are written, and rows
#' with a missing price are left out because EST rejects them. Lines end in
#' CRLF; files are Latin-1 when every id can be written in it (EST expects
#' "standard", non-UTF-8 CSV) and UTF-8 otherwise. EST requires whole-number
#' event ids, event windows starting in -50 to 0 and ending in 0 to 50, and
#' an estimation window ending by day -1; events outside these limits are
#' written with a warning, since EST skips them.
#'
#' @param dir Directory to write to; created if needed.
#' @param events Data frame of events, one row per event.
#' @param prices Data frame of firm closing prices, one row per firm and date.
#' @param market_prices Data frame of index closing prices. Without a
#'   `market_id` column it is a single index, named by the one `market_id` of
#'   `events` or else `"market"`.
#' @param firm,date,price Column names of the firm id (in `events` and
#'   `prices`), the date and the closing price (in `prices` and
#'   `market_prices`).
#' @param market_id Column name of the index id in `events` and
#'   `market_prices`. If `events` lacks it, every event uses the only index.
#' @param event_date Column name of the event date in `events`.
#' @param event_id Column name of whole-number event ids. `NULL` uses the
#'   column `event_id` if present, else numbers the events `1..n`.
#' @param group Column name of the grouping variable. `NULL` uses the column
#'   `group` if present, else `"all"`, one group.
#' @param event_window,estimation_window Windows `c(start, end)` in trading
#'   days relative to the event, shared by all events. `NULL` takes each
#'   event's window from the columns `event_start`, `event_end` (or
#'   `estimation_start`, `estimation_end`) of `events`, as returned by
#'   [es_read_arc()], and otherwise uses the defaults of [es_data()],
#'   `c(-10, 10)` and `c(-250, -11)`.
#' @param date_format `"dmy"` (default, `DD.MM.YYYY`) or `"iso"`
#'   (`YYYY-MM-DD`).
#' @param overwrite If `FALSE` (default), existing files are an error.
#'
#' @return The three file paths, invisibly, named `request`, `firm_data` and
#'   `market_data`.
#' @references
#' EventStudyTools. Instructions for the event study calculators.
#' <https://www.eventstudytools.com/instructions-axc>
#' @seealso [es_read_arc()].
#' @family pipeline
#' @export
#' @examples
#' ev <- sim_events[1:3, ]
#' r <- sim_returns[sim_returns$firm %in% ev$firm, ]
#' px <- data.frame(firm = r$firm, date = r$date,
#'                  price = 100 * ave(1 + r$ret, r$firm, FUN = cumprod))
#' mk <- unique(sim_returns[c("date", "mkt")])
#' mk <- mk[order(mk$date), ]
#' # one index without an id column: named "market"
#' mk <- data.frame(date = mk$date, price = 50 * cumprod(1 + mk$mkt))
#' paths <- es_write_arc(file.path(tempdir(), "est_upload"), ev, px, mk,
#'                       event_window = c(-5, 5), overwrite = TRUE)
#' readLines(paths[["request"]])
#' readLines(paths[["firm_data"]], n = 2)
es_write_arc <- function(dir, events, prices, market_prices,
                         firm = "firm", date = "date", price = "price",
                         market_id = "market_id", event_date = "event_date",
                         event_id = NULL, group = NULL,
                         event_window = NULL, estimation_window = NULL,
                         date_format = c("dmy", "iso"), overwrite = FALSE) {
  quote_columns(c("firm", "date", "price", "market_id", "event_date", "event_id", "group"),
                list(events, prices, market_prices))
  es_check(is.character(dir) && length(dir) == 1 && !is.na(dir) && nzchar(dir),
           "`dir` must be a single directory path.", fix = "Use e.g. `dir = \"est_upload\"`.")
  check_data_frame(events, "events")
  check_data_frame(prices, "prices")
  check_data_frame(market_prices, "market_prices")
  for (a in c("firm", "date", "price", "market_id", "event_date")) check_string(get(a), a)
  for (a in c("event_id", "group")) check_string(get(a), a, null_ok = TRUE)
  date_format <- match_choice(date_format, c("dmy", "iso"), "date_format")
  check_columns(events, c(firm = firm, event_date = event_date), "events")
  check_columns(prices, c(firm = firm, date = date, price = price), "prices")
  check_columns(market_prices, c(date = date, price = price), "market_prices")
  n <- nrow(events)

  id <- arc_column(events, event_id, "event_id", seq_len(n))
  num <- suppressWarnings(as.numeric(as.character(id)))
  es_check(!anyNA(num) && all(num == round(num)) && !anyDuplicated(num),
           "EST needs unique whole-number event ids.",
           fix = "Number the events, e.g. `events$event_id <- seq_len(nrow(events))`, or drop the column.")
  grp <- as.character(arc_column(events, group, "group", rep("all", n)))
  es_check(!anyNA(grp), "The grouping variable has missing values.", type = "missing_value",
           fix = "Fill them, e.g. with \"other\".")
  ev_firm <- as.character(events[[firm]])
  es_check(!anyNA(ev_firm), sprintf("Column `%s` (`firm`) in `events` has missing ids.", firm),
           type = "missing_value", fix = "Remove events with missing firm ids.")
  ev_date <- arc_dates(events[[event_date]], "events", event_date)

  # Index per event and per market price row
  ev_mid <- if (market_id %in% names(events)) as.character(events[[market_id]])
  if (market_id %in% names(market_prices)) {
    mp_id <- as.character(market_prices[[market_id]])
  } else {
    u <- unique(ev_mid %||% "market")
    es_check(length(u) == 1,
             sprintf("`market_prices` has no `%s` column, but `events` names %d indices.", market_id, length(u)),
             type = "missing_column", fix = sprintf("Add a `%s` column to `market_prices`.", market_id))
    mp_id <- rep(u, nrow(market_prices))
  }
  if (is.null(ev_mid)) {
    u <- unique(mp_id)
    es_check(length(u) == 1,
             sprintf("`events` has no `%s` column, but `market_prices` holds %d indices.", market_id, length(u)),
             type = "missing_column", fix = sprintf("Add a `%s` column naming each event's index.", market_id))
    ev_mid <- rep(u, n)
  }
  es_check(!anyNA(ev_mid), "Some events have no market index.", type = "missing_value",
           fix = sprintf("Fill `events$%s`.", market_id))
  arc_known(ev_firm, as.character(prices[[firm]]), "Firm", "prices")
  arc_known(ev_mid, mp_id, "Market", "market_prices")
  txt <- c(as.character(id), ev_firm, ev_mid, grp)
  es_check(!any(grepl("[;\r\n\"]", txt)),
           "Ids and groups must not contain semicolons, quotes or line breaks.",
           fix = "Remove these characters; EST separates fields with `;`.")

  w <- arc_write_windows(events, event_window, estimation_window, as.character(id))
  fmt <- function(d) {
    u <- unique(d)
    format(u, if (date_format == "dmy") "%d.%m.%Y" else "%Y-%m-%d")[match(d, u)]
  }
  px <- arc_price_rows(as.character(prices[[firm]]), prices[[date]], prices[[price]],
                       "prices", price, unique(ev_firm))
  mp <- arc_price_rows(mp_id, market_prices[[date]], market_prices[[price]],
                       "market_prices", price, unique(ev_mid))
  num_txt <- function(x) trimws(formatC(x, digits = 15, format = "fg"))
  lines <- list(
    request = paste(as.character(id), ev_firm, ev_mid, fmt(ev_date), grp, w$event_start,
                    w$event_end, w$estimation_end, w$estimation_end - w$estimation_start + 1L,
                    sep = ";"),
    firm_data = paste(px$id, fmt(px$date), num_txt(px$price), sep = ";"),
    market_data = paste(mp$id, fmt(mp$date), num_txt(mp$price), sep = ";")
  )

  paths <- stats::setNames(file.path(dir, arc_files), names(arc_files))
  es_check(isTRUE(overwrite) || !any(file.exists(paths)),
           sprintf("%s already exist%s.", fmt_vec(basename(paths[file.exists(paths)])),
                   if (sum(file.exists(paths)) == 1) "s" else ""),
           fix = "Use `overwrite = TRUE` or another `dir`.")
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  # One encoding for all three files, so the ids still match at EST; only
  # ids and groups can hold non-ASCII text.
  latin <- !anyNA(iconv(enc2utf8(txt), "UTF-8", "latin1"))
  for (k in names(paths)) {
    out <- enc2utf8(paste0(lines[[k]], "\r\n", collapse = ""))
    if (latin) out <- iconv(out, "UTF-8", "latin1")
    writeBin(charToRaw(out), paths[[k]])
  }
  invisible(paths)
}

# ---------------------------------------------------------------------------

arc_files <- c(request = "01_RequestFile.csv", firm_data = "02_FirmData.csv",
               market_data = "03_MarketData.csv")

# Factor columns of the market file, by its number of columns.
arc_factor_roles <- list(`3` = character(), `4` = "rf", `6` = c("rf", "smb", "hml"),
                         `7` = c("rf", "smb", "hml", "umd"),
                         `8` = c("rf", "smb", "hml", "rmw", "cma"))

# Names a market id cannot take: es_data() columns and roles.
arc_reserved <- c("date", "market", "rf", "mktrf", "smb", "hml", "rmw", "cma", "umd", "ret",
                  "firm", "event_id", "event_time", "window", "volume")

# Character matrix of a file or data frame with `ncols` columns.
arc_table <- function(x, arg, ncols, date_col) {
  if (is.data.frame(x)) {
    check_data_frame(x, arg)
    es_check(ncol(x) %in% ncols,
             sprintf("`%s` has %d columns, not %s.", arg, ncol(x), paste(ncols, collapse = " or ")),
             fix = "Supply the EST columns in order; see ?es_read_arc.")
    cols <- lapply(x, function(v) {
      if (inherits(v, "POSIXt")) v <- posix_to_date(v)
      if (inherits(v, "Date")) format(v) else as.character(v)
    })
    return(matrix(unlist(cols, use.names = FALSE), nrow = nrow(x)))
  }
  es_check(is.character(x) && length(x) == 1 && !is.na(x) && file.exists(x),
           sprintf("`%s` must be a data frame or the path of an existing file.", arg),
           fix = "Check the path, or pass a data frame with the EST columns in order.")
  lines <- arc_lines(x)
  es_check(length(lines) > 0, sprintf("The `%s` file `%s` is empty.", arg, x))
  # strsplit drops trailing empty fields, so a trailing `;` is harmless (as at EST).
  fields <- strsplit(lines, ";", fixed = TRUE)
  n <- lengths(fields)
  bad <- which(n != n[1] | !n %in% ncols)
  es_check(!length(bad),
           sprintf("The `%s` file must have %s semicolon-separated columns on every line; line %d has %d.",
                   arg, paste(ncols, collapse = " or "), bad[1], n[bad[1]]),
           fix = "Separate fields with `;` (not `,`) and remove empty columns.")
  m <- matrix(gsub("^[\"[:space:]]+|[\"[:space:]]+$", "", unlist(fields)),
              ncol = n[1], byrow = TRUE)
  if (nrow(m) > 1 && grepl("[[:alpha:]]", m[1, date_col])) m <- m[-1, , drop = FALSE]
  m
}

# Lines of a text file in UTF-8 or Latin-1, without a byte-order mark.
arc_lines <- function(path) {
  raw <- readBin(path, "raw", file.size(path))
  if (length(raw) >= 3 && all(raw[1:3] == as.raw(c(0xef, 0xbb, 0xbf)))) raw <- raw[-(1:3)]
  txt <- rawToChar(raw)
  if (validUTF8(txt)) Encoding(txt) <- "UTF-8" else txt <- iconv(txt, "latin1", "UTF-8")
  lines <- strsplit(txt, "\r\n|\r|\n")[[1]]
  lines[nzchar(trimws(lines))]
}

arc_request <- function(rq) {
  id <- rq[, 1]
  es_check(!anyNA(rq[, 1:3]) && all(nzchar(rq[, 1:3])),
           "The request has empty event, firm or market ids.",
           type = "missing_value", fix = "Fill the first three columns on every line.")
  es_check(!anyDuplicated(id), sprintf("Duplicated event ids in the request: %s.",
                                       fmt_vec(unique(id[duplicated(id)]))),
           type = "duplicate", fix = "Give every request line its own event id.")
  what <- c("event window start", "event window end", "estimation window end", "estimation window length")
  win <- lapply(1:4, function(j) arc_whole(rq[, j + 5], id, what[j]))
  ev <- tibble::tibble(event_id = id, firm = rq[, 2],
                       event_date = arc_dates(rq[, 4], "request", "event date"),
                       group = rq[, 5], market_id = rq[, 3],
                       event_start = win[[1]], event_end = win[[2]],
                       estimation_start = win[[3]] - win[[4]] + 1L, estimation_end = win[[3]])
  arc_check_windows(ev, id, win[[4]])
  ev
}

arc_check_windows <- function(w, id, len = w$estimation_end - w$estimation_start + 1L) {
  bad <- function(cond, what, fix) {
    es_check(!any(cond), sprintf("%s for event%s %s.", what, plural(sum(cond)), fmt_vec(id[cond])),
             type = "window", fix = fix)
  }
  bad(len < 1, "The estimation window length is below 1", "Use a positive length, e.g. 120.")
  bad(w$event_start > w$event_end, "The event window starts after it ends",
      "Swap the start and end of the event window.")
  bad(w$estimation_end >= w$event_start, "The estimation window does not end before the event window",
      "End the estimation window before the event window starts, e.g. at -11 for an event window from -10.")
}

# Whole numbers from text, with the offending events named.
arc_whole <- function(x, id, what) {
  v <- suppressWarnings(as.numeric(x))
  bad <- is.na(v) | abs(v - round(v)) > 1e-8
  es_check(!any(bad), sprintf("The %s must be a whole number; event%s %s %s %s.", what,
                              plural(sum(bad)), fmt_vec(id[bad]),
                              if (sum(bad) == 1) "has" else "have", fmt_vec(unique(x[bad]), 3)),
           type = "column_type", fix = "Use whole trading days relative to the event, e.g. -10.")
  as.integer(round(v))
}

# Dates as DD.MM.YYYY or YYYY-MM-DD (or Date/POSIXct), invalid days are errors.
arc_dates <- function(x, arg, what) {
  if (inherits(x, "POSIXt")) x <- posix_to_date(x)
  if (inherits(x, "Date")) {
    es_check(!anyNA(x), sprintf("The %s in `%s` has missing values.", what, arg), type = "missing_value",
             fix = "Remove rows without a date.")
    return(x)
  }
  s <- trimws(as.character(x))
  u <- unique(s)
  rx_dmy <- "^([0-9]{1,2})\\.([0-9]{1,2})\\.([0-9]{4})$"
  rx_iso <- "^([0-9]{4})-([0-9]{1,2})-([0-9]{1,2})$"
  dmy <- grepl(rx_dmy, u)
  iso <- grepl(rx_iso, u)
  part <- function(a, b) ifelse(dmy, sub(rx_dmy, a, u), ifelse(iso, sub(rx_iso, b, u), NA))
  d <- ymd_date(part("\\3", "\\1"), part("\\2", "\\2"), part("\\1", "\\3"))[match(s, u)]
  bad <- is.na(d)
  es_check(!any(bad),
           sprintf("The %s in `%s` could not be read as a date, e.g. %s.", what, arg,
                   fmt_vec(unique(s[bad]), 3)),
           type = "column_type",
           fix = "Write dates as DD.MM.YYYY or YYYY-MM-DD; in Excel, store them as text rather than numbers.")
  d
}

# Prices from a character matrix, restricted to the ids in `keep`, with returns
# and any factor columns (by position).
arc_prices <- function(m, arg, keep) {
  id <- m[, 1]
  arc_known(keep, id, if (arg == "firm_data") "Firm" else "Market", arg)
  m <- m[id %in% keep, , drop = FALSE]
  d <- arc_dates(m[, 2], arg, "date")
  p <- arc_number(m[, 3], arg, "closing price")
  dup <- duplicated(paste(m[, 1], as.integer(d)))
  es_check(!any(dup), sprintf("`%s` has %d duplicated id-date rows, e.g. `%s` on %s.", arg, sum(dup),
                              m[dup, 1][1], format(d[dup][1])),
           type = "duplicate", fix = "Keep one closing price per id and day.")
  es_check(all(p > 0, na.rm = TRUE), sprintf("`%s` has closing prices of zero or below.", arg),
           type = "column_type", fix = "Correct or remove those rows; returns need positive prices.")
  o <- order(m[, 1], d)
  out <- data.frame(id = m[o, 1], date = d[o], ret = arc_price_returns(m[o, 1], p[o]),
                    stringsAsFactors = FALSE)
  for (j in seq_len(ncol(m))[-(1:3)]) {
    out[[paste0("v", j)]] <- arc_number(m[o, j], arg, "factor return")
  }
  out
}

# Simple returns between consecutive rows of the same id (rows sorted).
arc_price_returns <- function(id, p) {
  prev <- c(NA, p[-length(p)])
  prev[c(TRUE, id[-1] != id[-length(id)])] <- NA
  p / prev - 1
}

arc_number <- function(x, arg, what) {
  x[is.na(x) | toupper(x) %in% c("", "NA", "NULL", "NAN", ".")] <- NA
  comma <- !is.na(x) & !grepl(".", x, fixed = TRUE)
  x[comma] <- sub(",", ".", x[comma], fixed = TRUE)
  v <- suppressWarnings(as.numeric(x))
  bad <- !is.na(x) & is.na(v)
  es_check(!any(bad), sprintf("Some %s values in `%s` are not numbers, e.g. %s.", what, arg,
                              fmt_vec(unique(x[bad]), 3)),
           type = "column_type", fix = "Use plain numbers with a decimal point and no thousands separators.")
  v
}

# Date-level factor values; they must agree across the indices of a date.
arc_factor <- function(mkts, j, role, dates) {
  v <- mkts[[j]]
  ok <- !is.na(v)
  spread <- tapply(v[ok], as.integer(mkts$date[ok]), function(z) diff(range(z)))
  es_check(all(spread <= 1e-12),
           sprintf("The `%s` column of `market_data` differs across indices on the same date.", role),
           type = "duplicate", fix = "Use one value per date for every index, or one index per request.")
  v[ok][match(as.integer(dates), as.integer(mkts$date[ok]))]
}

arc_known <- function(need, have, what, arg) {
  miss <- setdiff(unique(need), have)
  es_check(!length(miss), sprintf("%s id%s %s of the events %s not in `%s`.", what,
                                  plural(length(miss)), fmt_vec(miss),
                                  if (length(miss) == 1) "is" else "are", arg),
           type = "unknown_id",
           fix = "Ids must match exactly (case and spaces) across the three files.")
}

# A column of `events`, the default column name if present, or a default.
arc_column <- function(events, col, default_col, default) {
  if (!is.null(col)) {
    check_columns(events, stats::setNames(col, default_col), "events")
    return(events[[col]])
  }
  if (default_col %in% names(events)) events[[default_col]] else default
}

arc_write_windows <- function(events, event_window, estimation_window, id) {
  pick <- function(win, arg, cols, default) {
    if (!is.null(win)) return(as.list(check_window(win, arg)))
    if (all(cols %in% names(events))) {
      return(lapply(cols, function(cl) arc_whole(as.character(events[[cl]]), id, sub("_", " ", cl))))
    }
    as.list(default)
  }
  ew <- pick(event_window, "event_window", c("event_start", "event_end"), c(-10L, 10L))
  esw <- pick(estimation_window, "estimation_window", c("estimation_start", "estimation_end"),
              c(-250L, -11L))
  n <- length(id)
  w <- data.frame(event_start = rep_len(ew[[1]], n), event_end = rep_len(ew[[2]], n),
                  estimation_start = rep_len(esw[[1]], n), estimation_end = rep_len(esw[[2]], n))
  arc_check_windows(w, id)
  out <- w$event_start < -50 | w$event_start > 0 | w$event_end < 0 | w$event_end > 50 |
    w$event_start == w$event_end | w$estimation_end > -1
  if (any(out)) {
    es_warn(sprintf(paste("EST will skip %d event%s whose windows are outside its limits",
                          "(event window from -50..0 to 0..50 and longer than one day;",
                          "estimation window ending by -1), e.g. event %s."),
                    sum(out), plural(sum(out)), id[out][1]))
  }
  w
}

# Price rows to write: ids in `keep`, missing prices dropped, sorted.
arc_price_rows <- function(id, date, price, arg, price_col, keep) {
  check_numeric_col(price, price_col, "price")
  ok <- id %in% keep & !is.na(price)
  out <- data.frame(id = id[ok], date = arc_dates(date[ok], arg, "date"), price = price[ok],
                    stringsAsFactors = FALSE)
  es_check(all(out$price > 0), sprintf("`%s` has prices of zero or below.", arg), type = "column_type",
           fix = "EST computes returns from prices, which must be positive.")
  dup <- duplicated(paste(out$id, as.integer(out$date)))
  es_check(!any(dup), sprintf("`%s` has %d duplicated id-date rows, e.g. `%s` on %s.", arg, sum(dup),
                              out$id[dup][1], format(out$date[dup][1])),
           type = "duplicate", fix = "Keep one closing price per id and day.")
  out[order(out$id, out$date), , drop = FALSE]
}
