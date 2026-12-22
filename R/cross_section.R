#' Cross-sectional regression of abnormal returns
#'
#' Regresses event-level CARs (or BHARs) on firm and event characteristics,
#' the second stage of most event studies: *which* firms reacted more?
#'
#' \deqn{CAR_i = X_i'\gamma + u_i.}
#'
#' **Weights.** CARs of volatile stocks are noisier, so OLS on CARs is
#' inefficient and its classical standard errors are wrong. `weights =
#' "wls"` weights each event by the inverse variance of its CAR,
#' \eqn{1/\widehat{Var}(CAR_i) = 1/(\hat\sigma_i^2 \iota'C_i\iota)} from the
#' estimation window (for BHARs \eqn{1/(\hat\sigma_i^2 L_i)}), as
#' recommended by Karafiath (1994) and Chandra and Balachandran (1990).
#' Weighting by inverse variance is the same as regressing standardised
#' CARs scaled the same way. Your own weights answer a different question:
#' with market capitalisation the coefficients describe the average dollar
#' rather than the average firm, and `"per_firm"` gives each event the
#' weight 1/(number of its firm's events in the sample), so serial
#' announcers count once. Events with a missing or zero weight are dropped.
#' Every standard error below applies to any weights, as the sandwich forms
#' for weighted least squares (what `sandwich::vcovHC()` and
#' `sandwich::vcovCL()` give for `lm(weights = )`).
#'
#' **Standard errors.** `"HC3"` (default) is the jackknife-like
#' heteroskedasticity-consistent estimator of MacKinnon and White (1985),
#' which keeps its size in the small samples typical of event studies
#' (Long and Ervin 2000); White's (1980) `"HC0"`, its \eqn{n/(n-k)}
#' version `"HC1"` (Stata's `robust`), `"HC2"`, `"classical"` and
#' `"cluster"` are also available. With 40 events, HC1 rejected a true
#' null slope 8% of the time at the 5% level in simulations; HC3, 6%. With
#' `se = "cluster"`, `cluster` names one or two variables: `"date"` (the
#' event's trading date, for events that share calendar dates and hence
#' market-wide shocks) or any event column such as an industry code. Two
#' variables give two-way clustering (Cameron, Gelbach and Miller 2011;
#' Petersen 2009). Clustered t statistics use \eqn{G-1} degrees of freedom
#' with \eqn{G} the smallest number of clusters.
#'
#' **Portfolio approach.** With `portfolio = TRUE` (an `es_fit` input and
#' CARs only), inference follows Sefcik and Thompson (1986): each
#' coefficient \eqn{\hat\gamma_k = \sum_i w_{ki} CAR_i} is the CAR of a
#' portfolio with weights \eqn{w_k}, the \eqn{k}-th row of
#' \eqn{(X'\Omega X)^{-1}X'\Omega}. Its standard error comes from the time
#' series of that portfolio's abnormal returns in the estimation window
#' (aligned by relative day), \eqn{se_k = \sqrt{L}\, s_k}, so it absorbs
#' cross-sectional correlation and heteroskedasticity of returns; the t
#' statistic has \eqn{T-1} degrees of freedom. Estimates equal the
#' regression's; only the standard errors change. Because the variance
#' comes from the estimation window, it misses event-induced variance:
#' when the event doubles return variance, the slope test rejects a true
#' null about twice as often as it should (as Patell's test does). The
#' heteroskedasticity-consistent errors use event-window CARs and do not.
#'
#' @param x An `es_fit`, or a data frame of event-level results such as
#'   [es_car()] output (WLS then needs `var_car`, clustering by `"date"`
#'   needs `trading_date`).
#' @param formula Model formula with the measure on the left, e.g.
#'   `car ~ size + surprise`. Variables come from the event table (columns
#'   you put in `events` are carried along) and from `data`.
#' @param window Window for the CAR or BHAR. Default `c(-1, 1)` for CARs.
#' @param measure `"car"` (default) or `"bhar"`.
#' @param weights `"ols"` (default), `"wls"` (inverse CAR variance), the
#'   name of a numeric event column with non-negative weights such as market
#'   capitalisation (WLS with those weights), or `"per_firm"` (WLS with each
#'   firm counted once). A column called `per_firm` is an error, so the
#'   keyword cannot be mistaken for it.
#' @param se `"HC3"` (default), `"HC0"`, `"HC1"`, `"HC2"`, `"classical"` or
#'   `"cluster"`.
#' @param cluster One or two clustering variables for `se = "cluster"`:
#'   `"date"` or event column names. Default `"date"`.
#' @param portfolio Use the Sefcik-Thompson portfolio standard errors?
#' @param data Optional data frame of further event characteristics with an
#'   `event_id` column, joined to the event table.
#'
#' @return An object of class `es_cross_section` with `coef` (tibble:
#'   `term`, `estimate`, `std_error`, `statistic`, `df`, `p_value`,
#'   `stars`), `vcov`, `vif` (variance inflation factor
#'   \eqn{1/(1-R_j^2)} of each regressor, uncentred without an intercept;
#'   above 10 is the usual multicollinearity flag), `n`, `r_squared`, `adj_r_squared`, `data` (the
#'   estimation sample), `formula` and the settings. `tidy()`, `glance()`,
#'   `print()`; combine several in [es_table()] for a regression table.
#'   `autoplot()` draws the coefficients with confidence intervals.
#'
#' @references
#' Cameron, A. C., Gelbach, J. B., & Miller, D. L. (2011). Robust inference
#' with multiway clustering. *Journal of Business & Economic Statistics*,
#' 29(2), 238-249.
#'
#' Chandra, R., & Balachandran, B. V. (1990). A synthesis of alternative
#' testing procedures in event studies. *Contemporary Accounting Research*,
#' 6(2), 611-640.
#'
#' Karafiath, I. (1994). On the efficiency of least squares regression with
#' security abnormal returns as the dependent variable. *Journal of
#' Financial and Quantitative Analysis*, 29(2), 279-300.
#'
#' Long, J. S., & Ervin, L. H. (2000). Using heteroscedasticity consistent
#' standard errors in the linear regression model. *The American
#' Statistician*, 54(3), 217-224.
#'
#' MacKinnon, J. G., & White, H. (1985). Some heteroskedasticity-consistent
#' covariance matrix estimators with improved finite sample properties.
#' *Journal of Econometrics*, 29(3), 305-325.
#'
#' Petersen, M. A. (2009). Estimating standard errors in finance panel data
#' sets. *Review of Financial Studies*, 22(1), 435-480.
#'
#' Sefcik, S. E., & Thompson, R. (1986). An approach to statistical
#' inference in cross-sectional models with security abnormal returns as
#' dependent variable. *Journal of Accounting Research*, 24(2), 316-334.
#'
#' White, H. (1980). A heteroskedasticity-consistent covariance matrix
#' estimator and a direct test for heteroskedasticity. *Econometrica*,
#' 48(4), 817-838.
#' @family analyses
#' @export
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' cs <- es_cross_section(fit, car ~ size + true_beta, window = c(-1, 1))
#' cs
#' autoplot(cs)
#' es_cross_section(fit, car ~ size, weights = "wls", se = "HC3")
#' fit$events$mcap <- exp(fit$events$size) # `size` is log market cap
#' es_cross_section(fit, car ~ true_beta, weights = "mcap")
#' es_cross_section(fit, car ~ size, portfolio = TRUE)
es_cross_section <- function(x, formula, window = NULL, measure = c("car", "bhar"),
                             weights = c("ols", "wls"),
                             se = c("HC3", "HC0", "HC1", "HC2", "classical", "cluster"),
                             cluster = "date", portfolio = FALSE, data = NULL) {
  measure <- match_choice(measure, c("car", "bhar"), "measure")
  own <- is.character(weights) && length(weights) == 1 && !weights %in% c("ols", "wls")
  if (!own) weights <- match_choice(weights, c("ols", "wls"), "weights")
  se <- match_choice(se, c("HC3", "HC0", "HC1", "HC2", "classical", "cluster"), "se")
  es_check(
    inherits(formula, "formula") && length(formula) == 3,
    "`formula` must be a two-sided formula such as `car ~ size`."
  )
  es_check(!portfolio || (inherits(x, "es_fit") && measure == "car"),
    "`portfolio = TRUE` needs an es_fit and CARs.",
    fix = "Pass the es_fit object and `measure = \"car\"`."
  )
  tab <- event_table(x, window, measure)
  if (!is.null(data)) {
    check_columns(data, c(event_id = "event_id"), "data")
    extra <- setdiff(names(data), names(tab))
    tab <- cbind(tab, data[match(tab$event_id, data$event_id), extra, drop = FALSE])
  }
  if (se == "cluster") {
    tab$date <- tab$trading_date %||% tab$date
    check_columns(tab, stats::setNames(cluster, cluster), "the event table",
      args = rep("cluster", length(cluster))
    )
    es_check(length(cluster) %in% 1:2, "`cluster` takes one or two variables.")
  }
  vars <- unique(c(all.vars(formula), if (se == "cluster") cluster))
  check_columns(tab, stats::setNames(vars, vars), "the event table", args = rep("formula", length(vars)))
  if (own) check_weights(weights, tab, "the event table")
  if (identical(weights, "per_firm")) check_columns(tab, c(weights = "firm"), "the event table")
  w <- if (weights == "wls") 1 / event_variance(tab, x, measure) else NULL
  keep <- stats::complete.cases(tab[vars]) & (is.null(w) | is.finite(w %||% 1))
  if (own) {
    w <- user_weights(weights, tab, keep)
    keep <- !is.na(w)
  }
  tab <- tab[keep, , drop = FALSE]
  mf <- stats::model.frame(formula, as.data.frame(tab))
  X <- stats::model.matrix(formula, mf)
  y <- stats::model.response(mf)
  es_check(nrow(X) > ncol(X) + 1, sprintf("Only %d events for %d coefficients.", nrow(X), ncol(X)),
    type = "no_events", fix = "Use fewer regressors or more events."
  )
  f <- ls_fit(X, y, w[keep], se = se, cluster = if (se == "cluster") tab[cluster])
  coef <- coef_table(f)
  if (portfolio) {
    ps <- portfolio_se(x, tab, X, w[keep], coef, window_of(x, window, measure))
    coef <- ps$coef
    f$vcov[] <- ps$vcov
  }
  n <- f$n
  structure(
    list(
      coef = coef, vcov = f$vcov, residuals = f$residuals, fitted = y - f$residuals,
      vif = vif(X), n = n, r_squared = f$r_squared,
      adj_r_squared = 1 - (1 - f$r_squared) * (n - 1) / (n - f$k),
      sigma = f$sigma, data = tibble::as_tibble(tab), formula = formula,
      measure = measure, window = window_of(x, window, measure),
      weights = weights, se = if (portfolio) "portfolio" else se,
      cluster = if (se == "cluster") cluster
    ),
    class = "es_cross_section"
  )
}

