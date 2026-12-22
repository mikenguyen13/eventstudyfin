#' Event-study tools for AI assistants (MCP server)
#'
#' `es_tools()` returns the package's main steps as tools an AI assistant
#' can call, and `es_mcp_server()` serves them over the Model Context
#' Protocol (MCP), so Claude, ChatGPT, Copilot, Cursor and any other MCP
#' client can run event studies in R for you. Each tool returns JSON.
#'
#' The tools:
#' \describe{
#'   \item{`es_event_study`}{Run an event study from tickers and event dates,
#'     with free Yahoo Finance prices and the exchange's index. Returns the
#'     test statistics, each event's CAR and any warnings.}
#'   \item{`es_event_study_prices`}{The same with prices the assistant
#'     supplies as CSV text, for example from another MCP server (EODHD,
#'     Massive, Alpha Vantage, a Yahoo server) or a file.}
#'   \item{`es_exchanges`}{The exchange profiles: hours, settlement, price
#'     limits, index and Yahoo ticker format, by country.}
#'   \item{`es_edgar_filings`}{Form 8-K and other filings of U.S. firms from
#'     SEC EDGAR, a free source of event dates (see [es_edgar_filings()]).}
#' }
#'
#' @section Connecting a client:
#' The server runs R through `Rscript`, which must be on the path. For
#' Claude Code:
#' ```
#' claude mcp add eventstudyfin -- Rscript -e "eventstudyfin::es_mcp_server()"
#' ```
#' For Claude Desktop and other clients that read an `mcpServers` file:
#' ```
#' {"mcpServers": {"eventstudyfin": {
#'   "command": "Rscript", "args": ["-e", "eventstudyfin::es_mcp_server()"]}}}
#' ```
#' Set `EDGAR_USER_AGENT` in the client's environment (or `~/.Renviron`)
#' for the EDGAR tool.
#'
#' @param tools The tools to serve. Default: all of `es_tools()`.
#' @param ... Passed to [mcptools::mcp_server()], e.g. `type = "http"`.
#' @param session_tools Also serve \pkg{mcptools}' tools that reach into
#'   your open R sessions? Off by default, so the assistant sees only the
#'   event-study tools.
#' @return `es_tools()`: a list of [ellmer::tool()] definitions, which an
#'   \pkg{ellmer} chat can also use directly with `chat$register_tools()`.
#'   `es_mcp_server()` runs until the client disconnects.
#' @export
#' @examples
#' \dontrun{
#' # As tools of an ellmer chat inside R
#' chat <- ellmer::chat_anthropic()
#' chat$register_tools(es_tools())
#' chat$chat("Did Apple's stock react to its 2024-05-02 earnings release?")
#'
#' # Call a tool yourself
#' tools <- es_tools()
#' names(tools) <- vapply(tools, function(t) t@name, "")
#' cat(tools$es_event_study(firms = "7203", event_dates = "2024-05-08", exchange = "XTKS"))
#' }
es_tools <- function() {
  es_check(has_pkg("ellmer") && has_pkg("jsonlite"), "es_tools() needs the ellmer and jsonlite packages.",
    type = "dependency", fix = "install.packages(c(\"ellmer\", \"jsonlite\"))"
  )
  t <- ellmer::type_array(ellmer::type_integer(), required = FALSE, description = paste(
    "Two trading days relative to the event (day 0), first and last."
  ))
  analysis <- list(
    model = ellmer::type_enum(c("market", "market_adjusted", "mean"), required = FALSE, description = paste(
      "Expected-return model. market: market model fitted on the estimation window (default).",
      "market_adjusted: firm return minus market return. mean: firm's mean return."
    )),
    window = t, estimation_window = t, event_window = t
  )
  list(
    ellmer::tool(
      mcp_event_study_yahoo,
      name = "es_event_study",
      description = paste(
        "Run a finance event study: abnormal returns of stocks around event dates, the cumulative abnormal",
        "return (CAR) of each event and standard test statistics (t, Patell, BMP, Kolari-Pynnonen, Corrado,",
        "generalized sign and rank). Downloads daily prices from Yahoo Finance (free). Defaults: market model,",
        "estimation window -250 to -11, event window -10 to 10, test window -1 to 1."
      ),
      arguments = c(list(
        firms = ellmer::type_array(ellmer::type_string(), description = paste(
          "Stock tickers, one per event. With `exchange`, local codes such as 7203 (Tokyo) or VCB (Ho Chi Minh)."
        )),
        event_dates = ellmer::type_array(ellmer::type_string(), description = paste(
          "Event dates as YYYY-MM-DD, one per firm, or one date for all firms."
        )),
        exchange = ellmer::type_string(required = FALSE, description = paste(
          "Exchange of all firms: a MIC or acronym such as XNYS, XTKS, HOSE or XLON. Sets the ticker suffix and",
          "the market index. Call es_exchanges to see them."
        )),
        market = ellmer::type_string(required = FALSE, description = paste(
          "Yahoo ticker of the market index. Default: the exchange's index, or the S&P 500 (^GSPC)."
        ))
      ), analysis),
      annotations = ellmer::tool_annotations(title = "Event study (Yahoo prices)", read_only_hint = TRUE)
    ),
    ellmer::tool(
      mcp_event_study_prices,
      name = "es_event_study_prices",
      description = paste(
        "Run a finance event study on daily prices you supply, for example from another data source or MCP",
        "server. Returns the test statistics, each event's cumulative abnormal return (CAR) and warnings."
      ),
      arguments = c(list(
        prices_csv = ellmer::type_string(paste(
          "CSV text with a header: firm,date,close (or adjusted), one row per firm and trading day, dates as",
          "YYYY-MM-DD. Give at least 260 trading days before each event."
        )),
        index_csv = ellmer::type_string("CSV text with a header: date,close for the market index, same days."),
        events_csv = ellmer::type_string("CSV text with a header: firm,event_date, one row per event.")
      ), analysis),
      annotations = ellmer::tool_annotations(title = "Event study (your prices)", read_only_hint = TRUE)
    ),
    ellmer::tool(
      function(country = NULL) mcp_json(es_exchanges(country)),
      name = "es_exchanges",
      description = paste(
        "Stock exchanges the package profiles: MIC, name, country, currency, time zone, trading hours, settlement",
        "days, daily price limit, main index, and the Yahoo index ticker and ticker suffix."
      ),
      arguments = list(country = ellmer::type_array(ellmer::type_string(), required = FALSE, description = paste(
        "ISO country codes such as US, JP, VN. Default: all."
      ))),
      annotations = ellmer::tool_annotations(title = "Exchange profiles", read_only_hint = TRUE)
    ),
    ellmer::tool(
      mcp_edgar,
      name = "es_edgar_filings",
      description = paste(
        "SEC EDGAR filings of U.S. listed firms, one row per Form 8-K item: filing date, acceptance time,",
        "event date the market could first react, and item code (2.02 results, 5.02 officer changes,",
        "1.01 material agreements, 8.01 other events). A free source of event dates."
      ),
      arguments = list(
        firms = ellmer::type_array(ellmer::type_string(), description = "Tickers or SEC CIK numbers."),
        forms = ellmer::type_array(ellmer::type_string(), required = FALSE, description = "Form types. Default 8-K."),
        items = ellmer::type_array(ellmer::type_string(), required = FALSE, description = paste(
          "Keep 8-K filings with any of these items, e.g. 2.02. Default: all."
        )),
        from = ellmer::type_string(required = FALSE, description = "First filing date, YYYY-MM-DD."),
        to = ellmer::type_string(required = FALSE, description = "Last filing date, YYYY-MM-DD.")
      ),
      annotations = ellmer::tool_annotations(title = "SEC EDGAR filings", read_only_hint = TRUE)
    )
  )
}

