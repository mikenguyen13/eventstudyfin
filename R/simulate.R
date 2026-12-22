#' Simulate event-study data
#'
#' Generates daily returns for event firms from a known factor model, with
#' optional abnormal returns, event-induced variance, fat tails, event-date
#' clustering and cross-sectional correlation. Output plugs straight into
#' [es_data()] and is used by [es_brown_warner()] to study size and power.
#'
#' True model: \eqn{R_{it} = R_{ft} + \alpha_i + \beta_i (R_{mt}-R_{ft}) +
#' s_i SMB_t + h_i HML_t + \varepsilon_{it}}, with
#' \eqn{\varepsilon_{it} = \sigma_i(\sqrt{\rho}\, c_t + \sqrt{1-\rho}\, u_{it})},
#' \eqn{c_t} a common shock, \eqn{u_{it}} standard normal or standardised
#' \eqn{t_\nu}. Parameters are drawn as \eqn{\alpha_i \sim N(0, 0.0003^2)},
#' \eqn{\beta_i \sim U(0.5, 1.5)}, \eqn{s_i, h_i \sim N(0, 0.3^2)},
#' \eqn{\sigma_i \sim U(0.01, 0.03)}: magnitudes typical of daily US stock
#' returns. Factors: \eqn{R_m \sim N(0.0004, 0.01^2)}, other factors
#' \eqn{N(0, 0.005^2)}, \eqn{R_f = 0.0001}.
#'
#' In the event window `abnormal_window`, a total abnormal return of
#' `abnormal` is added (spread evenly over its days) and the idiosyncratic
#' standard deviation is multiplied by `sqrt(event_variance)`. Simulated returns are
#' floored at -0.99 (limited liability), which binds only for extreme
#' fat-tailed draws.
#'
#' With `events_per_firm > 1` each firm has that many events,
#' `event_spacing` trading days apart (quarterly earnings, serial
#' acquisitions), so later events have earlier ones in their estimation
#' window: the setting of `es_data(overlap = )` and [es_exclusion_sim()].
#'
#' **Discretionary timing.** With `delay`, firms choose when to announce
#' (Back, Carlin, Kazempour and Xie 2026). Event \eqn{j} is expected on its
#' scheduled day and announced `delay[j]` trading days later. While a late
#' firm is silent the market reads the silence as news: the price moves by
#' \eqn{\bar a_L}, the mean `abnormal` of the late events, spread evenly over
#' the silent days, and the market beta rises by `beta_shift`. At the
#' announcement `abnormal_window`, counted from the announcement, receives
#' the rest, \eqn{a_j - \bar a_L}, so each event's total abnormal return is
#' still `abnormal`. Which events are late is up to you:
#' `delay = ifelse(abnormal < 0, 10, 0)` delays bad news, as Givoly and
#' Palmon (1982) find firms do.
#'
#' @param n_events Number of events.
#' @param abnormal Total abnormal return injected over `abnormal_window`,
#'   one number for all events or one per event, in the order of
#'   `$events` (decimal, e.g. 0.01 = 1%).
#' @param abnormal_window Relative days `c(start, end)` receiving the
#'   abnormal return and extra variance. Default `c(0, 0)`.
#' @param event_variance Variance multiplier in `abnormal_window`
#'   (1 = none). Boehmer et al. (1991) and Kolari and Pynnonen (2010) study
#'   values such as 1.5 to 2.
#' @param clustered If `TRUE`, all events share one calendar date
#'   (full clustering); otherwise event dates are spread at random.
#' @param cross_correlation Correlation \eqn{\rho} of idiosyncratic
#'   returns across firms on the same date.
#' @param dist `"normal"` or `"t"` idiosyncratic shocks.
#' @param t_df Degrees of freedom when `dist = "t"`.
#' @param pre_days,post_days Trading days of data before and after each
#'   event date (`pre_days` must cover the estimation window).
#' @param start First calendar date (weekdays only are trading days).
#' @param volume If `TRUE`, add a daily share-turnover column `turnover`:
#'   \eqn{\log(turnover_{it}) = \mu_i + 0.6\, m_t + e_{it}}, with firm level
#'   \eqn{\mu_i \sim N(\log 0.004, 0.5^2)}, common market factor
#'   \eqn{m_t \sim N(0, 0.25^2)} and \eqn{e_{it} \sim N(0, 0.4^2)}.
#' @param abnormal_volume Log-turnover increase on each day of
#'   `abnormal_window` (e.g. 0.5 = about 65% more trading).
#' @param events_per_firm Events per firm. The last firm has fewer if
#'   `n_events` is not a multiple.
#' @param event_spacing Trading days between consecutive events of a firm
#'   (63, about a quarter, by default).
#' @param delay Trading days from each event's expected date to its
#'   announcement, one whole number for all events or one per event. `0`
#'   (default) means no discretion. Must be shorter than `event_spacing`
#'   when `events_per_firm > 1`. See **Discretionary timing**.
#' @param beta_shift Added to the market beta of a late firm on its silent
#'   days. Back, Carlin, Kazempour and Xie (2026) predict a rise.
#' @param seed Optional integer seed. The global random-number state is
#'   restored afterwards, so the call has no side effects.
#'
#' @return A list with tibbles `returns` (`firm`, `date`, `ret`, `mkt`,
#'   `rf`, `smb`, `hml`, `rmw`, `cma`, `umd`, plus `turnover` when
#'   `volume = TRUE`), `events` (`firm`,
#'   `event_date`, `size`, `true_beta`, plus `expected_date` and `delay`
#'   when any `delay` is positive, sorted by firm and date) and the true
#'   firm parameters `params`. `event_date` is the announcement date.
#' @references
#' Back, K., Carlin, B. I., Kazempour, S. M., & Xie, C. L. (2026).
#' Discretionary announcement timing and stock returns. *Journal of
#' Finance*, 81(6), 3845-3906.
#'
#' Givoly, D., & Palmon, D. (1982). Timeliness of annual earnings
#' announcements: Some empirical evidence. *The Accounting Review*, 57(3),
#' 486-508.
#' @family simulation
#' @export
#' @examples
#' sim <- es_simulate(n_events = 20, abnormal = 0.02, seed = 1)
#' es <- event_study(sim$returns, sim$events, market = "mkt", window = c(0, 0))
#' es
#' # Bad news announced 10 trading days late, with a higher beta meanwhile
#' a <- seq(-0.03, 0.03, length.out = 20)
#' late <- es_simulate(
#'   n_events = 20, abnormal = a, delay = ifelse(a < 0, 10, 0),
#'   beta_shift = 0.5, seed = 1
#' )
#' head(late$events)
es_simulate <- function(n_events = 50L, abnormal = 0, abnormal_window = c(0L, 0L),
                        event_variance = 1, clustered = FALSE,
                        cross_correlation = 0, dist = c("normal", "t"),
                        t_df = 4, pre_days = 260L, post_days = 30L,
                        start = as.Date("2015-01-01"), volume = FALSE,
                        abnormal_volume = 0, events_per_firm = 1L, event_spacing = 63L,
                        delay = 0L, beta_shift = 0, seed = NULL) {
  n_events <- check_count(n_events, "n_events", min = 1)
  events_per_firm <- check_count(events_per_firm, "events_per_firm", min = 1)
  event_spacing <- check_count(event_spacing, "event_spacing", min = 1)
  es_check(
    is.numeric(delay) && length(delay) %in% c(1, n_events) && !anyNA(delay) &&
      all(delay >= 0 & delay == round(delay)),
    "`delay` must be whole trading days of at least 0, one number or one per event."
  )
  delay <- as.integer(rep_len(delay, n_events))
  es_check(
    events_per_firm == 1 || max(delay) < event_spacing,
    "`delay` must be shorter than `event_spacing`, or a late event runs into the firm's next one."
  )
  es_check(
    is.numeric(beta_shift) && length(beta_shift) == 1 && is.finite(beta_shift),
    "`beta_shift` must be one finite number."
  )
  pre_days <- check_count(pre_days, "pre_days", min = 2)
  post_days <- check_count(post_days, "post_days", min = 0)
  abnormal_window <- check_window(abnormal_window, "abnormal_window")
  dist <- match_choice(dist, c("normal", "t"), "dist")
  es_check(
    is.numeric(abnormal) && length(abnormal) %in% c(1, n_events) && !anyNA(abnormal),
    "`abnormal` must be one number or one per event."
  )
  abnormal <- rep_len(abnormal, n_events)
  es_check(
    is.numeric(cross_correlation) && cross_correlation >= 0 && cross_correlation < 1,
    "`cross_correlation` must be in [0, 1)."
  )
  es_check(is.numeric(event_variance) && event_variance > 0, "`event_variance` must be positive.")
  es_check(
    dist == "normal" || (is.numeric(t_df) && t_df > 2),
    "`t_df` must exceed 2 so the variance exists."
  )
  with_seed(seed, {
    n_firms <- ceiling(n_events / events_per_firm)
    of <- rep(seq_len(n_firms), each = events_per_firm)[seq_len(n_events)]
    k <- sequence(tabulate(of, n_firms))
    spread <- if (clustered) 0L else max(250L, n_firms * 5L)
    n_days <- pre_days + spread + event_spacing * (events_per_firm - 1L) + max(delay) +
      post_days + 1L
    cal <- trading_days(as.Date(start), n_days)
    rf <- rep(0.0001, n_days)
    mkt <- stats::rnorm(n_days, 0.0004, 0.01)
    fac <- matrix(stats::rnorm(n_days * 5, 0, 0.005), n_days, 5,
      dimnames = list(NULL, c("smb", "hml", "rmw", "cma", "umd"))
    )
    common <- stats::rnorm(n_days)
    first <- if (clustered) {
      rep(pre_days + 1L, n_firms)
    } else {
      pre_days + sample.int(spread + 1L, n_firms, replace = TRUE)
    }
    ev_day <- first[of] + event_spacing * (k - 1L)
    ann_day <- ev_day + delay
    # Silence is news: a late firm's price moves by the mean news of late
    # firms while it waits, and the rest arrives with the announcement.
    late_news <- if (any(delay > 0)) mean(abnormal[delay > 0]) else 0
    firms <- sprintf("F%03d", seq_len(n_firms))
    alpha <- stats::rnorm(n_firms, 0, 0.0003)
    beta <- stats::runif(n_firms, 0.5, 1.5)
    s_l <- stats::rnorm(n_firms, 0, 0.3)
    h_l <- stats::rnorm(n_firms, 0, 0.3)
    sig <- stats::runif(n_firms, 0.01, 0.03)
    rows <- lapply(seq_len(n_firms), function(i) {
      u <- if (dist == "normal") {
        stats::rnorm(n_days)
      } else {
        stats::rt(n_days, t_df) * sqrt((t_df - 2) / t_df)
      }
      e <- sig[i] * (sqrt(cross_correlation) * common + sqrt(1 - cross_correlation) * u)
      shock <- 0
      shift <- 0
      for (j in which(of == i)) {
        rel <- seq_len(n_days) - ann_day[j]
        inw <- rel >= abnormal_window[1] & rel <= abnormal_window[2]
        e[inw] <- e[inw] * sqrt(event_variance)
        silent <- rel >= -delay[j] & rel < 0
        shock <- shock + inw * (abnormal[j] - late_news * (delay[j] > 0)) / sum(inw) +
          silent * late_news / max(delay[j], 1L)
        shift <- shift + silent * beta_shift
      }
      r <- rf + alpha[i] + (beta[i] + shift) * (mkt - rf) + s_l[i] * fac[, "smb"] +
        h_l[i] * fac[, "hml"] + e + shock
      # limited liability: a stock cannot lose more than 100%
      r <- pmax(r, -0.99)
      days <- c(min(ev_day[of == i]), max(ann_day[of == i]))
      keep <- seq_len(n_days) >= days[1] - pre_days & seq_len(n_days) <= days[2] + post_days
      data.frame(
        firm = firms[i], date = cal[keep], ret = r[keep],
        stringsAsFactors = FALSE
      )
    })
    ret <- rbind_frames(rows)
    m <- match_date(ret$date, cal)
    ret$mkt <- mkt[m]
    ret$rf <- rf[m]
    for (f in colnames(fac)) ret[[f]] <- fac[m, f]
    # Drawn after the returns, so volume = TRUE leaves the returns unchanged.
    if (volume) {
      ret$turnover <- sim_turnover(ret, firms, firms[of], cal[ann_day], abnormal_window, abnormal_volume)
    }
    events <- tibble::tibble(
      firm = firms[of], event_date = cal[ann_day],
      size = round(stats::rnorm(n_events, 7, 1.5), 2),
      true_beta = round(beta[of], 3)
    )
    if (any(delay > 0)) {
      events$expected_date <- cal[ev_day]
      events$delay <- delay
    }
    list(
      returns = tibble::as_tibble(ret), events = events,
      params = tibble::tibble(
        firm = firms, alpha = alpha, beta = beta,
        smb = s_l, hml = h_l, sigma = sig
      )
    )
  })
}