window_of <- function(x, window, measure) {
  if (!inherits(x, "es_fit")) {
    return(window)
  }
  check_sub_window(window %||% default_window(x$spec, measure), x$spec)
}

weights_label <- function(w) {
  switch(w, ols = "OLS", wls = "WLS", per_firm = "WLS with each firm once", sprintf("WLS by %s", w))
}

# Event-level table with the event's trading date for clustering.
event_table <- function(x, window, measure) {
  if (!inherits(x, "es_fit")) {
    es_check(is.data.frame(x), "`x` must be an es_fit or a data frame of event-level results.",
      fix = "Pass es_fit(...) or es_car(...) output."
    )
    return(as.data.frame(x))
  }
  w <- window_of(x, window, measure)
  tab <- if (measure == "car") car_table(x, w) else es_bhar(x, w)
  tab$trading_date <- x$events$trading_date[match(tab$event_id, x$events$event_id)]
  as.data.frame(tab)
}

# Variance of each event's measure for WLS weights.
event_variance <- function(tab, x, measure) {
  if (measure == "car") {
    es_check("var_car" %in% names(tab), "`weights = \"wls\"` needs the `var_car` column.",
      fix = "Pass the es_fit, or es_car() output."
    )
    return(tab$var_car)
  }
  es_check(inherits(x, "es_fit"), "WLS for BHARs needs the es_fit.", fix = "Pass the es_fit object.")
  x$params$sigma[match(tab$event_id, x$params$event_id)]^2 * tab$n_days
}

