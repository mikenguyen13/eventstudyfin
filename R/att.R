#' Average treatment effect on the treated, with placebo inference
#'
#' Estimates the event-time ATT path of Goldsmith-Pinkham and Lyu (2025,
#' Section 2.1.4),
#' \deqn{\theta_k = \sum_s w_s\, \tau(s, s+k), \qquad w_s = N_s / \sum_{s'} N_{s'},}
#' where \eqn{s} indexes cohorts (events on the same trading date),
#' \eqn{\tau(s, t)} is the cohort's average effect on day \eqn{t}, and its
#' cumulative sum (CATT) over `window`. Any expected-return model works; the
#' control-firm models of [es_control_models] are the point.
#'
#' With `by = "cohort"` (the paper's construction) the treated firms of
#' each cohort are combined into one equal-weighted portfolio and the model
#' is fitted once per cohort. With `by = "event"` the model is fitted per
#' event and \eqn{\theta_k} is the average abnormal return. Either way the
#' controls are the clean controls of [es_control_models]: firms with no
#' event of their own between the start of the estimation window and the
#' end of the event window, so firms treated at other times still serve.
#'
#' @section Inference:
#' * `"placebo"` (default): the placebo variance of Arkhangelsky et al.
#'   (2021, Algorithm 4), used by Goldsmith-Pinkham and Lyu (2025). In each
#'   of `n_placebo` draws, \eqn{N_s} firms that are untreated around each
#'   cohort date get that date as a fake event, and the whole estimator is
#'   re-run. The standard error is the standard deviation of the placebo
#'   estimates and the interval is normal. The placebo \eqn{p}-value (share
#'   of placebo CATTs at least as large in absolute value as the estimate)
#'   is reported too. Valid when untreated firms are exchangeable with
#'   treated firms under the null; it needs, on each event date, at least as
#'   many untreated firms as treated ones.
#' * `"cluster"`: standard errors clustered by event date (cohort), as
#'   Goldsmith-Pinkham and Lyu (2025, Remark 2) recommend when events share
#'   dates; \eqn{t_{G-1}} reference distribution with \eqn{G} cohorts.
#'   Undefined with one event date.
#' * `"none"`: point estimates only.
#'
#' With placebo inference, [es_honest()] gauges how robust the path is to
#' violations of parallel trends, using the covariance of the placebo paths.
#'
#' @param x An `es_data` object (calendar layout) whose `returns` include
#'   control firms.
#' @param model Expected-return model (name or `es_model`). Default
#'   `"synth"`.
#' @param window Window `c(start, end)` for the cumulative ATT. Default: the
#'   post-event part of the event window.
#' @param by `"cohort"` or `"event"`.
#' @param inference `"placebo"`, `"cluster"` or `"none"`.
#' @param n_placebo Number of placebo draws.
#' @param level Confidence level.
#' @param seed Optional seed for the placebo draws; the global random state
#'   is restored.
#' @param conf `r lifecycle::badge("deprecated")` Use `level`.
#' @return An object of class `es_att`: a list with
#' \describe{
#'   \item{estimate}{one-row tibble: `window`, `catt`, `se`, `statistic`,
#'     `p_value`, `placebo_p` (placebo inference only), `conf_low`,
#'     `conf_high`, `n_events`, `n_cohorts`, `inference`.}
#'   \item{path}{tibble by `event_time`: `att`, `se`, `conf_low`,
#'     `conf_high`, and the cumulative `catt`, `catt_se`, `catt_low`,
#'     `catt_high` from the start of `window` (`NA` outside it).}
#'   \item{placebo}{matrix of placebo ATT paths (draws x event days), or
#'     `NULL`.}
#'   \item{fit}{the [es_fit()] object (of cohort portfolios when
#'     `by = "cohort"`).}
#'   \item{settings}{the arguments used.}
#' }
#' @references
#' Arkhangelsky, D., Athey, S., Hirshberg, D. A., Imbens, G. W., & Wager, S.
#' (2021). Synthetic difference-in-differences. *American Economic Review*,
#' 111(12), 4088-4118.
#'
#' Goldsmith-Pinkham, P., & Lyu, T. (2025). Causal inference in financial
#' event studies. arXiv:2511.15123.
#' @family outputs
#' @export
#' @examples
#' sim <- es_simulate_panel(n_firms = 60, n_cohorts = 2, seed = 1)
#' d <- es_data(sim$returns, sim$events,
#'   market = "mkt", event_window = c(-5, 5),
#'   quiet = TRUE
#' )
#' att <- es_att(d, model = "synth", n_placebo = 10, seed = 1)
#' att
es_att <- function(x, model = "synth", window = NULL, by = c("cohort", "event"),
                   inference = c("placebo", "cluster", "none"), n_placebo = 100L,
                   level = 0.95, seed = NULL, conf = deprecated()) {
  if (is.character(level)) {
    lifecycle::deprecate_warn("1.0.0", "es_att(level = 'must be a confidence level')",
      details = "Pass the aggregation, `\"cohort\"` or `\"event\"`, as `by`."
    )
    by <- level
    level <- 0.95
  }
  if (lifecycle::is_present(conf)) {
    lifecycle::deprecate_warn("1.0.0", "es_att(conf)", "es_att(level)")
    level <- conf
  }
  es_check(inherits(x, "es_data"), "`x` must be an es_data object.",
    fix = "Create it with es_data(returns, events, ...)."
  )
  es_check(identical(x$spec$layout, "calendar"), "es_att() needs the calendar layout of es_data().",
    fix = "Pass firm-date `returns` and an `events` table to es_data()."
  )
  # cohorts pool events on one event-time grid
  es_check(!isTRUE(x$spec$per_event), "es_att() needs one window pair for all events.",
    type = "window",
    fix = "Build es_data() with `estimation_window` and `event_window` as c(start, end)."
  )
  by <- match_choice(by, c("cohort", "event"), "by")
  check_level(level, "level")
  inference <- match_choice(inference, c("placebo", "cluster", "none"), "inference")
  n_placebo <- check_count(n_placebo, "n_placebo", min = 2)
  window <- check_sub_window(window %||% default_window(x$spec, "bhar"), x$spec)
  model <- resolve_model(model)
  ev <- x$events[x$events$status == "ok", , drop = FALSE]
  # Every event, kept or dropped, marks its firm as treated around its date.
  busy <- x$events[!is.na(x$events$trading_date), c("firm", "trading_date")]

  est <- att_fit(x, model, by, ev$firm, ev$trading_date, busy)
  draws <- NULL
  if (inference == "placebo") {
    cand <- placebo_candidates(x, busy, ev$trading_date)
    days <- est$path$event_time
    errors <- character()
    draws <- with_seed(seed, t(vapply(seq_len(n_placebo), function(b) {
      p <- tryCatch(
        {
          fake <- character()
          fi <- integer()
          for (s in names(cand)) {
            # A firm may get two fake events only if their spans do not overlap.
            near <- fake[abs(fi - cand[[s]]$i) <= cand[[s]]$gap]
            pool <- setdiff(cand[[s]]$firms, near)
            es_check(length(pool) >= cand[[s]]$n, "too few untreated firms left for a draw")
            fake <- c(fake, pool[sample.int(length(pool), cand[[s]]$n)])
            fi <- c(fi, rep(cand[[s]]$i, cand[[s]]$n))
          }
          fdates <- rep(as.Date(names(cand)), vapply(cand, `[[`, 1L, "n"))
          att_fit(
            x, model, by, fake, fdates,
            rbind(busy, data.frame(firm = fake, trading_date = fdates))
          )$path
        },
        error = function(e) conditionMessage(e)
      )
      if (is.character(p)) {
        errors <<- c(errors, p)
        return(rep(NA_real_, length(days)))
      }
      p$att[match(days, p$event_time)]
    }, numeric(length(days)))))
    colnames(draws) <- days
    if (length(errors)) {
      es_warn(sprintf(
        "%d of %d placebo draws could not be estimated (first error: %s).",
        length(errors), n_placebo, errors[1]
      ))
    }
  }
  structure(
    c(
      att_summary(est, draws, window, inference, level),
      list(
        placebo = draws, fit = est$fit,
        settings = list(
          model = model$name, by = by, inference = inference,
          n_placebo = n_placebo, level = level, window = window,
          n_events = nrow(ev),
          n_cohorts = length(unique(ev$trading_date))
        )
      )
    ),
    class = "es_att"
  )
}

