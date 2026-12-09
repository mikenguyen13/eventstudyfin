# Event-study tools for AI assistants (MCP server)

`es_tools()` returns the package's main steps as tools an AI assistant
can call, and `es_mcp_server()` serves them over the Model Context
Protocol (MCP), so Claude, ChatGPT, Copilot, Cursor and any other MCP
client can run event studies in R for you. Each tool returns JSON.

## Usage

``` r
es_tools()

es_mcp_server(tools = es_tools(), ..., session_tools = FALSE)
```

## Arguments

- tools:

  The tools to serve. Default: all of `es_tools()`.

- ...:

  Passed to
  [`mcptools::mcp_server()`](https://posit-dev.github.io/mcptools/reference/server.html),
  e.g. `type = "http"`.

- session_tools:

  Also serve mcptools' tools that reach into your open R sessions? Off
  by default, so the assistant sees only the event-study tools.

## Value

`es_tools()`: a list of
[`ellmer::tool()`](https://ellmer.tidyverse.org/reference/tool.html)
definitions, which an ellmer chat can also use directly with
`chat$register_tools()`. `es_mcp_server()` runs until the client
disconnects.

## Details

The tools:

- `es_event_study`:

  Run an event study from tickers and event dates, with free Yahoo
  Finance prices and the exchange's index. Returns the test statistics,
  each event's CAR and any warnings.

- `es_event_study_prices`:

  The same with prices the assistant supplies as CSV text, for example
  from another MCP server (EODHD, Massive, Alpha Vantage, a Yahoo
  server) or a file.

- `es_exchanges`:

  The exchange profiles: hours, settlement, price limits, index and
  Yahoo ticker format, by country.

- `es_edgar_filings`:

  Form 8-K and other filings of U.S. firms from SEC EDGAR, a free source
  of event dates (see
  [`es_edgar_filings()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_edgar_filings.md)).

## Connecting a client

The server runs R through `Rscript`, which must be on the path. For
Claude Code:

    claude mcp add eventstudyfin -- Rscript -e "eventstudyfin::es_mcp_server()"

For Claude Desktop and other clients that read an `mcpServers` file:

    {"mcpServers": {"eventstudyfin": {
      "command": "Rscript", "args": ["-e", "eventstudyfin::es_mcp_server()"]}}}

Set `EDGAR_USER_AGENT` in the client's environment (or `~/.Renviron`)
for the EDGAR tool.

## Examples

``` r
if (FALSE) { # \dontrun{
# As tools of an ellmer chat inside R
chat <- ellmer::chat_anthropic()
chat$register_tools(es_tools())
chat$chat("Did Apple's stock react to its 2024-05-02 earnings release?")

# Call a tool yourself
tools <- es_tools()
names(tools) <- vapply(tools, function(t) t@name, "")
cat(tools$es_event_study(firms = "7203", event_dates = "2024-05-08", exchange = "XTKS"))
} # }
```
