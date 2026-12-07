#' Subsample analysis with difference tests
#'
#' Splits the events into groups (for example size terciles, or good versus
#' bad news), runs [es_test()] within each group, and tests whether the
#' groups differ. A difference between two groups is tested with Welch's
#' two-sample t test on the measure (unequal variances) and the Wilcoxon
#' rank-sum (Mann-Whitney) test, which is robust to outliers; across all
#' groups, with the Kruskal-Wallis test and Welch's (1951) one-way ANOVA
#' (equal means, unequal variances).
#'
#' @param fit An `es_fit`.
#' @param by Name of an event column (carried from the `events` table of
#'   [es_data()]) defining the groups.
#' @param groups For a numeric `by`: the number of quantile groups (default
#'   3, terciles), labelled `Q1` (lowest) to `Qg`. Ignored for character,
#'   factor or logical `by`.
#' @param compare The two groups whose difference is tested, as
#'   `c(high, low)`; the difference is `high - low`. Default: the last and
#'   first group.
#' @param test,window,measure Passed to [es_test()]; `window` may be a list.
#' @param ... Further arguments for [es_test()].
#'
#' @return An object of class `es_split`: a list with `results` (tibble:
#'   `group` then the [es_test()] columns), `difference` (tibble, one row per
#'   window: `comparison`, `difference`, Welch `t_statistic`, `t_df`,
#'   `t_p_value`, Wilcoxon `w_statistic`, `w_p_value`, Kruskal-Wallis
#'   `kw_p_value`, Welch ANOVA `anova_p_value`, each `NA` when a group has
#'   too few events for it, as Welch's tests need two per group), `groups`
#'   (event id and group) and `fits` (one `es_fit`
#'   per group). `es_table()` makes a
#'   table of the group results; `autoplot()` draws the CAAR path of each
#'   group.
#'
#' @references
#' Kruskal, W. H., & Wallis, W. A. (1952). Use of ranks in one-criterion
#' variance analysis. *Journal of the American Statistical Association*,
#' 47(260), 583-621.
#'
#' Mann, H. B., & Whitney, D. R. (1947). On a test of whether one of two
#' random variables is stochastically larger than the other. *Annals of
#' Mathematical Statistics*, 18(1), 50-60.
#'
#' Welch, B. L. (1947). The generalization of "Student's" problem when
#' several different population variances are involved. *Biometrika*,
#' 34(1-2), 28-35.
#'
#' Welch, B. L. (1951). On the comparison of several mean values: An
#' alternative approach. *Biometrika*, 38(3-4), 330-336.
#' @family analyses
#' @export
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' sp <- es_split(fit, by = "size", groups = 3, test = c("t", "bmp"))
#' sp
#' es_table(sp)
es_split <- function(fit, by, groups = 3L, compare = NULL, test = c("t", "bmp"),
                     window = NULL, measure = c("car", "bhar"), ...) {
  check_fit(fit)
  check_string(by, "by")
  measure <- match_choice(measure, c("car", "bhar"), "measure")
  ev <- fit$events[match(fit$params$event_id, fit$events$event_id), , drop = FALSE]
  check_columns(ev, c(by = by), "the event table")
  v <- ev[[by]]
  g <- if (is.numeric(v)) {
    groups <- check_count(groups, "groups", min = 2)
    br <- unique(stats::quantile(v, seq(0, 1, length.out = groups + 1), na.rm = TRUE, names = FALSE))
    es_check(length(br) > 2, sprintf("`%s` has too few distinct values to split.", by))
    if (length(br) - 1 < groups) {
      es_warn(sprintf("`%s` has tied quantiles; using %d groups instead of %d.", by, length(br) - 1, groups),
        type = "groups"
      )
    }
    cut(v, br, include.lowest = TRUE, labels = paste0("Q", seq_len(length(br) - 1)))
  } else {
    factor(v)
  }
  lev <- levels(droplevels(g))
  es_check(length(lev) >= 2, sprintf("`%s` defines fewer than two groups.", by))
  compare <- compare %||% lev[c(length(lev), 1)]
  es_check(
    length(compare) == 2 && all(compare %in% lev),
    sprintf("`compare` must name two groups of %s.", fmt_vec(lev))
  )
  windows <- resolve_windows(window %||% default_window(fit$spec, measure), fit$spec)
  ids <- split(ev$event_id, g)
  fits <- lapply(stats::setNames(lev, lev), function(l) subset_fit(fit, ids[[l]]))
  res <- do.call(rbind, lapply(lev, function(l) {
    tested <- es_test(fits[[l]], test = test, window = windows, measure = measure, ...)
    cbind(group = l, tested, stringsAsFactors = FALSE)
  }))
  diff <- do.call(rbind, lapply(windows, function(w) {
    tb <- if (measure == "car") car_table(fit, w) else es_bhar(fit, w)
    y <- if (measure == "car") tb$car else tb$bhar
    gg <- g[match(tb$event_id, ev$event_id)]
    a <- y[gg %in% compare[1] & !is.na(y)]
    b <- y[gg %in% compare[2] & !is.na(y)]
    wt <- try_test(stats::t.test(a, b))
    wx <- try_test(suppressWarnings(stats::wilcox.test(a, b, exact = FALSE)))
    keep <- !is.na(y) & !is.na(gg)
    kw <- try_test(stats::kruskal.test(y[keep], droplevels(gg[keep])))
    an <- try_test(stats::oneway.test(y ~ g, data.frame(y = y[keep], g = droplevels(gg[keep]))))
    data.frame(
      window = window_label(w), comparison = paste(compare, collapse = " - "),
      difference = mean(a) - mean(b), t_statistic = unname(wt$statistic),
      t_df = unname(wt$parameter), t_p_value = wt$p.value,
      w_statistic = unname(wx$statistic), w_p_value = wx$p.value,
      kw_p_value = kw$p.value, anova_p_value = an$p.value, stringsAsFactors = FALSE
    )
  }))
  structure(
    list(
      results = tibble::as_tibble(res), difference = tibble::as_tibble(diff),
      groups = tibble::tibble(event_id = ev$event_id, group = as.character(g)),
      fits = fits, by = by, measure = measure
    ),
    class = "es_split"
  )
}