# Placebo candidates per cohort date: firms with no event of their own in the
# cohort's estimation-to-event span, and how many to draw (N_s).
placebo_candidates <- function(x, busy, dates) {
  sp <- x$spec
  lo <- min(sp$estimation_window[1], sp$event_window[1])
  hi <- max(sp$estimation_window[2], sp$event_window[2])
  cal <- as.numeric(x$calendar)
  bi <- match(as.numeric(busy$trading_date), cal)
  firms <- unique(x$returns$firm)
  n_s <- table(format(dates))
  cand <- lapply(names(n_s), function(s) {
    i <- match(as.numeric(as.Date(s)), cal)
    list(
      firms = setdiff(firms, busy$firm[bi >= i + lo & bi <= i + hi]), n = as.integer(n_s[[s]]),
      i = i, gap = hi - lo
    )
  })
  names(cand) <- names(n_s)
  short <- vapply(cand, function(cc) length(cc$firms) < cc$n, logical(1))
  es_check(!any(short),
    sprintf(
      "Placebo inference needs, on each event date, at least as many untreated firms as treated ones; %s fall short.",
      fmt_vec(names(cand)[short])
    ),
    fix = "Add non-event firms to `returns`, or use `inference = \"cluster\"`."
  )
  cand
}

# Fit `model` with treated `firms` on `dates` and return the ATT path, the
# unit x day abnormal-return matrix, unit weights (N_s) and clusters (dates).
# `busy` lists every treated firm-date, so none serves as a control nearby.
att_fit <- function(x, model, by, firms, dates, busy) {
  tu <- treated_units(x, by, firms, dates, busy)
  n_s <- tu$n_s
  fit <- es_fit(tu$data, model = model, quiet = TRUE)
  ar <- fit$ar[fit$ar$window == "event", , drop = FALSE]
  ids <- fit$params$event_id
  days <- sort(unique(ar$event_time))
  A <- matrix(NA_real_, length(ids), length(days), dimnames = list(ids, days))
  A[cbind(match(ar$event_id, ids), match(ar$event_time, days))] <- ar$ar
  w <- if (is.null(n_s)) rep(1, length(ids)) else unname(n_s[fit$params$firm])
  att <- apply(A, 2, function(a) stats::weighted.mean(a, w, na.rm = TRUE))
  list(
    path = data.frame(event_time = days, att = unname(att)), A = A, w = w,
    cluster = format(fit$events$trading_date[match(ids, fit$events$event_id)]), fit = fit
  )
}