#' @rdname es_tools
#' @export
es_mcp_server <- function(tools = es_tools(), ..., session_tools = FALSE) {
  es_check(has_pkg("mcptools"), "es_mcp_server() needs the mcptools package.",
    type = "dependency", fix = "install.packages(\"mcptools\")"
  )
  mcptools::mcp_server(tools = tools, ..., session_tools = session_tools)
}

mcp_json <- function(x) {
  as.character(jsonlite::toJSON(x, auto_unbox = TRUE, dataframe = "rows", digits = I(6), na = "null", null = "null"))
}

mcp_event_study_yahoo <- function(firms, event_dates, exchange = NULL, market = NULL, model = "market",
                                  window = c(-1L, 1L), estimation_window = c(-250L, -11L),
                                  event_window = c(-10L, 10L)) {
  events <- data.frame(firm = as.character(firms), event_date = as.Date(event_dates))
  mcp_event_study(es_source_yahoo(market = market, exchange = exchange), events, model, window,
    estimation_window, event_window
  )
}

mcp_event_study_prices <- function(prices_csv, index_csv, events_csv, model = "market", window = c(-1L, 1L),
                                   estimation_window = c(-250L, -11L), event_window = c(-10L, 10L)) {
  # firm ids stay text, so codes such as 005930 keep their zeros
  read <- function(x) {
    firm <- "firm" %in% names(utils::read.csv(text = x, nrows = 1))
    utils::read.csv(text = x, colClasses = if (firm) c(firm = "character") else NA, strip.white = TRUE)
  }
  prices <- read(prices_csv)
  events <- read(events_csv)
  es_check(all(c("firm", "date") %in% names(prices)), "`prices_csv` needs the columns firm, date and close.")
  es_check(all(c("firm", "event_date") %in% names(events)), "`events_csv` needs the columns firm and event_date.")
  events$event_date <- as.Date(events$event_date)
  get <- function(symbol, from, to) prices[prices$firm == symbol, , drop = FALSE]
  src <- es_source_prices(get, utils::read.csv(text = index_csv), name = "supplied", label = "supplied prices")
  mcp_event_study(src, events, model, window, estimation_window, event_window)
}

# One event study, reported for an assistant: the tests over `window`, each
# event's CAR and the warnings, which say what to check before trusting it
mcp_event_study <- function(source, events, model, window, estimation_window, event_window) {
  warn <- character()
  res <- withCallingHandlers(
    {
      d <- es_data(
        events = events, source = source, estimation_window = as.integer(estimation_window),
        event_window = as.integer(event_window), quiet = TRUE
      )
      fit <- es_fit(d, model = model, quiet = TRUE)
      list(tests = es_test(fit, window = as.integer(window)), car = es_car(fit, window = as.integer(window)))
    },
    warning = function(w) {
      warn <<- c(warn, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  car <- res$car[intersect(c("firm", "event_id", "car", "sd_car", "scar", "p_value"), names(res$car))]
  mcp_json(list(
    model = model, window = as.integer(window), n_events = nrow(car), n_requested = nrow(events),
    tests = res$tests[c("test", "label", "n", "estimate", "statistic", "p_value", "pct_positive")],
    events = car, warnings = unique(warn)
  ))
}

mcp_edgar <- function(firms, forms = "8-K", items = NULL, from = NULL, to = NULL) {
  f <- es_edgar_filings(firms,
    forms = forms, items = items,
    from = if (!is.null(from)) as.Date(from), to = if (!is.null(to)) as.Date(to)
  )
  f$accepted <- format(f$accepted, "%Y-%m-%d %H:%M:%S %Z")
  mcp_json(f)
}