trading_days <- function(start, n) {
  d <- seq(start, by = "day", length.out = ceiling(n * 7 / 5) + 10)
  wd <- as.POSIXlt(d)$wday
  d[wd %in% 1:5][seq_len(n)]
}

with_seed <- function(seed, code) {
  if (is.null(seed)) {
    return(code)
  }
  old_exists <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  if (old_exists) old <- get(".Random.seed", envir = globalenv(), inherits = FALSE)
  on.exit(
    {
      if (old_exists) {
        assign(".Random.seed", old, envir = globalenv())
      } else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
        rm(".Random.seed", envir = globalenv())
      }
    },
    add = TRUE
  )
  set.seed(seed)
  code
}

#' Brown-Warner style size and power simulation
#'
#' Repeats the experiment of Brown and Warner (1985): draw samples of events
#' from [es_simulate()], inject an abnormal return of each size in
#' `abnormal`, run [es_fit()] and [es_test()], and record how often each
#' test rejects. With `abnormal = 0` the rejection rate estimates the test's
#' **size** (it should be close to `alpha`); with `abnormal > 0` it estimates
#' **power**. Monte Carlo standard errors are
#' \eqn{\sqrt{\hat p(1-\hat p)/n_{sims}}}.
#'
#' Unlike Brown and Warner, who resampled CRSP securities, returns here are
#' simulated from a known model; use `dist = "t"`, `event_variance` and
#' `clustered`/`cross_correlation` (passed via `...`) to stress the tests the
#' way Boehmer et al. (1991) and Kolari and Pynnonen (2010) do.
#'
#' @param n_sims Replications per abnormal-return level.
#' @param n_events Events per sample (Brown and Warner use 50).
#' @param abnormal Numeric vector of abnormal returns to inject.
#' @param model,test,window,alternative,measure Passed to [es_fit()] /
#'   [es_test()]. `test` defaults to [es_default_tests()] for `measure`.
#' @param alpha Significance level.
#' @param estimation_window,event_window Passed to [es_data()].
#' @param ... Passed to [es_simulate()] (e.g. `dist`, `event_variance`,
#'   `clustered`, `cross_correlation`, `abnormal_window`).
#' @param seed Optional seed; global RNG state is restored afterwards.
#'
#' @return An object of class `es_brown_warner`: a list with `summary`
#'   (tibble: `abnormal`, `test`, `n_sims`, `rejection_rate`, `mc_se`,
#'   `mean_statistic`, `sd_statistic`) and `raw` (one row per replication and
#'   test). `tidy()` returns `summary`; `autoplot()` draws power curves.
#'
#' @references
#' Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The case
#' of event studies. *Journal of Financial Economics*, 14(1), 3-31.
#' @family simulation
#' @export
#' @examples
#' \donttest{
#' bw <- es_brown_warner(
#'   n_sims = 10, n_events = 20, abnormal = c(0, 0.01),
#'   test = c("t", "bmp", "corrado"), seed = 42
#' )
#' bw
#' }
es_brown_warner <- function(n_sims = 250L, n_events = 50L, abnormal = c(0, 0.005, 0.01),
                            model = "market", test = NULL, measure = c("car", "bhar"),
                            window = c(0L, 0L), alternative = "two.sided",
                            alpha = 0.05, estimation_window = c(-250L, -11L),
                            event_window = c(-10L, 10L), ..., seed = NULL) {
  n_sims <- check_count(n_sims, "n_sims", min = 1)
  measure <- match_choice(measure, c("car", "bhar"), "measure")
  test <- test %||% es_default_tests(measure)
  es_check(is.numeric(abnormal) && length(abnormal) > 0, "`abnormal` must be a numeric vector.")
  sim_args <- list(...)
  sim_args$pre_days <- sim_args$pre_days %||% max(-estimation_window[1], -event_window[1]) + 5L
  sim_args$post_days <- sim_args$post_days %||% max(event_window[2], 0L) + 5L
  with_seed(seed, {
    raw <- list()
    for (a in abnormal) {
      for (s in seq_len(n_sims)) {
        sim <- do.call(es_simulate, c(list(n_events = n_events, abnormal = a), sim_args))
        d <- es_data(sim$returns, sim$events,
          market = "mkt", rf = "rf",
          factors = c(
            smb = "smb", hml = "hml", rmw = "rmw", cma = "cma",
            umd = "umd"
          ),
          estimation_window = estimation_window, event_window = event_window,
          quiet = TRUE
        )
        f <- es_fit(d, model = model, quiet = TRUE)
        tt <- es_test(f,
          test = test, window = window, alternative = alternative,
          measure = measure
        )
        raw[[length(raw) + 1]] <- data.frame(
          abnormal = a, sim = s, test = tt$test,
          statistic = tt$statistic,
          p_value = tt$p_value,
          stringsAsFactors = FALSE
        )
      }
    }
    raw <- do.call(rbind, raw)
    key <- paste(raw$abnormal, raw$test, sep = "\r")
    grp <- split(raw, factor(key, levels = unique(key)))
    summ <- do.call(rbind, lapply(grp, function(g) {
      p <- mean(g$p_value < alpha, na.rm = TRUE)
      n <- sum(!is.na(g$p_value))
      data.frame(
        abnormal = g$abnormal[1], test = g$test[1], n_sims = n,
        rejection_rate = p, mc_se = sqrt(p * (1 - p) / n),
        mean_statistic = mean(g$statistic, na.rm = TRUE),
        sd_statistic = stats::sd(g$statistic, na.rm = TRUE),
        stringsAsFactors = FALSE
      )
    }))
    rownames(summ) <- NULL
    out <- list(
      summary = tibble::as_tibble(summ), raw = tibble::as_tibble(raw),
      settings = list(
        n_sims = n_sims, n_events = n_events, model = model,
        measure = measure, window = window, alpha = alpha,
        alternative = alternative, sim_args = sim_args
      )
    )
    class(out) <- "es_brown_warner"
    out
  })
}

