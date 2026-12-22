#' Fama-French factors from the Kenneth French data library
#'
#' Downloads factor returns with \pkg{frenchdata} and returns them as a
#' date-level table in the package's role names and units: `mktrf`, `smb`,
#' `hml`, `rmw`, `cma`, `umd`, `rf` and `market` (= `mktrf + rf`), all
#' converted from percent to decimals. Pass the result to [es_data()] as
#' `market_data`, or to a source's `factors`. [es_factors()] calls it for
#' the Fama-French part of any model.
#'
#' **Regions.** Besides the US factors, the library has factors for
#' developed markets as a whole, developed markets outside the US, Europe,
#' Japan, Asia Pacific outside Japan and North America (Fama and French
#' 2012, 2017), daily and monthly, and for emerging markets (monthly
#' five-factor and momentum only). These are US-dollar returns, and `rf` is
#' the US one-month Treasury bill rate, so pair them with stock returns in
#' US dollars ([es_convert_currency()]).
#'
#' The library is revised about monthly. With `cache`, each dataset is
#' downloaded once and read from disk afterwards; `refresh = TRUE` fetches
#' it again. Regional factors use the US one-month Treasury bill as `rf`,
#' as the library does. Emerging-market factors are monthly only and come
#' in the five-factor file. Values the library codes as missing (-99.99, -999)
#' become `NA`.
#'
#' @param dataset One or more of `"ff3_daily"`, `"ff5_daily"`,
#'   `"mom_daily"`, `"ff3_monthly"`, `"ff5_monthly"`, `"mom_monthly"`; several
#'   are merged by date. Monthly dates are month ends.
#' @param region `"US"` (default), `"Developed"`, `"Developed ex US"`,
#'   `"Europe"`, `"Japan"`, `"Asia Pacific ex Japan"`, `"North America"` or
#'   `"Emerging"`.
#' @param download Function taking a library dataset name and returning
#'   what [frenchdata::download_french_data()] returns. Replace it in tests.
#' @param cache `NULL` (default, nothing is stored) or a folder for cached
#'   downloads, such as [es_cache_dir()].
#' @param refresh Download again even when a cached copy exists?
#' @param region `"us"` (default), `"developed"`, `"developed_ex_us"`,
#'   `"europe"`, `"japan"`, `"asia_pacific_ex_japan"`, `"north_america"` or
#'   `"emerging"`.
#' @return A tibble with `date` and one column per role.
#' @references
#' French, K. R. Data Library.
#' <https://mba.tuck.dartmouth.edu/pages/faculty/ken.french/data_library.html>
#'
#' Fama, E. F., & French, K. R. (2012). Size, value, and momentum in
#' international stock returns. *Journal of Financial Economics*, 105(3),
#' 457-472.
#'
#' Fama, E. F., & French, K. R. (2017). International tests of a
#' five-factor asset pricing model. *Journal of Financial Economics*,
#' 123(3), 441-463.
#' @family data sources
#' @family factor libraries
#' @export
#' @examples
#' \dontrun{
#' ff <- es_french_factors(c("ff5_daily", "mom_daily"), cache = es_cache_dir())
#' d <- es_data(my_returns, my_events,
#'   market_data = ff, market = "market",
#'   rf = "rf", factors = es_factor_roles("ff6")
#' )
#' eu <- es_french_factors("ff3_daily", region = "Europe")
#' }
es_french_factors <- function(dataset = "ff3_daily", region = "US", download = NULL, cache = NULL,
                              refresh = FALSE) {
  region <- match_choice(region, names(french_regions), "region")
  for (d in dataset) match_choice(d, names(french_files), "dataset")
  names_map <- vapply(dataset, french_name, "", region = region)
  bad <- dataset[is.na(names_map)]
  es_check(!length(bad),
    sprintf("The French library has no %s file for region \"%s\".", fmt_vec(bad), region),
    fix = if (region == "Emerging") {
      "Use \"ff5_monthly\" or \"mom_monthly\": emerging factors are monthly, in the five-factor file."
    }
  )
  if (is.null(download)) {
    es_check(requireNamespace("frenchdata", quietly = TRUE),
      "es_french_factors() needs the frenchdata package.",
      type = "source",
      fix = "install.packages(\"frenchdata\")"
    )
    download <- frenchdata::download_french_data
  }
  # International momentum files call the factor WML
  roles <- c(
    "Mkt-RF" = "mktrf", SMB = "smb", HML = "hml", RMW = "rmw", CMA = "cma",
    Mom = "umd", WML = "umd", RF = "rf"
  )
  tabs <- lapply(dataset, function(d) {
    key <- paste0("french_", if (region != "US") paste0(region, "_"), d)
    raw <- cached(cache, key, refresh, function() {
      as.data.frame(suppressMessages(download(names_map[[d]]))$subsets$data[[1]])
    })
    x <- raw
    names(x) <- trimws(names(x))
    keep <- intersect(names(roles), names(x))
    out <- data.frame(date = french_date(x$date))
    out[roles[keep]] <- lapply(x[keep], function(v) {
      v <- as.numeric(v)
      ifelse(v <= -99.99, NA_real_, v / 100) # files quote percent and code missing as -99.99 or -999
    })
    out[!is.na(out$date), , drop = FALSE]
  })
  out <- merge_by_date(tabs)
  if (all(c("mktrf", "rf") %in% names(out))) out$market <- out$mktrf + out$rf
  tibble::as_tibble(out)
}

