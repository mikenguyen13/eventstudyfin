#' Build Fama-French style factors from stock-level data
#'
#' Constructs market, size, value, profitability, investment and momentum
#' factors from firm returns and sorting characteristics, following Fama and
#' French (1993, 2015): stocks are split at the median of `size` and at the
#' 30th/70th percentiles of each characteristic, value-weighted 2 x 3
#' portfolio returns are formed with *lagged* market capitalisation, and each
#' factor is a long-short combination of those portfolios. Use it for
#' markets without a published factor library, such as Vietnam (see
#' `vignette("complete-guide")`, Appendix A.2), instead of borrowing US factors.
#'
#' Timing is set by `characteristics`: each row says which group a firm
#' belongs to from `formation_date` until the next formation date of that
#' characteristic. The standard Fama-French timing (portfolios formed each
#' July from June size and fiscal-year t-1 accounting data over December
#' market equity) is the user's choice of `formation_date` and inputs; the
#' function only sorts and aggregates, so it works for annual
#' (size/value/profitability/investment) and monthly (momentum) schedules in
#' the same table.
#'
#' Factor definitions, with S/B small/big and L/M/H the 30/70 groups:
#' \itemize{
#'   \item `smb`: average over the available `bm`, `op`, `inv` sorts of
#'     mean(S portfolios) - mean(B portfolios) (Fama and French 2015); with
#'     none of them, small minus big from the size split alone.
#'   \item `hml`: (SH + BH)/2 - (SL + BL)/2 on `bm`.
#'   \item `rmw`: robust minus weak, the same on `op`.
#'   \item `cma`: conservative minus aggressive, (SL + BL)/2 - (SH + BH)/2 on `inv`.
#'   \item `umd`: up minus down, the same as `hml` on `mom` (Carhart 1997).
#'   \item `market`: value-weighted return of all stocks with a return and a
#'     lagged weight; `mktrf = market - rf`.
#' }
#'
#' @param returns Data frame of firm returns: `firm`, `date`, `ret` (simple,
#'   decimal) and `mktcap` (market capitalisation on that date, any units).
#'   The weight for date t is the firm's market cap on its previous
#'   observation, so no portfolio uses information from t.
#' @param characteristics Data frame with `firm`, `formation_date`, `size`
#'   and any of the characteristic columns named in `bm`, `op`, `inv`, `mom`.
#' @param rf Optional data frame with columns `date` and `rf` (per-period
#'   risk-free rate) to compute `mktrf`.
#' @param firm,date,ret,mktcap,formation_date,size Column names.
#' @param bm,op,inv,mom Column names in `characteristics` of book-to-market,
#'   operating profitability, investment and prior-return momentum, or `NULL`
#'   to skip that factor.
#' @param breakpoints Characteristic percentiles, default `c(0.3, 0.7)`.
#' @param size_breakpoint Size percentile, default `0.5` (median).
#' @param sort `"independent"` (characteristic breakpoints over all stocks,
#'   as in Fama and French 1993) or `"dependent"` (within each size group).
#' @param breakpoint_universe Optional logical column in `characteristics`
#'   marking the stocks used to compute breakpoints, the analogue of NYSE
#'   breakpoints (e.g. main-board stocks only). Default: all stocks.
#'
#' @return A tibble with one row per return date: `date`, `n_firms`,
#'   `market`, `rf` and `mktrf` (when `rf` is given), and one column per
#'   factor built. The names match the package's factor roles, so the result
#'   can be passed to [es_data()] as `market_data` directly.
#'
#' @references
#' Carhart, M. M. (1997). On persistence in mutual fund performance.
#' *Journal of Finance*, 52(1), 57-82.
#'
#' Fama, E. F., & French, K. R. (1993). Common risk factors in the returns on
#' stocks and bonds. *Journal of Financial Economics*, 33(1), 3-56.
#'
#' Fama, E. F., & French, K. R. (2015). A five-factor asset pricing model.
#' *Journal of Financial Economics*, 116(1), 1-22.
#' @family data sources
#' @export
#' @examples
#' set.seed(1)
#' firms <- sprintf("F%02d", 1:40)
#' dates <- seq(as.Date("2020-01-01"), by = "month", length.out = 36)
#' returns <- expand.grid(firm = firms, date = dates, stringsAsFactors = FALSE)
#' returns$ret <- rnorm(nrow(returns), 0.01, 0.08)
#' returns$mktcap <- exp(rnorm(nrow(returns), 5, 1))
#' july <- as.Date(c("2020-07-01", "2021-07-01", "2022-07-01"))
#' chars <- expand.grid(firm = firms, formation_date = july,
#'                      stringsAsFactors = FALSE)
#' chars$size <- exp(rnorm(nrow(chars), 5, 1))
#' chars$bm <- exp(rnorm(nrow(chars)))
#' f <- es_build_factors(returns, chars, bm = "bm")
#' head(f)
es_build_factors <- function(returns, characteristics, rf = NULL,
                             firm = "firm", date = "date", ret = "ret", mktcap = "mktcap",
                             formation_date = "formation_date", size = "size",
                             bm = NULL, op = NULL, inv = NULL, mom = NULL,
                             breakpoints = c(0.3, 0.7), size_breakpoint = 0.5,
                             sort = c("independent", "dependent"),
                             breakpoint_universe = NULL) {
  sort <- match_choice(sort, c("independent", "dependent"), "sort")
  check_data_frame(returns, "returns")
  check_data_frame(characteristics, "characteristics")
  check_columns(returns, c(firm = firm, date = date, ret = ret, mktcap = mktcap), "returns")
  chars <- c(bm = bm, op = op, inv = inv, mom = mom)
  check_columns(characteristics, c(firm = firm, formation_date = formation_date, size = size,
                                   chars, breakpoint_universe = breakpoint_universe),
                "characteristics")
  es_check(is.numeric(breakpoints) && length(breakpoints) == 2 && all(diff(c(0, breakpoints, 1)) > 0),
           "`breakpoints` must be two increasing percentiles strictly between 0 and 1.",
           fix = "Use e.g. `breakpoints = c(0.3, 0.7)`.")

  r <- data.frame(firm = as.character(returns[[firm]]),
                  date = as_date_strict(returns[[date]], date, "date"),
                  ret = returns[[ret]], mktcap = returns[[mktcap]], stringsAsFactors = FALSE)
  check_numeric_col(r$ret, ret, "ret")
  check_return_scale(r$ret, ret, "ret")
  r <- r[order(r$firm, r$date), , drop = FALSE]
  # value weight for date t: market cap at the firm's previous observation
  r$w <- stats::ave(r$mktcap, r$firm, FUN = function(x) c(NA, x[-length(x)]))
  r$w[!is.finite(r$w) | r$w <= 0] <- NA

  ch <- data.frame(firm = as.character(characteristics[[firm]]),
                   fdate = as_date_strict(characteristics[[formation_date]], formation_date,
                                          "formation_date"),
                   size = characteristics[[size]], stringsAsFactors = FALSE)
  ch$bp <- if (is.null(breakpoint_universe)) TRUE else characteristics[[breakpoint_universe]] %in% TRUE
  for (k in names(chars)) ch[[k]] <- characteristics[[chars[[k]]]]

  # Market factor: all stocks with a return and a lagged weight
  ok <- !is.na(r$ret) & !is.na(r$w)
  out <- data.frame(date = sort(unique(r$date[ok])))
  key <- match(r$date, out$date)
  out$n_firms <- as.vector(tapply(ok, key, sum))
  out$market <- vw(r$ret, r$w, ok, key, nrow(out))
  if (!is.null(rf)) {
    check_columns(rf, c(date = "date", rf = "rf"), "rf")
    out$rf <- rf$rf[match(out$date, as_date_strict(rf$date, "date", "rf$date"))]
    out$mktrf <- out$market - out$rf
  }

  # One 2 x 3 sort per characteristic, each on its own formation schedule
  smb <- list()
  for (k in names(chars)) {
    g <- sort_groups(ch, k, size_breakpoint, breakpoints, sort)
    p <- portfolio_returns(r, g, out$date)
    hi <- (p$S_H + p$B_H) / 2
    lo <- (p$S_L + p$B_L) / 2
    out[[k_factor[[k]]]] <- if (k == "inv") lo - hi else hi - lo
    if (k != "mom") smb[[k]] <- rowMeans(p[c("S_L", "S_M", "S_H")]) - rowMeans(p[c("B_L", "B_M", "B_H")])
  }
  out$smb <- if (length(smb)) rowMeans(do.call(cbind, smb)) else {
    p <- portfolio_returns(r, sort_groups(ch, NULL, size_breakpoint, breakpoints, sort), out$date)
    p$S - p$B
  }
  first <- c("date", "n_firms", "market", "rf", "mktrf", "smb")
  tibble::as_tibble(out[c(intersect(first, names(out)), setdiff(names(out), first))])
}

