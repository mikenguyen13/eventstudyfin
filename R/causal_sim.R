#' Simulate a firm panel where factor models are misspecified
#'
#' Generates daily returns for a universe of firms, some of which are
#' treated on one or more event dates, from a factor model with *latent*
#' factors that the analyst does not observe. It reproduces the setting of
#' Goldsmith-Pinkham and Lyu (2025, Section 3) in which abnormal returns from
#' observed-factor models are biased, and is the data-generating process
#' behind [es_causal_sim()].
#'
#' Returns follow
#' \deqn{R_{it} = R_{ft} + \beta_i (R_{mt} - R_{ft}) + s_i SMB_t + h_i HML_t
#'   + \gamma_i' G_t + \tau_{it} + \varepsilon_{it},}
#' with \eqn{\beta_i \sim U(0.5, 1.5)}, \eqn{s_i, h_i \sim N(0, 0.3^2)},
#' latent loadings \eqn{\gamma_{ik} \sim N(0, 1)}, latent factors
#' \eqn{G_{kt} \sim N(0, \texttt{latent\_sd}^2)} and
#' \eqn{\varepsilon_{it} \sim N(0, \sigma_i^2)}, \eqn{\sigma_i \sim U(0.01,
#' 0.03)}. Observed factors are drawn as in [es_simulate()]. The treatment
#' effect \eqn{\tau} totals `effect`, spread evenly over `effect_window`.
#'
#' Two switches create the bias the paper documents:
#' * `selection = "loading"`: firms with high loadings on the first latent
#'   factor are more likely to be treated (treated firms differ from the
#'   market in an unmodelled risk exposure, as with industry or size
#'   clustering of events).
#' * `factor_shock`: on every event date the first latent factor is set to
#'   `factor_shock` standard deviations (events happen on days with large
#'   factor moves, such as crises or macro announcements). With
#'   `factor_shock = 0` and `selection = "random"`, every estimator is
#'   unbiased.
#'
#' @param n_firms Number of firms (treated plus controls).
#' @param share_treated Share of firms treated.
#' @param effect Total treatment effect (decimal return) over
#'   `effect_window`.
#' @param effect_window Relative days `c(start, end)` of the effect.
#' @param n_cohorts Number of distinct event dates; treated firms are split
#'   evenly across them, 20 trading days apart.
#' @param n_latent Number of latent factors.
#' @param latent_sd Daily standard deviation of the latent factors.
#' @param selection `"loading"` or `"random"` assignment of treatment.
#' @param factor_shock Value of the first latent factor on event dates, in
#'   units of `latent_sd`.
#' @param pre_days,post_days Trading days before the first and after the
#'   last event date.
#' @param start First calendar date.
#' @param seed Optional seed; the global random state is restored.
#' @return A list with tibbles `returns` (`firm`, `date`, `ret`, `mkt`,
#'   `rf`, `smb`, `hml`; the latent factors are not included), `events`
#'   (`firm`, `event_date`), `params` (firm loadings and `treated`), and
#'   the true `effect` and `effect_window`.
#' @references
#' Goldsmith-Pinkham, P., & Lyu, T. (2025). Causal inference in financial
#' event studies. arXiv:2511.15123.
#' @family simulation
#' @export
#' @examples
#' sim <- es_simulate_panel(n_firms = 100, seed = 1)
#' table(sim$params$treated)
es_simulate_panel <- function(n_firms = 500L, share_treated = 0.1, effect = 0.03,
                              effect_window = c(0L, 0L), n_cohorts = 1L, n_latent = 2L,
                              latent_sd = 0.01, selection = c("loading", "random"),
                              factor_shock = 2, pre_days = 260L, post_days = 15L,
                              start = as.Date("2015-01-01"), seed = NULL) {
  n_firms <- check_count(n_firms, "n_firms", min = 2)
  n_cohorts <- check_count(n_cohorts, "n_cohorts", min = 1)
  n_latent <- check_count(n_latent, "n_latent", min = 0)
  effect_window <- check_window(effect_window, "effect_window")
  selection <- match_choice(selection, c("loading", "random"), "selection")
  n_treated <- round(n_firms * share_treated)
  es_check(n_treated >= n_cohorts && n_treated < n_firms,
           "`share_treated` must leave at least one treated firm per cohort and some controls.")
  with_seed(seed, {
    n_days <- pre_days + 20L * (n_cohorts - 1L) + post_days + 1L
    cal <- trading_days(as.Date(start), n_days)
    rf <- rep(0.0001, n_days)
    mkt <- stats::rnorm(n_days, 0.0004, 0.01)
    smb <- stats::rnorm(n_days, 0, 0.005)
    hml <- stats::rnorm(n_days, 0, 0.005)
    G <- matrix(stats::rnorm(n_days * n_latent, 0, latent_sd), n_days, n_latent)
    ev_days <- pre_days + 1L + 20L * (seq_len(n_cohorts) - 1L)
    if (n_latent) G[ev_days, 1] <- factor_shock * latent_sd
    firms <- sprintf("F%04d", seq_len(n_firms))
    beta <- stats::runif(n_firms, 0.5, 1.5)
    s_l <- stats::rnorm(n_firms, 0, 0.3)
    h_l <- stats::rnorm(n_firms, 0, 0.3)
    gam <- matrix(stats::rnorm(n_firms * n_latent), n_firms, n_latent)
    sig <- stats::runif(n_firms, 0.01, 0.03)
    # Selection on the first latent loading: rank on loading plus equal-size noise.
    score <- if (selection == "loading" && n_latent) gam[, 1] + stats::rnorm(n_firms) else stats::rnorm(n_firms)
    treated <- order(score, decreasing = TRUE)[seq_len(n_treated)]
    cohort <- rep(NA_integer_, n_firms)
    cohort[treated] <- rep_len(seq_len(n_cohorts), n_treated)
    R <- outer(rf + 0, rep(1, n_firms)) + outer(mkt - rf, beta) + outer(smb, s_l) +
      outer(hml, h_l) + G %*% t(gam) + sweep(matrix(stats::rnorm(n_days * n_firms), n_days), 2, sig, `*`)
    for (i in treated) {
      rel <- seq_len(n_days) - ev_days[cohort[i]]
      inw <- rel >= effect_window[1] & rel <= effect_window[2]
      R[inw, i] <- R[inw, i] + effect / sum(inw)
    }
    R <- pmax(R, -0.99)
    returns <- tibble::tibble(firm = rep(firms, each = n_days), date = rep(cal, n_firms),
                              ret = as.vector(R), mkt = rep(mkt, n_firms),
                              rf = rep(rf, n_firms), smb = rep(smb, n_firms),
                              hml = rep(hml, n_firms))
    events <- tibble::tibble(firm = firms[treated], event_date = cal[ev_days[cohort[treated]]])
    params <- tibble::tibble(firm = firms, treated = seq_len(n_firms) %in% treated, beta = beta,
                             smb = s_l, hml = h_l, sigma = sig)
    if (n_latent) params[paste0("gamma", seq_len(n_latent))] <- as.data.frame(gam)
    list(returns = returns, events = events[order(events$event_date, events$firm), ],
         params = params, effect = effect, effect_window = effect_window)
  })
}