# Variance inflation factors 1 / (1 - R_j^2) of the non-intercept columns,
# each regressed on the others with an intercept. Without an intercept in the
# model the centred R_j^2 is meaningless (dummies for every level sum to one),
# so the uncentred VIF of Belsley, Kuh and Welsch (1980) is used instead.
vif <- function(X) {
  centred <- "(Intercept)" %in% colnames(X)
  X <- X[, colnames(X) != "(Intercept)", drop = FALSE]
  if (ncol(X) < 2) {
    return(stats::setNames(rep(1, ncol(X)), colnames(X)))
  }
  stats::setNames(vapply(seq_len(ncol(X)), function(j) {
    Z <- X[, -j, drop = FALSE]
    e <- stats::lm.fit(if (centred) cbind(1, Z) else Z, X[, j])$residuals
    sum((X[, j] - centred * mean(X[, j]))^2) / sum(e^2)
  }, 0), colnames(X))
}

# Sefcik and Thompson (1986): each coefficient is a portfolio of CARs; its
# variance comes from the time series of the portfolio's estimation-window ARs.
portfolio_se <- function(fit, tab, X, w, coef, window) {
  W <- t(solve(crossprod(X * sqrt(w %||% 1)), t(X * (w %||% 1)))) # N x k weights
  est <- fit$ar[fit$ar$window == "estimation", , drop = FALSE]
  R <- tapply(est$ar, list(est$event_id, est$event_time), sum)[tab$event_id, , drop = FALSE]
  R <- R[, colSums(is.na(R)) == 0, drop = FALSE]
  es_check(ncol(R) > 2, "Too few estimation days shared by all events for the portfolio method.",
    type = "no_events", fix = "Use `portfolio = FALSE`."
  )
  P <- crossprod(W, R) # k x T portfolio ARs
  V <- (diff(window) + 1) * stats::cov(t(P)) # window length x daily covariance
  coef$std_error <- unname(sqrt(diag(V)))
  coef$statistic <- coef$estimate / coef$std_error
  coef$df <- ncol(R) - 1
  coef$p_value <- 2 * stats::pt(-abs(coef$statistic), coef$df)
  coef$stars <- sig_stars(coef$p_value)
  list(coef = coef, vcov = V)
}

