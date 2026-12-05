#' Find calendar dates in text
#'
#' Extracts calendar dates from free text such as press releases or news,
#' in the spirit of the Event Date Identifier (EDI) of EventStudyTools: a
#' set of regular expressions, one per date format, whose matches are parsed
#' and checked. Use it to locate candidate event dates, then confirm them.
#'
#' Formats (all need a four-digit year):
#' * `"iso"`: `2021-03-05`.
#' * `"dot"`: `05.03.2021`, day first.
#' * `"slash"`: `03/05/2021`, month first or day first as set by `order`.
#' * `"month_day"`: `March 5, 2021`, `Mar. 5th 2021`.
#' * `"day_month"`: `5 March 2021`, `5th of March, 2021`, `05-Mar-2021`.
#'
#' Month names are English, full or abbreviated (`Sept` included), in any
#' case. Any format may start with a day of the week (`Friday, March 5,
#' 2021`), which is then part of `match` but is not checked against the
#' date. Impossible dates such as `31.02.2020` are dropped. When matches
#' overlap, the one starting first (then the longest) is kept.
#'
#' @param text Character vector, one document per element.
#' @param formats Formats to look for; see Details.
#' @param order How to read `"slash"` dates: `"mdy"` (default, US) or
#'   `"dmy"`.
#' @param doc_id Optional document ids, one per element of `text`. Default:
#'   `names(text)`, else `1, 2, ...`.
#'
#' @return A tibble with one row per date found, in document and text order:
#'   `doc_id`, `match` (the matched text), `date` (Date), `start` and `end`
#'   (character positions of the match in its document) and `format`.
#' @seealso [es_content_analysis()], [es_surprise()].
#' @family text
#' @export
#' @examples
#' es_find_dates(c(
#'   a = "The merger was announced on Friday, March 5, 2021 and closed 2021-06-30.",
#'   b = "Ad-hoc Mitteilung vom 05.03.2021; Hauptversammlung am 31.02.2021.",
#'   c = "Filed 04/01/2021 (5th of April, 2021)."
#' ))
#' es_find_dates("Filed 04/01/2021", order = "dmy")
es_find_dates <- function(text, formats = c("iso", "dot", "slash", "month_day", "day_month"),
                          order = c("mdy", "dmy"), doc_id = NULL) {
  text <- check_text(text)
  doc_id <- check_doc_id(doc_id, text)
  pats <- date_patterns()
  es_check(is.character(formats) && length(formats) > 0 && all(formats %in% names(pats)),
           sprintf("`formats` must be one or more of %s.", fmt_vec(names(pats))),
           fix = "Use e.g. `formats = c(\"iso\", \"month_day\")`.")
  order <- match_choice(order, c("mdy", "dmy"), "order")
  h <- do.call(rbind, lapply(unique(formats), function(f) date_matches(text, pats[[f]], f, order)))
  h <- h[!is.na(h$date), , drop = FALSE]
  h <- h[order(h$doc, h$start, h$start - h$end), , drop = FALSE]
  keep <- logical(nrow(h))
  last_doc <- 0L
  last_end <- 0L
  for (i in seq_len(nrow(h))) {
    if (h$doc[i] != last_doc) {
      last_doc <- h$doc[i]
      last_end <- 0L
    }
    if (h$start[i] > last_end) {
      keep[i] <- TRUE
      last_end <- h$end[i]
    }
  }
  h <- h[keep, , drop = FALSE]
  tibble::tibble(doc_id = doc_id[h$doc], match = h$match, date = h$date,
                 start = h$start, end = h$end, format = h$format)
}