#' Bias, RMSE and coverage of event-study estimators under misspecification
#'
#' Monte Carlo comparison in the spirit of Goldsmith-Pinkham and Lyu (2025,
#' Section 3): draw panels from [es_simulate_panel()], estimate the
#' cumulative effect over `window` with each model, and report bias, root
#' mean squared error, mean absolute error and the coverage of the
#' confidence interval from `test`.
#'
#' @param n_sims Number of simulated panels.
#' @param models Named list or character vector of models (names, or
#'   `es_model` objects).
#' @param window Window `c(start, end)` for the CAR; the true effect is the
#'   part of `effect` that falls inside it.
#' @param inference How the confidence interval is built:
#'   * `"t"` (default, fast): per-event abnormal returns from [es_fit()] and
#'     the `test` statistic of [es_test()]. With one event date every event
#'     shares that date's shocks, so the interval is too narrow for models
#'     that leave common shocks in the abnormal returns; this is part of
#'     what the simulation shows.
#'   * `"placebo"`: the cohort-level ATT of [es_att()] with placebo
#'     standard errors, as in Goldsmith-Pinkham and Lyu (2025). Slower:
#'     each model is re-estimated `n_placebo` times per simulation.
#' @param test For `inference = "t"`: the test statistic.
#' @param n_placebo For `inference = "placebo"`: placebo draws.
#' @param level Confidence level.
#' @param estimation_window,event_window Passed to [es_data()].
#' @param ... Arguments for [es_simulate_panel()] (e.g. `n_firms`,
#'   `selection`, `factor_shock`).
#' @param seed Optional seed.
#' @return An object of class `es_causal_sim`: a list with `summary` (one
#'   row per model: `model`, `n_sims`, `truth`, `mean_estimate`, `bias`,
#'   `rmse`, `mae`, `coverage`, `mean_se`), `raw` (one row per model and
#'   simulation) and `settings`.
#' @family simulation
#' @export
#' @examples
#' \donttest{
#' s <- es_causal_sim(n_sims = 3, models = c("market", "synth"), n_firms = 100, seed = 1)
#' s
#' }
es_causal_sim <- function(n_sims = 50L,
                          models = c("market", "ff3", "control", "did", "synth", "sdid", "gsynth"),
                          window = c(0L, 0L), inference = c("t", "placebo"), test = "t",
                          n_placebo = 50L, level = 0.95,
                          estimation_window = c(-250L, -11L), event_window = c(-5L, 10L),
                          ..., seed = NULL) {
  n_sims <- check_count(n_sims, "n_sims", min = 1)
  window <- check_window(window, "window")
  inference <- match_choice(inference, c("t", "placebo"), "inference")
  if (is.character(models)) models <- stats::setNames(as.list(models), models)
  es_check(length(names(models)) == length(models) && all(nzchar(names(models))),
           "`models` must be named.", fix = "Use e.g. `models = list(sc = es_model_synth())`.")
  sim_args <- list(...)
  sim_args$pre_days <- sim_args$pre_days %||% (-estimation_window[1] + 5L)
  sim_args$post_days <- sim_args$post_days %||% (event_window[2] + 5L)
  crit <- stats::qnorm(1 - (1 - level) / 2)
  with_seed(seed, {
    raw <- do.call(rbind, lapply(seq_len(n_sims), function(s) {
      sim <- do.call(es_simulate_panel, sim_args)
      ew <- sim$effect_window
      days <- seq(ew[1], ew[2])
      truth <- sim$effect * mean(days >= window[1] & days <= window[2])
      d <- es_data(sim$returns, sim$events, market = "mkt", rf = "rf",
                   factors = c(smb = "smb", hml = "hml"),
                   estimation_window = estimation_window, event_window = event_window,
                   quiet = TRUE)
      do.call(rbind, Map(function(nm, m) {
        res <- tryCatch(if (inference == "t") {
          tt <- es_test(es_fit(d, model = m, quiet = TRUE), test = test, window = window)
          q <- if (tt$distribution == "t") stats::qt(1 - (1 - level) / 2, tt$df) else crit
          c(tt$estimate, abs(tt$estimate / tt$statistic), q)
        } else {
          e <- es_att(d, m, window = window, n_placebo = n_placebo, conf = level)$estimate
          c(e$catt, e$se, crit)
        }, error = function(e) NULL)
        if (is.null(res)) return(NULL)
        data.frame(model = nm, sim = s, truth = truth, estimate = res[1], se = res[2],
                   covered = abs(res[1] - truth) <= res[3] * res[2], stringsAsFactors = FALSE)
      }, names(models), models))
    }))
    grp <- split(raw, factor(raw$model, levels = names(models)))
    summ <- do.call(rbind, lapply(grp[vapply(grp, nrow, 1L) > 0], function(g) {
      err <- g$estimate - g$truth
      data.frame(model = g$model[1], n_sims = nrow(g), truth = mean(g$truth),
                 mean_estimate = mean(g$estimate), bias = mean(err), rmse = sqrt(mean(err^2)),
                 mae = mean(abs(err)), coverage = mean(g$covered, na.rm = TRUE),
                 mean_se = mean(g$se, na.rm = TRUE), stringsAsFactors = FALSE)
    }))
    rownames(summ) <- NULL
    structure(list(summary = tibble::as_tibble(summ), raw = tibble::as_tibble(raw),
                   settings = list(n_sims = n_sims, window = window, inference = inference,
                                   test = test, n_placebo = n_placebo, level = level,
                                   sim_args = sim_args)),
              class = "es_causal_sim")
  })
}

#' @export
print.es_causal_sim <- function(x, ...) {
  s <- x$settings
  cat(sprintf("<es_causal_sim> %d simulations, CAR%s, %s interval (%.0f%%)\n",
              s$n_sims, window_label(s$window),
              if (s$inference == "t") paste(s$test, "test") else sprintf("placebo (%d draws)", s$n_placebo),
              100 * s$level))
  print(as.data.frame(x$summary), digits = 3, row.names = FALSE)
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_causal_sim <- function(x, ...) as_broom(x$summary)