# Merge date-level tables; a column several tables share (mktrf, rf) keeps
# its first copy.
merge_by_date <- function(tabs) {
  out <- Reduce(function(a, b) {
    dup <- setdiff(intersect(names(a), names(b)), "date")
    merge(a, b[setdiff(names(b), dup)], by = "date", all = TRUE)
  }, tabs)
  out[order(out$date), , drop = FALSE]
}

# Library names: <prefix><region> <file>, with " [Daily]" for daily files.
french_files <- c(
  ff3_daily = "3 Factors", ff5_daily = "5 Factors", mom_daily = "Momentum Factor (Mom)",
  ff3_monthly = "3 Factors", ff5_monthly = "5 Factors", mom_monthly = "Momentum Factor (Mom)"
)
french_regions <- c(
  US = "", Developed = "Developed", "Developed ex US" = "Developed ex US", Europe = "European",
  Japan = "Japanese", "Asia Pacific ex Japan" = "Asia Pacific ex Japan",
  "North America" = "North American", Emerging = "Emerging"
)
french_name <- function(dataset, region) {
  daily <- grepl("_daily$", dataset)
  if (region == "Emerging" && (daily || startsWith(dataset, "ff3"))) {
    return(NA_character_)
  }
  file <- french_files[[dataset]]
  if (region == "US" && startsWith(dataset, "ff5")) file <- "5 Factors (2x3)"
  adj <- french_regions[[region]]
  name <- if (startsWith(dataset, "mom")) {
    trimws(paste(adj, file))
  } else {
    paste("Fama/French", trimws(paste(adj, file)))
  }
  if (daily) paste(name, "[Daily]") else name
}

# French dates are yyyymmdd (daily) or yyyymm (monthly, mapped to month end).
french_date <- function(x) {
  x <- trimws(as.character(x))
  d <- as.Date(x, format = "%Y%m%d")
  m <- nchar(x) == 6
  d[m] <- seq_month_end(as.Date(paste0(x[m], "01"), format = "%Y%m%d"))
  d
}
seq_month_end <- function(first) {
  nxt <- as.POSIXlt(first)
  nxt$mon <- nxt$mon + 1
  as.Date(nxt) - 1
}

#' Cache folder for downloaded data
#'
#' The standard per-user cache folder for eventstudyfin, from
#' [tools::R_user_dir()]. Pass it as `cache` to [es_french_factors()] or
#' [es_source_yahoo()] to keep downloads between sessions. Nothing is
#' written unless you do; delete the folder to clear the cache.
#'
#' @return The folder path. It may not exist yet.
#' @family data sources
#' @export
#' @examples
#' es_cache_dir()
es_cache_dir <- function() tools::R_user_dir("eventstudyfin", which = "cache")