# One regular expression per format, with named groups y, m (number) or
# mon (name), d, and for slash dates a, b.
date_patterns <- function() {
  wd <- paste0("(?:\\b(?i:monday|tuesday|wednesday|thursday|friday|saturday|sunday|",
               "mon|tues|tue|wed|thurs|thur|thu|fri|sat|sun)\\b\\.?,?\\s+)?")
  # full names first, so "March" is not cut to "Mar"
  months <- c(tolower(month.name), "jan", "feb", "mar", "apr", "jun", "jul", "aug", "sept", "sep",
              "oct", "nov", "dec")
  mon <- paste0("\\b(?<mon>(?i:", paste(months, collapse = "|"), "))\\b\\.?")
  ord <- "(?i:st|nd|rd|th)?"
  p <- c(iso = "(?<![\\d.\\-/])(?<y>\\d{4})-(?<m>\\d{1,2})-(?<d>\\d{1,2})(?!\\d)",
         dot = "(?<![\\d.])(?<d>\\d{1,2})\\.(?<m>\\d{1,2})\\.(?<y>\\d{4})(?!\\d)",
         slash = "(?<![\\d/])(?<a>\\d{1,2})/(?<b>\\d{1,2})/(?<y>\\d{4})(?![\\d/])",
         month_day = paste0(mon, "\\s+(?<d>\\d{1,2})", ord, "\\b,?\\s+(?<y>\\d{4})(?!\\d)"),
         day_month = paste0("(?<![\\d.])(?<d>\\d{1,2})", ord, "(?:\\s+(?i:of\\s+)?|-)", mon,
                            "(?:,?\\s+|-)(?<y>\\d{4})(?!\\d)"))
  stats::setNames(paste0(wd, p), names(p))
}