#' @export
print.es_cross_section <- function(x, ...) {
  lab <- if (x$measure == "bhar") "BHAR" else "CAR"
  cat(sprintf(
    "<es_cross_section> %s%s on %d events: %s, %s standard errors%s\n", lab,
    if (is.null(x$window)) "" else window_label(x$window), x$n, weights_label(x$weights),
    x$se, if (!is.null(x$cluster)) sprintf(" (by %s)", paste(x$cluster, collapse = " and ")) else ""
  ))
  cf <- as.data.frame(x$coef)
  print(data.frame(
    term = cf$term, estimate = sprintf("%.5f", cf$estimate),
    std_error = sprintf("%.5f", cf$std_error), t = sprintf("%.2f", cf$statistic),
    p_value = format_p(cf$p_value), sig = cf$stars
  ), row.names = FALSE, right = FALSE)
  cat(sprintf("  R-squared %.3f, adjusted %.3f", x$r_squared, x$adj_r_squared))
  if (length(x$vif)) cat(sprintf("; largest VIF %.1f (%s)", max(x$vif), names(which.max(x$vif))))
  cat("\n")
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_cross_section <- function(x, conf.int = FALSE, conf.level = 0.95, ...) {
  as_broom(x$coef, conf.int, conf.level)
}

#' @rdname es_tidiers
#' @exportS3Method generics::glance
glance.es_cross_section <- function(x, ...) {
  tibble::tibble(
    r.squared = x$r_squared, adj.r.squared = x$adj_r_squared, sigma = x$sigma,
    df.residual = x$coef$df[1], nobs = x$n, measure = x$measure,
    window = if (is.null(x$window)) NA_character_ else window_label(x$window),
    weights = x$weights, se = x$se,
    max_vif = if (length(x$vif)) max(x$vif) else NA_real_
  )
}

#' @rdname es_autoplot
#' @param intercept For `es_cross_section` and `es_cross_section_days`: show
#'   the intercept (default `FALSE`).
#' @exportS3Method ggplot2::autoplot
autoplot.es_cross_section <- function(object, level = 0.95, intercept = FALSE, ...) {
  cf <- object$coef
  if (!intercept) cf <- cf[cf$term != "(Intercept)", , drop = FALSE]
  q <- stats::qt(1 - (1 - level) / 2, pmax(cf$df, 1))
  cf$low <- cf$estimate - q * cf$std_error
  cf$high <- cf$estimate + q * cf$std_error
  cf$term <- factor(cf$term, levels = rev(cf$term))
  lab <- if (object$measure == "bhar") "BHAR" else "CAR"
  ggplot2::ggplot(cf, ggplot2::aes(x = .data$estimate, y = .data$term)) +
    ggplot2::geom_vline(xintercept = 0, linetype = "dashed", colour = "grey40") +
    ggplot2::geom_pointrange(ggplot2::aes(xmin = .data$low, xmax = .data$high),
      colour = "#4C72B0", size = 0.4
    ) +
    ggplot2::labs(
      x = "Coefficient", y = NULL,
      title = sprintf(
        "Cross-sectional regression of %s%s", lab,
        if (is.null(object$window)) "" else window_label(object$window)
      ),
      subtitle = sprintf(
        "N = %d; %s, %s standard errors; %g%% confidence intervals",
        object$n, weights_label(object$weights), object$se, 100 * level
      )
    )
}