# Read `key` from the cache folder, or run `fetch()` and store the result.
# No folder (NULL) means no caching, so nothing touches the user's disk
# unless they ask for it.
cached <- function(cache, key, refresh, fetch) {
  es_check(isTRUE(refresh) || isFALSE(refresh), "`refresh` must be TRUE or FALSE.")
  if (is.null(cache)) {
    return(fetch())
  }
  es_check(is.character(cache) && length(cache) == 1 && !is.na(cache), "`cache` must be a folder path.",
    fix = "Use e.g. `cache = es_cache_dir()`."
  )
  path <- file.path(cache, paste0(gsub("[^A-Za-z0-9_.-]", "_", key), ".rds"))
  if (!refresh && file.exists(path)) {
    return(readRDS(path))
  }
  out <- fetch()
  dir.create(cache, recursive = TRUE, showWarnings = FALSE)
  saveRDS(out, path)
  out
}

#' CRSP data source via a DBI connection (e.g. WRDS)
#'
#' An [es_source()] adapter that reads stock returns, a market return and
#' delisting returns through any \pkg{DBI} connection, such as the WRDS
#' PostgreSQL server. You create and own the connection; the adapter never
#' sees or stores credentials.
#'
#' **Formats.** `format = "siz"` reads the legacy tables (`crsp.dsf`,
#' `crsp.dsi`, `crsp.dsedelist`, `crsp.dsenames`, or their monthly `m*`
#' counterparts). Delisting returns are merged in as
#' \eqn{(1 + r)(1 + r_{dl}) - 1} on the delisting date, or in the delisting
#' month for monthly files (Shumway 1997), so delisted firms do not silently
#' drop out. `format = "ciz"` reads the flat file format 2.0 that replaced
#' it from 2025 (`crsp.dsf_v2` or `crsp.msf_v2`, and
#' `crsp.stksecurityinfohist`), whose returns already include delisting
#' returns. The CIZ format has no `vwretd` column, so with `"ciz"` the
#' market comes from `factors` (the `market` column of
#' [es_french_factors()] is the CRSP value-weighted return of eligible US
#' stocks) unless you name an `index_table`.
#'
#' **Sample filters.** With `common_stock = TRUE` (default) and
#' `exchanges = c("NYSE", "AMEX", "NASDAQ")`, an event is kept only if, on
#' its event date, the security is ordinary common stock of a US company
#' listed on one of those exchanges: share codes 10 and 11 and exchange
#' codes 1, 2 and 3 in the legacy format; share type `NS`, security type
#' `EQTY`, subtype `COM`, US incorporation, issuer type `ACOR` or `CORP`
#' and primary exchange `N`, `A` or `Q` in CIZ. Dropped events are counted
#' in a message. Set `common_stock = FALSE` and `exchanges = NULL` to skip
#' the filter.
#'
#' @param con A DBI connection, e.g. `DBI::dbConnect(RPostgres::Postgres(),
#'   host = "wrds-pgdata.wharton.upenn.edu", port = 9737, dbname = "wrds",
#'   sslmode = "require", user = Sys.getenv("WRDS_USER"))`.
#' @param stock_table,index_table,delist_table,names_table Table names.
#'   `NULL` uses the defaults for `format` and `frequency` described above.
#'   `delist_table` is not used with `"ciz"`.
#' @param market Column of `index_table` used as the market return
#'   (`"vwretd"` value-weighted, `"ewretd"` equal-weighted).
#' @param buffer_days Calendar days fetched before the first and after the
#'   last event. Default 420 for daily and 1900 (about five years) for
#'   monthly data.
#' @param factors Optional date-level factor table, e.g. from
#'   [es_french_factors()].
#' @param format `"siz"` (legacy, default) or `"ciz"` (flat file format 2.0).
#' @param frequency `"daily"` (default) or `"monthly"`.
#' @param common_stock Keep only events on ordinary common stock of US
#'   companies?
#' @param exchanges Exchanges an event firm must be listed on at the event
#'   date, any of `"NYSE"`, `"AMEX"`, `"NASDAQ"`; `NULL` for no restriction.
#' @return An `es_source`; `fetch(events)` needs `events` with `firm`
#'   (PERMNO) and `event_date`.
#' @references
#' Shumway, T. (1997). The delisting bias in CRSP data. *Journal of
#' Finance*, 52(1), 327-340.
#' @family data sources
#' @export
#' @examples
#' \dontrun{
#' con <- DBI::dbConnect(RPostgres::Postgres(),
#'   host = "wrds-pgdata.wharton.upenn.edu",
#'   port = 9737, dbname = "wrds", sslmode = "require",
#'   user = Sys.getenv("WRDS_USER")
#' )
#' ev <- data.frame(
#'   firm = c(14593, 10107),
#'   event_date = as.Date(c("2020-09-15", "2020-10-22"))
#' )
#' d <- es_data(events = ev, source = es_source_crsp(con))
#' # current CIZ tables, with the Fama-French market and factors
#' ff <- es_french_factors("ff3_daily", cache = es_cache_dir())
#' d <- es_data(
#'   events = ev, source = es_source_crsp(con, format = "ciz", factors = ff),
#'   rf = "rf", factors = c(smb = "smb", hml = "hml")
#' )
#' }
es_source_crsp <- function(con, stock_table = NULL, index_table = NULL, delist_table = NULL,
                           market = c("vwretd", "ewretd"), buffer_days = NULL, factors = NULL,
                           format = c("siz", "ciz"), frequency = c("daily", "monthly"),
                           common_stock = TRUE, exchanges = c("NYSE", "AMEX", "NASDAQ"),
                           names_table = NULL) {
  es_check(requireNamespace("DBI", quietly = TRUE), "es_source_crsp() needs the DBI package.",
    type = "source", fix = "install.packages(\"DBI\")"
  )
  market <- match_choice(market, c("vwretd", "ewretd"), "market")
  format <- match_choice(format, c("siz", "ciz"), "format")
  frequency <- match_choice(frequency, c("daily", "monthly"), "frequency")
  es_check(isTRUE(common_stock) || isFALSE(common_stock), "`common_stock` must be TRUE or FALSE.",
    type = "source"
  )
  for (e in exchanges) match_choice(e, c("NYSE", "AMEX", "NASDAQ"), "exchanges")
  daily <- frequency == "daily"
  ciz <- format == "ciz"
  f <- if (daily) "d" else "m"
  stock_table <- stock_table %||% if (ciz) sprintf("crsp.%ssf_v2", f) else sprintf("crsp.%ssf", f)
  index_table <- index_table %||% if (!ciz) sprintf("crsp.%ssi", f)
  delist_table <- delist_table %||% sprintf("crsp.%ssedelist", f)
  names_table <- names_table %||% if (ciz) "crsp.stksecurityinfohist" else sprintf("crsp.%ssenames", f)
  es_check(!is.null(index_table) || (!is.null(factors) && "market" %in% names(factors)),
    "The CIZ format has no market index column, so a market return is needed.",
    type = "source", fix = "Pass `factors = es_french_factors()`, or name an `index_table`."
  )
  buffer_days <- buffer_days %||% if (daily) 420L else 1900L
  # CIZ renamed the date and return columns
  cols <- if (!ciz) {
    c(date = "date", ret = "ret")
  } else if (daily) {
    c(date = "dlycaldt", ret = "dlyret")
  } else {
    c(date = "mthcaldt", ret = "mthret")
  }
  filter_on <- common_stock || length(exchanges) > 0
  es_source("crsp",
    label = "CRSP via DBI", version = "1.0.0",
    description = "CRSP returns, market index and delisting returns from a DBI connection.",
    fetch = function(events = NULL, ...) {
      es_check(!is.null(events), "The CRSP source needs `events` (firm = PERMNO, event_date).",
        type = "source", fix = "Pass `events =` to es_data()."
      )
      es_validate(events, "events")
      permno <- suppressWarnings(as.integer(events$firm))
      es_check(!anyNA(permno), "CRSP event `firm` values must be integer PERMNOs.", type = "source")
      ev_date <- as_date_strict(events$event_date, "event_date", "event_date")
      # PERMNOs are integers and dates are formatted by R, so the SQL is safe to build
      q <- function(sql) DBI::dbGetQuery(con, sql)
      if (filter_on) {
        ok <- crsp_universe(q, names_table, ciz, unique(permno), permno, ev_date, common_stock, exchanges)
        if (!all(ok)) {
          es_inform(sprintf(
            "CRSP filter: %d of %d event%s dropped (not %s at the event date).",
            sum(!ok), length(ok), plural(length(ok)),
            paste(
              c(
                if (common_stock) "US common stock",
                if (length(exchanges)) paste(exchanges, collapse = "/")
              ),
              collapse = " on "
            )
          ))
        }
        events <- events[ok, , drop = FALSE]
        permno <- permno[ok]
        ev_date <- ev_date[ok]
        es_check(length(permno) > 0, "No event passes the CRSP sample filters.",
          type = "source",
          fix = "Check the PERMNOs, or set `common_stock = FALSE` and `exchanges = NULL`."
        )
      }
      rng <- format(range(ev_date) + c(-1, 1) * buffer_days)
      ids <- paste(unique(permno), collapse = ", ")
      r <- q(sprintf(
        "SELECT permno, %s AS date, %s AS ret FROM %s WHERE permno IN (%s) AND %s BETWEEN '%s' AND '%s'",
        cols[["date"]], cols[["ret"]], stock_table, ids, cols[["date"]], rng[1], rng[2]
      ))
      r$date <- as.Date(r$date)
      r$ret <- as.numeric(r$ret)
      if (!ciz) {
        dl <- q(sprintf(
          "SELECT permno, dlstdt, dlret FROM %s WHERE permno IN (%s) AND dlret IS NOT NULL",
          delist_table, ids
        ))
        # monthly files date the delisting return by its month
        key <- function(d) format(as.Date(d), if (daily) "%Y-%m-%d" else "%Y-%m")
        k <- match(paste(r$permno, key(r$date)), paste(dl$permno, key(dl$dlstdt)))
        hit <- !is.na(k)
        r$ret[hit] <- (1 + ifelse(is.na(r$ret[hit]), 0, r$ret[hit])) * (1 + dl$dlret[k[hit]]) - 1
      }
      md <- if (!is.null(index_table)) {
        m <- q(sprintf(
          "SELECT date, %s AS market FROM %s WHERE date BETWEEN '%s' AND '%s'",
          market, index_table, rng[1], rng[2]
        ))
        data.frame(date = as.Date(m$date), market = as.numeric(m$market))
      }
      if (!is.null(factors)) {
        fac <- factors[if (is.null(md)) names(factors) else setdiff(names(factors), "market")]
        md <- if (is.null(md)) as.data.frame(fac) else merge(md, fac, by = "date", all.x = TRUE)
      }
      events$firm <- as.character(permno)
      list(
        returns = data.frame(firm = as.character(r$permno), date = r$date, ret = r$ret),
        events = events, market_data = md
      )
    }
  )
}