# Matches of one format: doc index, text, positions and parsed date.
date_matches <- function(text, pattern, format, order) {
  m <- gregexpr(pattern, text, perl = TRUE)
  rows <- lapply(seq_along(m), function(i) {
    s <- m[[i]]
    if (is.na(s[1]) || s[1] == -1L) return(NULL)
    end <- s + attr(s, "match.length") - 1L
    cs <- attr(s, "capture.start")
    cl <- attr(s, "capture.length")
    g <- function(nm) substring(text[i], cs[, nm], cs[, nm] + cl[, nm] - 1L)
    nm <- colnames(cs)
    mo <- if ("mon" %in% nm) match(substr(tolower(g("mon")), 1, 3), tolower(month.abb)) else
      if ("m" %in% nm) g("m") else if (order == "mdy") g("a") else g("b")
    dy <- if ("d" %in% nm) g("d") else if (order == "mdy") g("b") else g("a")
    data.frame(doc = i, match = substring(text[i], s, end), date = ymd_date(g("y"), mo, dy),
               start = as.integer(s), end = as.integer(end), format = format,
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  if (is.null(out)) {
    out <- data.frame(doc = integer(), match = character(), date = as.Date(character()),
                      start = integer(), end = integer(), format = character(),
                      stringsAsFactors = FALSE)
  }
  out
}

# Date from year, month and day; NA when the day does not exist.
ymd_date <- function(y, m, d) {
  y <- suppressWarnings(as.integer(y))
  m <- suppressWarnings(as.integer(m))
  d <- suppressWarnings(as.integer(d))
  out <- as.Date(sprintf("%04d-%02d-%02d", y, m, d), format = "%Y-%m-%d")
  # some platforms roll 31 February over to March instead of failing
  lt <- as.POSIXlt(out)
  ok <- !is.na(out)
  ok[ok] <- lt$mon[ok] + 1L == m[ok] & lt$mday[ok] == d[ok]
  out[!ok] <- NA
  out
}

#' Dictionary-based content analysis of text
#'
#' Counts dictionary terms in each document, in the spirit of the
#' computer-aided text analysis (CATA) of EventStudyTools and of
#' dictionary methods in finance (Tetlock 2007; Loughran and McDonald 2011).
#' The counts or shares can serve as event characteristics, e.g. the tone of
#' an announcement, for [es_split()] or [es_cross_section()].
#'
#' @section Tokenisation:
#' Curly apostrophes become straight ones and, with `ignore_case = TRUE`,
#' text and terms are lower-cased. A word is then a maximal run of letters
#' and digits (any script), joined by internal apostrophes or hyphens:
#' `don't` and `year-end` are one word each, while `U.S.` is the two words
#' `u` and `s`, and `3.5%` is `3` and `5`. All other characters separate
#' words. Terms are split into words by the same rule, so a term matches the
#' text as it is tokenised.
#'
#' @section Dictionary terms:
#' * A word, `"profit"`, matches that word only.
#' * A wildcard, `"profit*"`, where `*` stands for any (possibly empty) run of
#'   characters within a word: `profit`, `profits`, `profitable`. `*` may
#'   appear anywhere in a word.
#' * A phrase, `"net income"`, matches consecutive words.
#' * A proximity term, `"income{1,7}increase*"` (EventStudyTools syntax),
#'   counts pairs of positions where the two parts occur within 1 to 7 words
#'   of each other: the distance from the last word of one part to the first
#'   word of the other, so adjacent words are 1 apart. As at
#'   EventStudyTools, either part may come first unless `ordered = TRUE`,
#'   which requires the second part to follow the first (`{1,1}` is then a
#'   phrase). Each part may be a word, wildcard or phrase, and each pair of
#'   positions is counted once.
#'
#' A category's count is the sum of the counts of its distinct terms, so
#' overlapping terms in one category (`"profit"` and `"profit*"`) count a
#' word twice.
#'
#' @param text Character vector, one document per element.
#' @param dictionary Named list of categories, each a character vector of
#'   terms (see "Dictionary terms"); a named character vector is read as one
#'   term per element.
#' @param doc_id Optional document ids, one per element of `text`. Default:
#'   `names(text)`, else `1, 2, ...`.
#' @param ignore_case If `TRUE` (default), matching ignores case.
#' @param ordered If `TRUE`, the second part of a proximity term must follow
#'   the first. Default `FALSE`: either order.
#'
#' @return A tibble with one row per document: `doc_id`, `n_words`, one
#'   count column per category and one `<category>_share` column, the count
#'   divided by `n_words` (`NA` for a document without words). For
#'   single-word terms the share is the share of words in the category.
#'
#' @references
#' Loughran, T., & McDonald, B. (2011). When is a liability not a liability?
#' Textual analysis, dictionaries, and 10-Ks. *Journal of Finance*, 66(1),
#' 35-65.
#'
#' Tetlock, P. C. (2007). Giving content to investor sentiment: The role of
#' media in the stock market. *Journal of Finance*, 62(3), 1139-1168.
#' @seealso [es_find_dates()], [es_surprise()].
#' @family text
#' @export
#' @examples
#' news <- c(
#'   n1 = "Net income increased 12%; the profit outlook improved.",
#'   n2 = "Income fell. Analysts expect the decline in profitability to continue.",
#'   n3 = "The company did not increase its net income."
#' )
#' dict <- list(
#'   positive = c("increase*", "improv*", "profit*"),
#'   negative = c("fell", "declin*"),
#'   income_up = "income{1,3}increase*",
#'   net_income = "net income"
#' )
#' es_content_analysis(news, dict)
#' es_content_analysis(news, dict["income_up"], ordered = TRUE)
es_content_analysis <- function(text, dictionary, doc_id = NULL, ignore_case = TRUE,
                                ordered = FALSE) {
  text <- check_text(text)
  doc_id <- check_doc_id(doc_id, text)
  es_check(isTRUE(ignore_case) || isFALSE(ignore_case), "`ignore_case` must be TRUE or FALSE.")
  es_check(isTRUE(ordered) || isFALSE(ordered), "`ordered` must be TRUE or FALSE.")
  dict <- check_dictionary(dictionary)
  if (ignore_case) text <- tolower(text)
  tok <- text_tokens(text)
  n_words <- lengths(tok, use.names = FALSE)
  words <- unlist(tok, use.names = FALSE)
  doc <- rep.int(seq_along(tok), n_words)
  terms <- unique(unlist(dict, use.names = FALSE))
  parsed <- lapply(terms, parse_term, ignore_case = ignore_case)
  # each distinct word pattern is matched against the corpus once
  pats <- unique(unlist(lapply(parsed, `[[`, "sides")))
  hit <- lapply(stats::setNames(pats, pats), function(p) {
    if (grepl("*", p, fixed = TRUE)) grepl(paste0("^", gsub("*", ".*", p, fixed = TRUE), "$"), words, perl = TRUE) else
      words == p
  })
  by_term <- matrix(vapply(parsed, count_term, numeric(length(text)), hit = hit, doc = doc,
                           n_docs = length(text), ordered = ordered),
                    nrow = length(text))
  counts <- vapply(dict, function(t) rowSums(by_term[, match(unique(t), terms), drop = FALSE]),
                   numeric(length(text)))
  counts <- matrix(counts, nrow = length(text), dimnames = list(NULL, names(dict)))
  share <- counts / ifelse(n_words > 0, n_words, NA)
  colnames(share) <- paste0(names(dict), "_share")
  out <- tibble::tibble(doc_id = doc_id, n_words = n_words)
  for (k in names(dict)) out[[k]] <- as.integer(counts[, k])
  for (k in colnames(share)) out[[k]] <- share[, k]
  out
}

# Words of each document; see the Tokenisation section.
text_tokens <- function(text, wildcard = FALSE) {
  text <- gsub("\u2019", "'", text, fixed = TRUE)
  w <- if (wildcard) "[\\p{L}\\p{N}*]" else "[\\p{L}\\p{N}]"
  m <- gregexpr(sprintf("%s+(?:['\\-]%s+)*", w, w), text, perl = TRUE)
  out <- regmatches(text, m)
  out[is.na(text)] <- list(character())
  out
}

# A term as a list of one or two parts (each a vector of word patterns)
# and, for proximity terms, the distance bounds.
parse_term <- function(term, ignore_case) {
  t0 <- if (ignore_case) tolower(term) else term
  rx <- "^([^{}]*)\\{\\s*([0-9]+)\\s*,\\s*([0-9]+)\\s*\\}([^{}]*)$"
  lo <- hi <- NA_integer_
  sides <- t0
  if (grepl("[{}]", t0)) {
    es_check(grepl(rx, t0), sprintf("Malformed proximity term `%s`.", term), type = "dictionary",
             fix = "Write `word1{min,max}word2`, e.g. `income{1,7}increase*`, with one pair of braces.")
    p <- regmatches(t0, regexec(rx, t0))[[1]]
    sides <- p[c(2, 5)]
    lo <- as.integer(p[3])
    hi <- as.integer(p[4])
    es_check(lo >= 1 && hi >= lo,
             sprintf("In `%s`, the distance bounds must satisfy 1 <= min <= max.", term),
             type = "dictionary",
             fix = "Distances count words from one part to the other; adjacent words are 1 apart.")
  }
  parts <- text_tokens(sides, wildcard = TRUE)
  es_check(all(lengths(parts) > 0), sprintf("Term `%s` has a part without words.", term),
           type = "dictionary", fix = "Use letters or digits on both sides of `{min,max}`.")
  list(sides = parts, lo = lo, hi = hi)
}

count_term <- function(term, hit, doc, n_docs, ordered) {
  st <- lapply(term$sides, function(s) phrase_starts(hit[s], doc))
  if (length(st) == 1) return(as.numeric(tabulate(doc[st[[1]]], nbins = n_docs)))
  k <- lengths(term$sides)
  a_all <- which(st[[1]])
  b_all <- which(st[[2]])
  out <- numeric(n_docs)
  for (d in intersect(doc[a_all], doc[b_all])) {
    a <- a_all[doc[a_all] == d]
    b <- b_all[doc[b_all] == d]
    pr <- pairs_within(a, a + k[1] - 1L, b, term$lo, term$hi)
    if (!ordered) pr <- rbind(pr, pairs_within(b, b + k[2] - 1L, a, term$lo, term$hi)[, 2:1, drop = FALSE])
    out[d] <- length(unique(paste(pmin(pr[, 1], pr[, 2]), pmax(pr[, 1], pr[, 2]))))
  }
  out
}

# Logical: a phrase (one hit vector per word) starts at this position.
phrase_starts <- function(h, doc) {
  n <- length(doc)
  shift <- function(x, s, fill) if (s >= n) rep(fill, n) else c(x[-seq_len(s)], rep(fill, s))
  st <- h[[1]]
  for (j in seq_along(h)[-1]) st <- st & shift(h[[j]], j - 1L, FALSE)
  k <- length(h)
  if (k > 1) st <- st & shift(doc, k - 1L, -1L) == doc
  st
}

# Pairs (a, b) with b starting lo..hi words after the end of a.
pairs_within <- function(a, a_end, b, lo, hi) {
  g <- outer(a_end, b, function(x, y) y - x)
  ix <- which(g >= lo & g <= hi, arr.ind = TRUE)
  cbind(a[ix[, 1]], b[ix[, 2]])
}

check_dictionary <- function(dictionary) {
  if (is.character(dictionary) && !is.null(names(dictionary))) {
    dictionary <- split(unname(dictionary), factor(names(dictionary), unique(names(dictionary))))
  }
  nm <- names(dictionary)
  es_check(is.list(dictionary) && length(dictionary) > 0 && !is.null(nm) && !anyNA(nm) && all(nzchar(nm)),
           "`dictionary` must be a named list of character vectors, one per category.",
           type = "dictionary",
           fix = "Use e.g. `list(positive = c(\"gain*\", \"profit*\"), negative = \"loss*\")`.")
  es_check(!anyDuplicated(nm), sprintf("Category names must be unique; %s repeat.",
                                       fmt_vec(unique(nm[duplicated(nm)]))), type = "dictionary")
  ok <- vapply(dictionary, function(t) {
    is.character(t) && length(t) > 0 && !anyNA(t) && all(nzchar(trimws(t)))
  }, TRUE)
  es_check(all(ok), sprintf("Categor%s %s must be non-empty character vectors of terms.",
                            if (sum(!ok) == 1) "y" else "ies", fmt_vec(nm[!ok])),
           type = "dictionary", fix = "Drop empty categories and missing terms.")
  clash <- intersect(nm, c("doc_id", "n_words", paste0(nm, "_share")))
  es_check(!length(clash), sprintf("Category name%s %s clash%s with output columns.", plural(length(clash)),
                                   fmt_vec(clash), if (length(clash) == 1) "es" else ""),
           type = "dictionary", fix = "Rename the categories.")
  dictionary
}

check_text <- function(text) {
  if (is.factor(text)) text <- as.character(text)
  es_check(is.character(text) && length(text) > 0, "`text` must be a character vector of documents.",
           fix = "Pass one string per document, e.g. a column of news texts.")
  text
}

check_doc_id <- function(doc_id, text) {
  if (is.null(doc_id)) return(names(text) %||% seq_along(text))
  es_check(length(doc_id) == length(text) && is.atomic(doc_id),
           sprintf("`doc_id` must have one id per document (%d), not %d.", length(text), length(doc_id)),
           fix = "Pass e.g. the id column of the data frame the texts come from.")
  doc_id
}

#' Earnings and news surprises
#'
#' Computes the surprise of an announcement, the actual value minus its
#' expectation (an analyst consensus, a seasonal random-walk forecast, a
#' survey median), optionally scaled, and bins it into groups such as
#' surprise deciles or good, neutral and bad news. The result is a grouping
#' variable for the events, e.g. for [es_split()].
#'
#' With \eqn{A} the actual and \eqn{F} the expected value:
#' * `"raw"`: \eqn{A - F}.
#' * `"scaled"`: \eqn{(A - F) / s}, with `scale` \eqn{s} the share price
#'   (Livnat and Mendenhall 2006), \eqn{|F|}, or analyst dispersion.
#' * `"standardized"`: \eqn{(A - F) / \sigma}. With `scale`, \eqn{\sigma} is a
#'   standard deviation you supply, e.g. of the firm's past forecast errors,
#'   the standardized unexpected earnings (SUE) of Foster, Olsen and Shevlin
#'   (1984) and Bernard and Thomas (1989). Without, \eqn{\sigma} is the sample
#'   standard deviation of \eqn{A - F} (within `by`), as for macroeconomic
#'   news (Balduzzi, Elton and Green 2001), so 1 is a one-standard-deviation
#'   surprise.
#'
#' A zero or missing `scale` gives a missing surprise, with a warning.
#'
#' `groups` bins the surprise:
#' * a whole number \eqn{k \ge 2}: quantile groups `Q1` (most negative) to
#'   `Qk`, with breakpoints computed within each level of `by`, e.g. the
#'   calendar quarter, as in the post-earnings-announcement drift
#'   literature. Ties at a breakpoint go to the lower group.
#' * `"sign"`: `negative`, `neutral` or `positive`, where surprises within
#'   `band` of zero are `neutral`.
#'
#' @param actual,expected Numeric vectors of actual and expected values.
#' @param scale Optional positive deflator, one value or one per surprise.
#' @param method `"raw"`, `"scaled"` or `"standardized"`; see Details.
#' @param groups `NULL` (no binning), a number of quantile groups, or
#'   `"sign"`.
#' @param band Half-width of the neutral band for `groups = "sign"`, on the
#'   scale of the surprise.
#' @param by Optional vector (e.g. year-quarter) within whose levels
#'   quantile breakpoints and the standard deviation of `"standardized"`
#'   are computed.
#'
#' @return A tibble with one row per input: `surprise` and, with `groups`,
#'   `group` (factor).
#'
#' @references
#' Balduzzi, P., Elton, E. J., & Green, T. C. (2001). Economic news and bond
#' prices: Evidence from the U.S. Treasury market. *Journal of Financial and
#' Quantitative Analysis*, 36(4), 523-543.
#'
#' Bernard, V. L., & Thomas, J. K. (1989). Post-earnings-announcement drift:
#' Delayed price response or risk premium? *Journal of Accounting Research*,
#' 27(Supplement), 1-36.
#'
#' Foster, G., Olsen, C., & Shevlin, T. (1984). Earnings releases,
#' anomalies, and the behavior of security returns. *The Accounting Review*,
#' 59(4), 574-603.
#'
#' Livnat, J., & Mendenhall, R. R. (2006). Comparing the
#' post-earnings announcement drift for surprises calculated from analyst
#' and time series forecasts. *Journal of Accounting Research*, 44(1),
#' 177-205.
#' @seealso [es_split()], [es_content_analysis()].
#' @family text
#' @export
#' @examples
#' eps <- c(1.10, 0.95, 2.00, 0.50, 1.20, 0.80)
#' consensus <- c(1.00, 1.00, 1.90, 0.55, 1.20, 0.70)
#' price <- c(40, 25, 80, 12, 30, 20)
#' es_surprise(eps, consensus, scale = price, method = "scaled", groups = 3)
#' es_surprise(eps, consensus, groups = "sign", band = 0.02)
#'
#' # Halves formed within each quarter
#' quarter <- rep(c("2021Q1", "2021Q2"), each = 3)
#' es_surprise(eps, consensus, scale = price, method = "scaled", groups = 2, by = quarter)
es_surprise <- function(actual, expected, scale = NULL,
                        method = c("raw", "scaled", "standardized"),
                        groups = NULL, band = 0, by = NULL) {
  method <- match_choice(method, c("raw", "scaled", "standardized"), "method")
  es_check(is.numeric(actual) && length(actual) > 0, "`actual` must be a numeric vector.")
  n <- length(actual)
  es_check(is.numeric(expected) && length(expected) %in% c(1, n),
           sprintf("`expected` must be numeric, one value or one per `actual` (%d).", n))
  es_check(is.null(by) || (length(by) == n && !anyNA(by)),
           sprintf("`by` must have one non-missing value per surprise (%d).", n),
           fix = "Pass e.g. the fiscal quarter of each announcement.")
  s <- actual - expected
  if (method == "raw") {
    es_check(is.null(scale), "`scale` is not used with `method = \"raw\"`.",
             fix = "Use `method = \"scaled\"` or `\"standardized\"`, or drop `scale`.")
  } else if (method == "scaled") {
    es_check(!is.null(scale), "`method = \"scaled\"` needs `scale`.",
             fix = "Pass e.g. the share price, abs(expected) or analyst dispersion.")
  }
  if (!is.null(scale)) {
    es_check(is.numeric(scale) && length(scale) %in% c(1, n),
             sprintf("`scale` must be numeric, one value or one per surprise (%d).", n))
    es_check(all(scale >= 0, na.rm = TRUE), "`scale` has negative values.",
             fix = "Use a positive deflator, e.g. abs(expected) rather than expected.")
    den <- rep_len(scale, n)
  } else if (method == "standardized") {
    den <- stats::ave(s, if (is.null(by)) rep(1L, n) else by,
                      FUN = function(z) stats::sd(z, na.rm = TRUE))
  }
  if (method != "raw") {
    zero <- !is.na(s) & (is.na(den) | den == 0)
    if (any(zero)) es_warn(sprintf("%d surprise%s set to NA: zero or missing scale.",
                                   sum(zero), plural(sum(zero))))
    s <- ifelse(zero, NA_real_, s / den)
  }
  out <- tibble::tibble(surprise = s)
  if (!is.null(groups)) out$group <- surprise_groups(s, groups, band, by)
  out
}

surprise_groups <- function(s, groups, band, by) {
  if (identical(groups, "sign")) {
    es_check(is.numeric(band) && length(band) == 1 && !is.na(band) && band >= 0,
             "`band` must be a single non-negative number.", fix = "Use e.g. `band = 0.01`.")
    lab <- ifelse(s < -band, "negative", ifelse(s > band, "positive", "neutral"))
    return(factor(lab, levels = c("negative", "neutral", "positive")))
  }
  es_check(is.numeric(groups), "`groups` must be a number of quantile groups or \"sign\".",
           fix = "Use e.g. `groups = 10` (deciles) or `groups = \"sign\"`.")
  k <- check_count(groups, "groups", min = 2)
  bin <- function(z) {
    if (all(is.na(z))) return(rep(NA_integer_, length(z)))
    q <- stats::quantile(z, seq_len(k - 1) / k, na.rm = TRUE, names = FALSE)
    findInterval(z, q, left.open = TRUE) + 1L
  }
  g <- if (is.null(by)) bin(s) else stats::ave(s, by, FUN = bin)
  factor(ifelse(is.na(g), NA, paste0("Q", g)), levels = paste0("Q", seq_len(k)))
}