#' @export
print.es_brown_warner <- function(x, ...) {
  s <- x$settings
  cat(sprintf(
    "<%s> %d %s x %d events, model `%s`, window %s, alpha = %g\n", class(x)[1],
    s$n_sims, if (inherits(x, "es_placebo")) {
      "placebo samples (same firms, random dates)"
    } else {
      "replications"
    }, s$n_events, if (is.character(s$model)) s$model else s$model$name,
    window_label(s$window), s$alpha
  ))
  w <- stats::reshape(as.data.frame(x$summary[c("abnormal", "test", "rejection_rate")]),
    idvar = "test", timevar = "abnormal", direction = "wide"
  )
  names(w) <- sub("rejection_rate.", "AR=", names(w), fixed = TRUE)
  w[-1] <- lapply(w[-1], function(v) sprintf("%.3f", v))
  cat("Rejection rates (size at AR=0, power otherwise):\n")
  print(w, row.names = FALSE)
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_brown_warner <- function(x, ...) as_broom(x$summary)

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_brown_warner <- function(object, ...) {
  s <- object$summary
  ggplot2::ggplot(s, ggplot2::aes(
    x = .data$abnormal, y = .data$rejection_rate,
    colour = .data$test
  )) +
    ggplot2::geom_hline(
      yintercept = object$settings$alpha, linetype = "dashed",
      colour = "grey40"
    ) +
    ggplot2::geom_line() +
    ggplot2::geom_point() +
    ggplot2::labs(
      x = "Injected abnormal return", y = "Rejection rate",
      colour = "Test", title = "Size and power (Brown-Warner simulation)",
      subtitle = sprintf(
        "%d replications of %d events; dashed line = nominal size",
        object$settings$n_sims, object$settings$n_events
      )
    )
}

# Daily turnover with a firm level, a common market component and noise,
# raised by `abnormal` log points in the event window.
sim_turnover <- function(ret, firms, ev_firm, ev_date, window, abnormal) {
  dates <- sort(unique(ret$date))
  pos <- match_date(ret$date, dates)
  m <- stats::rnorm(length(dates), 0, 0.25)[pos]
  mu <- stats::rnorm(length(firms), log(0.004), 0.5)[match(ret$firm, firms)]
  bump <- 0
  for (j in seq_along(ev_date)) {
    rel <- pos - match_date(ev_date[j], dates)
    bump <- bump + abnormal * (ret$firm == ev_firm[j] & rel >= window[1] & rel <= window[2])
  }
  exp(mu + 0.6 * m + stats::rnorm(nrow(ret), 0, 0.4) + bump)
}