# TRUE for each event whose security, on its event date, is in the chosen
# universe; name histories give the share and exchange codes in force then.
crsp_universe <- function(q, names_table, ciz, ids, permno, ev_date, common_stock, exchanges) {
  sql_ids <- paste(ids, collapse = ", ")
  if (ciz) {
    nm <- q(sprintf(paste(
      "SELECT permno, secinfostartdt AS start, secinfoenddt AS stop, sharetype,",
      "securitytype, securitysubtype, usincflg, issuertype, primaryexch",
      "FROM %s WHERE permno IN (%s)"
    ), names_table, sql_ids))
    common <- nm$sharetype == "NS" & nm$securitytype == "EQTY" & nm$securitysubtype == "COM" &
      nm$usincflg == "Y" & nm$issuertype %in% c("ACOR", "CORP")
    exch <- nm$primaryexch %in% c(NYSE = "N", AMEX = "A", NASDAQ = "Q")[exchanges]
  } else {
    nm <- q(sprintf(
      "SELECT permno, namedt AS start, nameendt AS stop, shrcd, exchcd FROM %s WHERE permno IN (%s)",
      names_table, sql_ids
    ))
    common <- nm$shrcd %in% c(10, 11)
    exch <- nm$exchcd %in% c(NYSE = 1, AMEX = 2, NASDAQ = 3)[exchanges]
  }
  good <- (if (common_stock) common else TRUE) & (if (length(exchanges)) exch else TRUE)
  start <- as.Date(nm$start)
  stop <- as.Date(nm$stop)
  vapply(seq_along(permno), function(i) {
    any(good & nm$permno == permno[i] & start <= ev_date[i] & stop >= ev_date[i], na.rm = TRUE)
  }, logical(1))
}