#' @export
print.es_split <- function(x, ...) {
  cat(sprintf(
    "<es_split> %s by `%s`: %s\n", toupper(x$measure), x$by,
    paste(sprintf("%s (%d)", names(table(x$groups$group)), as.integer(table(x$groups$group))),
      collapse = ", "
    )
  ))
  print(es_table(x, digits = 2), row.names = FALSE, right = FALSE)
  d <- x$difference
  cat("Difference tests:\n")
  print(
    data.frame(
      window = d$window, comparison = d$comparison,
      difference = sprintf("%.4f", d$difference),
      welch_t = sprintf("%.2f", d$t_statistic), p = format_p(d$t_p_value),
      wilcoxon_p = format_p(d$w_p_value), kruskal_p = format_p(d$kw_p_value),
      welch_anova_p = format_p(d$anova_p_value)
    ),
    row.names = FALSE, right = FALSE
  )
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_split <- function(x, conf.int = FALSE, conf.level = 0.95, ...) {
  tidy_tests(x$results, conf.int, conf.level)
}

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_split <- function(object, window = NULL, level = 0.95, ...) {
  a <- do.call(rbind, Map(
    function(f, g) cbind(group = g, es_aar(f, window = window, level = level)),
    object$fits, names(object$fits)
  ))
  a$group <- factor(a$group, levels = names(object$fits))
  ggplot2::ggplot(a, ggplot2::aes(
    x = .data$event_time, y = .data$caar, colour = .data$group,
    fill = .data$group
  )) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey50") +
    ggplot2::geom_vline(xintercept = 0, linetype = "dotted", colour = "grey40") +
    ggplot2::geom_ribbon(ggplot2::aes(ymin = .data$caar_low, ymax = .data$caar_high),
      alpha = 0.12, colour = NA
    ) +
    ggplot2::geom_line(linewidth = 0.8) +
    ggplot2::labs(
      x = "Trading day relative to event", y = "CAAR", colour = object$by,
      fill = object$by, title = sprintf("CAAR by %s", object$by)
    )
}

# A difference test that cannot run on these groups (too few events in one)
# reports NA rather than stopping the whole split.
try_test <- function(expr) {
  tryCatch(expr, error = function(e) list(statistic = NA_real_, parameter = NA_real_, p.value = NA_real_))
}