k_factor <- c(bm = "hml", op = "rmw", inv = "cma", mom = "umd")

# Value-weighted mean of x by group index `key` (1..n) over rows `ok`.
vw <- function(x, w, ok, key, n) {
  num <- tapply((x * w)[ok], factor(key[ok], seq_len(n)), sum)
  den <- tapply(w[ok], factor(key[ok], seq_len(n)), sum)
  as.vector(num / den)
}

# Portfolio label per firm and formation date for characteristic `k`
# ("S_L" ... "B_H"), or the size group alone when `k` is NULL.
sort_groups <- function(ch, k, size_bp, bps, sort) {
  use <- !is.na(ch$size) & (if (is.null(k)) TRUE else !is.na(ch[[k]]))
  ch <- ch[use, , drop = FALSE]
  q <- function(x, p, b) stats::quantile(x[b], p, na.rm = TRUE, names = FALSE)
  grp <- character(nrow(ch))
  for (ix in split(seq_len(nrow(ch)), ch$fdate)) {
    d <- ch[ix, , drop = FALSE]
    s <- ifelse(d$size <= q(d$size, size_bp, d$bp), "S", "B")
    if (is.null(k)) {
      grp[ix] <- s
      next
    }
    cut_at <- function(rows) {
      b <- q(d[[k]][rows], bps, d$bp[rows])
      c("L", "M", "H")[findInterval(d[[k]][rows], b, left.open = TRUE) + 1]
    }
    c3 <- character(nrow(d))
    if (sort == "independent") c3 <- cut_at(seq_len(nrow(d))) else
      for (sg in c("S", "B")) c3[s == sg] <- cut_at(which(s == sg))
    grp[ix] <- paste(s, c3, sep = "_")
  }
  data.frame(firm = ch$firm, fdate = ch$fdate, grp = grp, stringsAsFactors = FALSE)
}

# Value-weighted returns of each portfolio on each date. A return on date t
# belongs to the latest formation date on or before t.
portfolio_returns <- function(r, g, dates) {
  f <- sort(unique(g$fdate))
  fi <- findInterval(as.numeric(r$date), as.numeric(f))
  fd <- f[ifelse(fi > 0, fi, NA)]
  lab <- g$grp[match(paste(r$firm, as.numeric(fd)), paste(g$firm, as.numeric(g$fdate)))]
  key <- match(r$date, dates)
  ok <- !is.na(lab) & !is.na(r$ret) & !is.na(r$w) & !is.na(key)
  labs <- if (any(grepl("_", g$grp))) as.vector(outer(c("S", "B"), c("L", "M", "H"), paste, sep = "_")) else c("S", "B")
  as.data.frame(stats::setNames(lapply(labs, function(l) vw(r$ret, r$w, ok & lab == l, key, length(dates))),
                                labs))
}