#' Daily price data source from any provider
#'
#' An [es_source()] adapter built from two parts you choose: a function that
#' downloads one symbol's daily prices, and the market index. Use it to take
#' prices from any R package or web API, such as a country's exchange
#' package or a keyed data vendor, and to take the index from a different
#' place than the stocks when the stock provider has no index for that
#' market. [es_source_yahoo()] is this adapter with Yahoo Finance as `get`.
#' The article "Free stock market data for event studies" on the package
#' website lists sources market by market.
#'
#' Prices become simple close-to-close returns. Rows with a missing price
#' are dropped, so the next return spans the gap. A day the provider pads
#' with a stale close and zero volume, on the index or on every stock (two
#' or more), is dropped for the whole sample, since it is a holiday.
#'
#' @param get Function `(symbol, from, to)` returning a data frame with
#'   `date` and `adjusted` (or `close`), and optionally `volume`, for one
#'   symbol. `from` and `to` are dates.
#' @param market The market index: a symbol that `get` downloads, a data
#'   frame of index levels with `date` and `adjusted` (or `close`) from any
#'   source, or a function `(from, to)` returning such a data frame.
#' @param buffer_days Calendar days fetched before the first and after the
#'   last event.
#' @param cache `NULL` (default, nothing is stored) or a folder for cached
#'   downloads, such as [es_cache_dir()]. Each symbol and date range is
#'   stored once. An index given as a data frame or function is not cached.
#' @param refresh Download again even when a cached copy exists?
#' @param symbol Function turning a firm id of `events` into the symbol
#'   `get` expects, for example by adding an exchange suffix. Default: the id
#'   as it is.
#' @param name,label Name and label of the source, as in [es_source()].
#'   `name` also starts the names of cached files.
#' @return An `es_source`. Its `fetch(events)` needs `events` with `firm`
#'   and `event_date`.
#' @family data sources
#' @export
#' @examples
#' # Stock prices from a function, the index from a data frame
#' set.seed(1)
#' days <- seq(as.Date("2022-06-01"), by = "day", length.out = 900)
#' days <- days[format(days, "%u") < 6]
#' walk <- function(sd) 100 * cumprod(1 + stats::rnorm(length(days), 0, sd))
#' prices <- function(symbol, from, to) data.frame(date = days, adjusted = walk(0.02))
#' index <- data.frame(date = days, close = walk(0.01))
#' ev <- data.frame(firm = c("AAA", "BBB"), event_date = as.Date(c("2024-01-10", "2024-02-12")))
#' d <- es_data(events = ev, source = es_source_prices(prices, market = index), quiet = TRUE)
#' es_test(es_fit(d))
#'
#' \dontrun{
#' # Polish stocks from Yahoo, which has no Warsaw index, against WIG20
#' # levels saved from the exchange's index provider
#' wig20 <- read.csv("wig20.csv") # columns date, close
#' pl <- data.frame(firm = c("PKN", "PKO"), event_date = as.Date(c("2024-03-20", "2024-03-14")))
#' d_pl <- es_data(events = pl, source = es_source_yahoo(exchange = "XWAR", market = wig20))
#' }
es_source_prices <- function(get, market, buffer_days = 420L, cache = NULL, refresh = FALSE,
                             symbol = NULL, name = "prices", label = "Daily prices") {
  es_check(is.function(get), "`get` must be a function(symbol, from, to).",
    type = "source", fix = "It returns a data frame with `date` and `adjusted` (see ?es_source_prices)."
  )
  es_check(is_market_spec(market),
    "`market` must be an index symbol, a data frame of index levels or a function(from, to).",
    type = "source", fix = "See ?es_source_prices."
  )
  symbol <- symbol %||% identity
  es_source(name,
    label = label, version = "1.0.0",
    description = "Daily prices from a function you supply, with the market index from any source.",
    fetch = function(events = NULL, ...) {
      es_check(!is.null(events), sprintf("The %s source needs `events` (firm, event_date).", label),
        type = "source", fix = "Pass `events =` to es_data()."
      )
      es_validate(events, "events")
      rng <- range(as_date_strict(events$event_date, "event_date", "event_date")) + c(-1, 1) * buffer_days
      load <- function(s) {
        tidy_prices(cached(
          cache, paste(name, s, rng[1], rng[2], sep = "_"), refresh,
          function() get(s, rng[1], rng[2])
        ), s)
      }
      firms <- unique(as.character(events$firm))
      px <- lapply(firms, function(f) load(symbol(f)))
      idx <- if (is.character(market)) {
        load(market)
      } else {
        tidy_prices(if (is.function(market)) market(rng[1], rng[2]) else market, "the market index")
      }
      idx <- idx[idx$date >= rng[1] & idx$date <= rng[2], , drop = FALSE]
      # Some providers pad holidays with a stale close and no volume (Yahoo
      # does for the JSE and HOSE), and may give the index an old value that
      # day. A day on which the index, or every stock (two or more), shows no
      # volume and no price change is a holiday for the whole sample.
      stale <- function(p) as.character(p$date[p[["volume"]] %in% 0 & c(FALSE, diff(p$adjusted) == 0)])
      pad <- stale(idx)
      if (length(px) > 1 && all(vapply(px, function(p) "volume" %in% names(p), NA))) {
        seen <- table(unlist(lapply(px, function(p) as.character(p$date))))
        quiet <- table(unlist(lapply(px, stale)))
        pad <- c(pad, names(quiet)[quiet == seen[names(quiet)] & seen[names(quiet)] > 1])
      }
      rets <- function(p) {
        p <- p[!as.character(p$date) %in% pad, , drop = FALSE]
        data.frame(date = p$date[-1], ret = p$adjusted[-1] / p$adjusted[-nrow(p)] - 1)
      }
      r <- do.call(rbind, Map(function(f, p) {
        x <- rets(p)
        data.frame(firm = rep(f, nrow(x)), x)
      }, firms, px))
      rownames(r) <- NULL
      m <- rets(idx)
      list(returns = r, events = events, market_data = data.frame(date = m$date, market = m$ret))
    }
  )
}

