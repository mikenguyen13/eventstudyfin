#' Simulate what keeping or excluding events does
#'
#' Monte Carlo check of the two exclusion choices that the literature has
#' not settled, on data with a known effect: what each choice estimates, and
#' its bias, RMSE, size and power.
#'
#' * **Repeated events of a firm** (`events_per_firm > 1`): the
#'   [es_data()] `overlap` actions `"mask"`, `"flag"` and `"drop"`. With
#'   events closer together than the estimation window, `"drop"` keeps only
#'   each firm's first event; if the effect changes with the event's order
#'   (`abnormal` with one value per order), it then estimates the
#'   first-event effect, not the average.
#' * **Confounding news** (`confounded > 0`): that share of events also
#'   carries other news, with abnormal return
#'   \eqn{N(\mu_c, \sigma_c^2)} (`confound_return`, `confound_sd`) over the
#'   same days. `"keep"` is unbiased for the average effect only if the news
#'   averages zero; `"exclude"` only if confounded events have the same
#'   effect as the others (`confound_abnormal`). Neither condition can be
#'   checked in the data, which is why McWilliams and Siegel (1997)'s advice
#'   to exclude remains contested: report both.
#'
#' `truth` is the average effect over all simulated events, the usual
#' target; `truth_kept` is the average over the events an action keeps. An
#' action with `mean_estimate` near `truth_kept` but not `truth` has changed
#' the population rather than the estimate. With `abnormal = 0` the
#' rejection rate is the test's size, otherwise its power.
#'
#' @param n_sims Number of simulated samples.
#' @param n_events Events per sample.
#' @param abnormal Event effect, one number or one per event order (first,
#'   second, ... event of a firm; the last value repeats).
#' @param events_per_firm,event_spacing Passed to [es_simulate()].
#' @param confounded Share of events with confounding news.
#' @param confound_return,confound_sd Mean and standard deviation of the
#'   news's abnormal return.
#' @param confound_abnormal Event effect of confounded events; `NULL` (the
#'   default) uses `abnormal`.
#' @param model,test,window Passed to [es_fit()] and [es_test()]. The true
#'   effect is the part of each event's effect that falls in `window`.
#' @param alpha Significance level.
#' @param estimation_window,event_window Passed to [es_data()].
#' @param ... Further arguments for [es_simulate()] (e.g. `event_variance`,
#'   `abnormal_window`, `dist`, `cross_correlation`).
#' @param seed Optional seed; the global random-number state is restored.
#'
#' @return An object of class `es_exclusion_sim`: a list with `summary`
#'   (one row per `overlap` action, `confounded` action and test: `n_sims`,
#'   `n_events` kept, `truth`, `truth_kept`, `mean_estimate`, `bias` and
#'   `rmse` against `truth`, `rejection_rate`, `mc_se`), `raw` (one row per
#'   simulation, action and test) and `settings`.
#' @references
#' Aktas, N., de Bodt, E., & Cousin, J.-G. (2007). Event studies with a
#' contaminated estimation period. *Journal of Corporate Finance*, 13(1),
#' 129-145.
#'
#' Fuller, K., Netter, J., & Stegemoller, M. (2002). What do returns to
#' acquiring firms tell us? Evidence from firms that make many
#' acquisitions. *Journal of Finance*, 57(4), 1763-1793.
#'
#' Karafiath, I. (1988). Using dummy variables in the event methodology.
#' *Financial Review*, 23(3), 351-357.
#'
#' McWilliams, A., & Siegel, D. (1997). Event studies in management
#' research: Theoretical and empirical issues. *Academy of Management
#' Journal*, 40(3), 626-657.
#' @family simulation
#' @export
#' @examples
#' \donttest{
#' # Quarterly events whose effect fades after a firm's first one
#' s <- es_exclusion_sim(
#'   n_sims = 2, n_events = 40, abnormal = c(0.02, 0.005),
#'   events_per_firm = 4, test = "t", seed = 1
#' )
#' s
#'
#' # News on 30% of events that moves the price by +1% on average
#' es_exclusion_sim(
#'   n_sims = 2, n_events = 40, confounded = 0.3,
#'   confound_return = 0.01, test = "t", seed = 1
#' )
#' }
es_exclusion_sim <- function(n_sims = 100L, n_events = 200L, abnormal = 0.01,
                             events_per_firm = 1L, event_spacing = 63L,
                             confounded = 0, confound_return = 0, confound_sd = 0.02,
                             confound_abnormal = NULL, model = "market",
                             test = c("t", "bmp"), window = c(0L, 0L), alpha = 0.05,
                             estimation_window = c(-250L, -11L), event_window = c(-10L, 10L),
                             ..., seed = NULL) {
  n_sims <- check_count(n_sims, "n_sims", min = 1)
  n_events <- check_count(n_events, "n_events", min = 2)
  events_per_firm <- check_count(events_per_firm, "events_per_firm", min = 1)
  window <- check_window(window, "window")
  es_check(
    is.numeric(abnormal) && length(abnormal) >= 1 && !anyNA(abnormal),
    "`abnormal` must be a number, or one per event order."
  )
  es_check(
    is.numeric(confounded) && length(confounded) == 1 && confounded >= 0 && confounded < 1,
    "`confounded` must be a share in [0, 1)."
  )
  es_check(
    is.null(confound_abnormal) || (is.numeric(confound_abnormal) && length(confound_abnormal) == 1),
    "`confound_abnormal` must be NULL or one number."
  )
  sim_args <- list(...)
  sim_args$pre_days <- sim_args$pre_days %||% (-estimation_window[1] + 5L)
  sim_args$post_days <- sim_args$post_days %||% (event_window[2] + 5L)
  aw <- sim_args$abnormal_window %||% c(0L, 0L)
  aw <- seq(aw[1], aw[2])
  inside <- mean(aw >= window[1] & aw <= window[2])
  overlaps <- if (events_per_firm > 1) c("mask", "flag", "drop") else "mask"
  news <- if (confounded > 0) c("keep", "exclude") else "keep"
  # es_simulate() orders events by firm, so this is each event's order
  order <- rep_len(seq_len(events_per_firm), n_events)
  with_seed(seed, {
    raw <- do.call(rbind, lapply(seq_len(n_sims), function(s) {
      focal <- abnormal[pmin(order, length(abnormal))]
      hit <- stats::runif(n_events) < confounded
      if (!is.null(confound_abnormal)) focal[hit] <- confound_abnormal
      other <- hit * (confound_return + confound_sd * stats::rnorm(n_events))
      sim <- do.call(es_simulate, c(list(
        n_events = n_events, abnormal = focal + other,
        events_per_firm = events_per_firm, event_spacing = event_spacing
      ), sim_args))
      id <- paste0(sim$events$firm, "_", sim$events$event_date)
      truth <- focal * inside
      do.call(rbind, lapply(overlaps, function(o) {
        d <- es_data(sim$returns, sim$events,
          market = "mkt", rf = "rf",
          factors = c(smb = "smb", hml = "hml", rmw = "rmw", cma = "cma", umd = "umd"),
          estimation_window = estimation_window, event_window = event_window,
          overlap = o, quiet = TRUE
        )
        f <- es_fit(d, model = model, quiet = TRUE)
        do.call(rbind, lapply(news, function(nw) {
          ff <- if (nw == "keep") f else subset_fit(f, id[!hit])
          tt <- es_test(ff, test = test, window = window)
          kept <- id %in% ff$params$event_id
          data.frame(
            sim = s, overlap = o, confounded = nw, test = tt$test, n_events = sum(kept),
            truth = mean(truth), truth_kept = mean(truth[kept]), estimate = tt$estimate,
            p_value = tt$p_value, stringsAsFactors = FALSE
          )
        }))
      }))
    }))
    key <- paste(raw$overlap, raw$confounded, raw$test, sep = "\r")
    summ <- do.call(rbind, lapply(split(raw, factor(key, levels = unique(key))), function(g) {
      err <- g$estimate - g$truth
      p <- mean(g$p_value < alpha, na.rm = TRUE)
      data.frame(
        overlap = g$overlap[1], confounded = g$confounded[1], test = g$test[1],
        n_sims = nrow(g), n_events = mean(g$n_events), truth = mean(g$truth),
        truth_kept = mean(g$truth_kept), mean_estimate = mean(g$estimate),
        bias = mean(err), rmse = sqrt(mean(err^2)), rejection_rate = p,
        mc_se = sqrt(p * (1 - p) / nrow(g)), stringsAsFactors = FALSE
      )
    }))
    rownames(summ) <- NULL
    structure(
      list(
        summary = tibble::as_tibble(summ), raw = tibble::as_tibble(raw),
        settings = list(
          n_sims = n_sims, n_events = n_events, abnormal = abnormal,
          events_per_firm = events_per_firm, event_spacing = event_spacing,
          confounded = confounded, confound_return = confound_return,
          confound_sd = confound_sd, confound_abnormal = confound_abnormal,
          model = model, window = window, alpha = alpha, sim_args = sim_args
        )
      ),
      class = "es_exclusion_sim"
    )
  })
}

#' @export
print.es_exclusion_sim <- function(x, ...) {
  s <- x$settings
  cat(sprintf(
    "<es_exclusion_sim> %d simulations of %d events (%d per firm, %.0f%% confounded), CAR%s\n",
    s$n_sims, s$n_events, s$events_per_firm, 100 * s$confounded, window_label(s$window)
  ))
  print(as.data.frame(x$summary), digits = 3, row.names = FALSE)
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_exclusion_sim <- function(x, ...) as_broom(x$summary)