# es_data() rebuilt around the treated units: with `by = "cohort"` one
# equal-weighted portfolio per event date (firm "cohort_<date>", N_s firms in
# `n_s`), else the events themselves. `busy` marks treated firm-dates.
treated_units <- function(x, by, firms, dates, busy) {
  r <- x$returns[c("firm", "date", "ret")]
  if (by == "cohort") {
    members <- split(firms, format(dates))
    # One equal-weighted portfolio per cohort, the paper's treated unit.
    ports <- do.call(rbind, lapply(names(members), function(k) {
      m <- r[r$firm %in% members[[k]], , drop = FALSE]
      v <- tapply(m$ret, as.numeric(m$date), mean, na.rm = TRUE)
      data.frame(
        firm = paste0("cohort_", k),
        date = as.Date(as.numeric(names(v)), origin = "1970-01-01"),
        ret = as.vector(v), stringsAsFactors = FALSE
      )
    }))
    r <- rbind(r, ports)
    events <- data.frame(
      firm = paste0("cohort_", names(members)),
      event_date = as.Date(names(members)), stringsAsFactors = FALSE
    )
    n_s <- stats::setNames(lengths(members), events$firm)
  } else {
    events <- data.frame(firm = firms, event_date = dates, stringsAsFactors = FALSE)
    n_s <- NULL
  }
  d <- rebuild_data(x, r, events)
  d$exclude_events <- busy
  list(data = d, n_s = n_s)
}