is_market_spec <- function(x) {
  is.function(x) || is.data.frame(x) || (is.character(x) && length(x) == 1 && !is.na(x))
}

# One symbol's prices as the returns need them: a Date `date` and a numeric
# `adjusted`, sorted, without missing prices
tidy_prices <- function(p, what) {
  p <- as.data.frame(p)
  if (is.null(p[["adjusted"]])) p$adjusted <- p[["close"]]
  es_check(!is.null(p[["date"]]) && is.numeric(p$adjusted),
    sprintf("Prices for %s need a `date` column and a numeric `adjusted` or `close` column.", what),
    type = "source", fix = "Rename the columns of the download."
  )
  p$date <- as.Date(p$date)
  p <- p[!is.na(p$adjusted) & !is.na(p$date), , drop = FALSE]
  p[order(p$date), , drop = FALSE]
}

#' Yahoo Finance data source (free)
#'
#' An [es_source()] adapter that downloads adjusted daily closes from Yahoo
#' Finance with \pkg{quantmod} and computes simple returns, using an index
#' as the market. Yahoo covers most of the world's exchanges: with
#' `exchange` (see [es_exchange()]) the market defaults to the exchange's
#' Yahoo index and the exchange's Yahoo suffix is added to tickers that lack
#' it, so `firm = "7203"` with `exchange = "XTKS"` downloads `"7203.T"`.
#' Where Yahoo has no index for the exchange, give the index from another
#' source as `market` (see [es_source_prices()]).
#' Free and convenient for teaching and quick checks. For research, Yahoo
#' data have survivorship bias (delisted firms are missing) and occasional
#' errors, and Yahoo's terms limit automated use, so prefer a research
#' database.
#'
#' @param market The market index: a Yahoo ticker, a data frame of index
#'   levels (`date` and `adjusted` or `close`) or a function `(from, to)`
#'   returning one. Default: the Yahoo index of `exchange`, or the S&P 500
#'   (`"^GSPC"`).
#' @inheritParams es_source_prices
#' @param get Function `(symbol, from, to)` returning a data frame with
#'   `date` and `adjusted`. Default: \pkg{quantmod}. Replace it in tests.
#' @param exchange Optional exchange (MIC, acronym or [es_exchange()]) of
#'   all firms.
#' @return An `es_source`. Its `fetch(events)` needs `events` with `firm`
#'   (ticker) and `event_date`.
#' @family data sources
#' @export
#' @examples
#' \dontrun{
#' ev <- data.frame(
#'   firm = c("AAPL", "MSFT"),
#'   event_date = as.Date(c("2023-08-03", "2023-07-25"))
#' )
#' d <- es_data(events = ev, source = es_source_yahoo(cache = es_cache_dir()))
#'
#' # Tokyo: Toyota and Sony against the Nikkei 225
#' jp <- data.frame(firm = c("7203", "6758"), event_date = as.Date(c("2024-05-08", "2024-05-14")))
#' d_jp <- es_data(events = jp, source = es_source_yahoo(exchange = "XTKS"))
#' }
es_source_yahoo <- function(market = NULL, buffer_days = 420L, get = NULL, cache = NULL,
                            refresh = FALSE, exchange = NULL) {
  ex <- if (!is.null(exchange)) es_exchange(exchange)
  market <- market %||% if (is.null(ex)) "^GSPC" else ex$yahoo_index
  es_check(!(is.atomic(market) && length(market) == 1 && is.na(market)),
    sprintf("Yahoo has no index for %s.", ex$mic),
    type = "source",
    fix = "Pass the index as `market`: a data frame of index levels from another source, or a function(from, to)."
  )
  suffix <- if (is.null(ex) || is.na(ex$yahoo_suffix)) "" else ex$yahoo_suffix
  # A ticker that already names its Yahoo market keeps it: a KOSDAQ stock
  # (247540.KQ) in a Korea Exchange sample, or a foreign listing in a mixed one
  known <- setdiff(toupper(c(stats::na.omit(es_exchanges()$yahoo_suffix), ".TWO")), "")
  # Yahoo writes share classes with a hyphen (BT.A is BT-A.L) and drops the
  # trailing dot of two-letter London codes (BP. is BP.L)
  ticker <- function(s) {
    end <- toupper(regmatches(s, regexpr("\\.[A-Za-z]+$", s)))
    if (!nzchar(suffix) || length(intersect(end, known))) return(s)
    paste0(gsub(".", "-", sub("\\.$", "", s), fixed = TRUE), suffix)
  }
  if (is.null(get)) {
    get <- function(symbol, from, to) {
      es_check(requireNamespace("quantmod", quietly = TRUE), "es_source_yahoo() needs the quantmod package.",
        type = "source", fix = "install.packages(\"quantmod\")"
      )
      x <- quantmod::getSymbols(symbol, src = "yahoo", from = from, to = to, auto.assign = FALSE)
      data.frame(
        date = as.Date(zoo::index(x)), adjusted = as.numeric(quantmod::Ad(x)), volume = as.numeric(quantmod::Vo(x))
      )
    }
  }
  src <- es_source_prices(get, market,
    buffer_days = buffer_days, cache = cache, refresh = refresh,
    symbol = ticker, name = "yahoo", label = "Yahoo Finance"
  )
  src$description <- "Adjusted daily closes from Yahoo Finance (free, survivorship-biased)."
  src
}