# es_data() again with new returns/events but the original settings,
# market/factor table and trading calendar.
rebuild_data <- function(x, returns, events) {
  sp <- x$spec
  md <- x$market
  roles <- setdiff(names(md), "date")
  fac <- setdiff(roles, c("market", "rf"))
  es_data(returns, events,
    market_data = if (length(roles)) md,
    market = if ("market" %in% roles) "market", rf = if ("rf" %in% roles) "rf",
    factors = if (length(fac)) stats::setNames(fac, fac),
    estimation_window = sp$estimation_window, event_window = sp$event_window,
    min_estimation = sp$min_estimation, max_missing_event = sp$max_missing_event,
    calendar = x$calendar, overlap = sp$overlap, quiet = TRUE
  )
}

att_summary <- function(est, draws, window, inference, conf) {
  path <- est$path
  inw <- path$event_time >= window[1] & path$event_time <= window[2]
  cum <- function(M) {
    M <- M[, inw, drop = FALSE]
    if (ncol(M) > 1) M <- t(apply(M, 1, cumsum))
    M
  }
  path$catt <- path$catt_se <- path$se <- NA_real_
  path$catt[inw] <- cumsum(path$att[inw])
  q <- df <- NA_real_
  if (inference == "placebo") {
    path$se <- apply(draws, 2, stats::sd, na.rm = TRUE)
    path$catt_se[inw] <- apply(cum(draws), 2, stats::sd, na.rm = TRUE)
    q <- stats::qnorm(1 - (1 - conf) / 2)
  } else if (inference == "cluster") {
    G <- length(unique(est$cluster))
    if (G < 2) es_warn("Clustered standard errors need at least two event dates; they are NA.")
    path$se <- apply(est$A, 2, cluster_se, w = est$w, cl = est$cluster)
    path$catt_se[inw] <- apply(cum(est$A), 2, cluster_se, w = est$w, cl = est$cluster)
    df <- G - 1
    if (G > 1) q <- stats::qt(1 - (1 - conf) / 2, df)
  }
  path$conf_low <- path$att - q * path$se
  path$conf_high <- path$att + q * path$se
  path$catt_low <- path$catt - q * path$catt_se
  path$catt_high <- path$catt + q * path$catt_se
  last <- max(which(inw))
  catt <- path$catt[last]
  se <- path$catt_se[last]
  stat <- catt / se
  placebo_p <- NA_real_
  if (inference == "placebo") {
    pc <- cum(draws)[, sum(inw)]
    placebo_p <- mean(abs(pc) >= abs(catt), na.rm = TRUE)
  }
  list(
    estimate = tibble::tibble(
      window = window_label(window), catt = catt, se = se, statistic = stat,
      p_value = if (inference == "cluster") 2 * stats::pt(-abs(stat), df) else 2 * stats::pnorm(-abs(stat)),
      placebo_p = placebo_p, conf_low = catt - q * se, conf_high = catt + q * se,
      n_events = sum(est$w), n_cohorts = length(unique(est$cluster)), inference = inference
    ),
    path = tibble::as_tibble(path[c(
      "event_time", "att", "se", "conf_low", "conf_high",
      "catt", "catt_se", "catt_low", "catt_high"
    )])
  )
}

# Cluster-robust SE of a weighted mean (CR1, G / (G - 1) correction).
cluster_se <- function(a, w, cl) {
  ok <- !is.na(a)
  G <- length(unique(cl[ok]))
  if (G < 2) {
    return(NA_real_)
  }
  m <- sum(w[ok] * a[ok]) / sum(w[ok])
  s <- tapply(w[ok] * (a[ok] - m), cl[ok], sum)
  sqrt(G / (G - 1) * sum(s^2)) / sum(w[ok])
}

#' @export
print.es_att <- function(x, ...) {
  s <- x$settings
  e <- x$estimate
  cat(sprintf(
    "<es_att> %s, %s level: %d events in %d cohort%s\n", x$fit$model$label, s$by,
    s$n_events, s$n_cohorts, plural(s$n_cohorts)
  ))
  cat(sprintf("  CATT%s = %.5f", e$window, e$catt))
  if (!is.na(e$se)) {
    cat(sprintf(
      " (SE %.5f, p = %.4f; %.0f%% CI %.5f to %.5f)", e$se, e$p_value,
      100 * s$level, e$conf_low, e$conf_high
    ))
  }
  cat(sprintf(
    "\n  Inference: %s%s\n", s$inference,
    if (s$inference == "placebo") sprintf(" (%d draws, placebo p = %.3f)", s$n_placebo, e$placebo_p) else ""
  ))
  cat("  Next: tidy(att), tidy(att, \"path\"), autoplot(att)\n")
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_att <- function(x, what = c("estimate", "path"), ...) {
  if (match_choice(what, c("estimate", "path"), "what") == "path") {
    p <- x$path
    return(as_broom(tibble::tibble(
      term = sprintf("ATT[%d]", p$event_time), event_time = p$event_time,
      estimate = p$att, std.error = p$se, conf.low = p$conf_low,
      conf.high = p$conf_high, catt = p$catt, catt_se = p$catt_se
    )))
  }
  e <- x$estimate
  as_broom(tibble::tibble(
    term = paste0("CATT", e$window), estimate = e$catt, std.error = e$se,
    statistic = e$statistic, p.value = e$p_value, conf.low = e$conf_low,
    conf.high = e$conf_high, placebo_p = e$placebo_p, nobs = e$n_events,
    n_cohorts = e$n_cohorts, inference = e$inference
  ))
}

#' @rdname es_tidiers
#' @exportS3Method generics::glance
glance.es_att <- function(x, ...) {
  s <- x$settings
  tibble::tibble(
    nobs = s$n_events, n_cohorts = s$n_cohorts, model = x$fit$model$name,
    by = s$by, inference = s$inference, catt = x$estimate$catt,
    p.value = x$estimate$p_value
  )
}

#' @rdname es_autoplot
#' @param cumulative For `es_att`: plot the cumulative ATT (default) or the
#'   daily ATT.
#' @exportS3Method ggplot2::autoplot
autoplot.es_att <- function(object, cumulative = TRUE, ...) {
  y <- if (cumulative) c("catt", "catt_low", "catt_high") else c("att", "conf_low", "conf_high")
  p <- object$path[!is.na(object$path[[y[1]]]), , drop = FALSE]
  ggplot2::ggplot(p, ggplot2::aes(.data$event_time, .data[[y[1]]])) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
    ggplot2::geom_ribbon(ggplot2::aes(ymin = .data[[y[2]]], ymax = .data[[y[3]]]),
      alpha = 0.2, na.rm = TRUE
    ) +
    ggplot2::geom_line() +
    ggplot2::geom_point(size = 1) +
    ggplot2::labs(
      x = "Trading days relative to event",
      y = if (cumulative) "Cumulative ATT" else "ATT",
      title = sprintf("%s (%s level)", object$fit$model$label, object$settings$by),
      subtitle = sprintf("%s inference", object$settings$inference)
    )
}
