#' Market models with time-varying beta
#'
#' Two market models whose beta changes over the estimation window, used like
#' any other model (`es_fit(d, model = es_model_dcc())`):
#'
#' | name | expected return | variance of AR | beta |
#' |---|---|---|---|
#' | `"rolling"` | \eqn{\alpha + \beta R_{mt}}, OLS on the `width` days nearest the event | \eqn{\sigma^2} of those days | constant |
#' | `"dcc"` | \eqn{\mu_i + \beta_{T+k}(R_{mt} - \mu_m)} | forecast \eqn{h_{11,T+k}(1 - \rho_{T+k}^2)} | \eqn{H_{12,t}/H_{22,t}}, DCC-GARCH(1,1) |
#'
#' **Rolling window.** The market model is fitted by OLS on the `width`
#' trading days of the estimation window nearest the event (the last ones
#' for a pre-event window, the first for a post-event one), so expected
#' returns use the most recent beta. The window is not rolled into the event
#' window, where the event itself would contaminate the beta. Sigma, the
#' degrees of freedom (`width - 2` with no missing days) and the
#' prediction-error correction \eqn{X_0(X_s'X_s)^{-1}X_0'} all come from that
#' sub-sample. Estimation-window residuals are those of the same fitted
#' model on every estimation day. Rolling regressions of the same width over
#' the whole estimation window describe how stable the beta was: `fit$params`
#' reports the mean, SD, minimum and maximum of that beta path (`beta_mean`,
#' `beta_sd`, `beta_min`, `beta_max`) and a Chow (1960) test of equal
#' intercept and slope before and within the sub-sample (`chow_f`, F with 2
#' and \eqn{n - 4} df, and `chow_p`; `NA` with fewer than 3 earlier days).
#' A small `chow_p` says the recent beta differs from the earlier one, the
#' case for a rolling window; a large one favours the more precise
#' full-window market model. Fewer than `min_obs` complete days in the
#' sub-sample is an error (the event is dropped).
#'
#' **DCC-GARCH.** Firm and market returns are demeaned and each gets a
#' GARCH(1,1) (Bollerslev 1986) fitted by variance-targeted Gaussian QML.
#' The correlation of the standardised residuals \eqn{z_t} follows Engle's
#' (2002) DCC(1,1),
#' \deqn{Q_t = (1 - a - b)\bar{Q} + a z_{t-1}z_{t-1}' + b Q_{t-1},\quad
#'   \rho_t = q_{12,t}/\sqrt{q_{11,t}q_{22,t}},}
#' with correlation targeting (\eqn{\bar{Q}} the sample correlation of
#' \eqn{z_t}), \eqn{a, b \ge 0}, \eqn{a + b < 1}, fitted by QML on the
#' correlation part of the likelihood. The beta is the conditional
#' regression slope \eqn{\beta_t = H_{12,t}/H_{22,t} = \rho_t
#' \sqrt{h_{1t}/h_{2t}}} (Bollerslev, Engle and Wooldridge 1988).
#'
#' In the event window, \eqn{k} days after the last estimation day \eqn{T},
#' the variances are the GARCH \eqn{k}-step forecasts and the correlation is
#' Engle and Sheppard's (2001) forecast \eqn{\rho_{T+k} \approx \bar{\rho} +
#' (a + b)^{k-1}(\rho_{T+1} - \bar{\rho})}. The expected return is the
#' conditional mean of the firm given the market under the fitted bivariate
#' model, \eqn{\mu_i + \beta_{T+k}(R_{mt} - \mu_m)}, so the intercept
#' \eqn{\mu_i - \beta_{T+k}\mu_m} moves with the beta; with constant
#' variances and correlation it is exactly the OLS market model. The abnormal
#' return variance is the forecast *residual* variance of the firm given the
#' market, \eqn{h_{11,T+k}(1 - \rho_{T+k}^2)}, one value per event day, not
#' the firm's total variance or an average of past variances. As for the
#' GARCH models ([es_models_extra]), the market-model term
#' \eqn{X_0(X'X)^{-1}X_0'} is added for estimation error in the mean (exact
#' in the constant-parameter limit), and the degrees of freedom are
#' \eqn{n - 2} for the intercept and slope of the mean equation; the
#' variance parameters are not counted. For a post-event estimation window
#' the long-run (unconditional) forecasts are used. If the DCC likelihood
#' cannot be maximised the model falls back to a constant correlation
#' (\eqn{a = b = 0}) with a warning.
#'
#' `fit$params` holds `dcc_a`, `dcc_b`, `dcc_persistence` (\eqn{a + b}),
#' `rho_bar`, the GARCH parameters of each leg (`firm_omega`, `firm_arch`,
#' `firm_garch`, `firm_persistence`, and the same for `market_`), the
#' summaries of the in-sample beta path (`beta_mean`, `beta_sd`, `beta_min`,
#' `beta_max`, `beta_last`) and `dcc_converged`.
#' The coefficients `alpha` and `beta_market` are the one-step-ahead values
#' \eqn{\mu_i - \beta_{T+1}\mu_m} and \eqn{\beta_{T+1}}. [es_beta_path()]
#' returns the whole beta path of either model.
#'
#' @param width For `es_model_rolling()`: window length in trading days.
#' @param min_obs For `es_model_rolling()`: fewest complete days a window
#'   needs.
#' @return An `es_model` object.
#' @references
#' Bollerslev, T. (1986). Generalized autoregressive conditional
#' heteroskedasticity. *Journal of Econometrics*, 31(3), 307-327.
#'
#' Bollerslev, T., Engle, R. F., & Wooldridge, J. M. (1988). A capital asset
#' pricing model with time-varying covariances. *Journal of Political
#' Economy*, 96(1), 116-131.
#'
#' Chow, G. C. (1960). Tests of equality between sets of coefficients in two
#' linear regressions. *Econometrica*, 28(3), 591-605.
#'
#' Engle, R. F. (2002). Dynamic conditional correlation: A simple class of
#' multivariate generalized autoregressive conditional heteroskedasticity
#' models. *Journal of Business & Economic Statistics*, 20(3), 339-350.
#'
#' Engle, R. F., & Sheppard, K. (2001). Theoretical and empirical properties
#' of dynamic conditional correlation multivariate GARCH. NBER Working Paper
#' 8554.
#'
#' MacKinlay, A. C. (1997). Event studies in economics and finance.
#' *Journal of Economic Literature*, 35(1), 13-39.
#' @name es_models_tv
#' @family models
#' @examples
#' d <- es_data(sim_returns, sim_events, market = "mkt")
#' r <- es_fit(d, model = es_model_rolling(width = 60))
#' r$params[, c("event_id", "beta_market", "beta_sd", "chow_p")]
#' g <- es_fit(es_data(sim_returns, sim_events[1:5, ], market = "mkt"), model = es_model_dcc())
#' g$params[, c("event_id", "beta_market", "dcc_a", "dcc_b")]
NULL

#' @rdname es_models_tv
#' @export
es_model_rolling <- function(width = 60L, min_obs = 30L) {
  width <- check_count(width, "width", min = 3)
  min_obs <- check_count(min_obs, "min_obs", min = 3)
  es_check(min_obs <= width, sprintf("`min_obs` (%d) exceeds `width` (%d).", min_obs, width),
           fix = sprintf("Use `min_obs = %d` or a larger `width`.", width))
  es_model("rolling", requires = "market", predict = market_predict, forecast_cov = market_cov,
           label = sprintf("Rolling market model (%d days)", width),
           reference = "Chow (1960); MacKinlay (1997)", fit = function(data) {
    t <- data$event_time
    # a window entirely after day 0 is a post-event one: its first days are nearest
    near <- if (min(t) > 0) t < min(t) + width else t > max(t) - width
    es_check(sum(near) >= min_obs,
             sprintf("Only %d complete days in the %d-day window nearest the event (min_obs = %d).",
                     sum(near), width, min_obs), type = "model")
    s <- data[near, , drop = FALSE]
    b <- qr.coef(qr(cbind(1, s$market)), s$ret)
    es_check(all(is.finite(b)), "The market return is constant in the rolling window.",
             type = "collinear")
    f <- market_fitted(s, b[[1]], b[[2]])
    f$residuals <- data$ret - b[[1]] - b[[2]] * data$market
    o <- order(t)
    f$beta_path <- roll_beta(t[o], data$market[o], data$ret[o], width, min_obs)
    f$params <- c(beta_summary(f$beta_path$beta), chow_test(data, near))
    f
  })
}

# OLS slopes over windows of `width` days ending on each observed day (t
# sorted), from running sums. Only windows inside the sample are kept, or the
# whole sample if it is shorter than `width`.
roll_beta <- function(t, x, y, width, min_obs) {
  x <- x - mean(x)  # centring keeps the moment differences accurate
  y <- y - mean(y)
  lo <- findInterval(t - width, t)
  win <- function(v) {
    s <- cumsum(c(0, v))
    s[-1] - s[lo + 1]
  }
  n <- win(rep(1, length(t)))
  sx <- win(x)
  beta <- (win(x * y) - sx * win(y) / n) / (win(x^2) - sx^2 / n)
  keep <- n >= min_obs & is.finite(beta) & (t - width >= t[1] - 1 | seq_along(t) == length(t))
  data.frame(event_time = t[keep], beta = beta[keep])
}

# Chow (1960) test of equal market-model coefficients in the rows outside and
# inside `near`.
chow_test <- function(data, near) {
  n1 <- sum(!near)
  n <- nrow(data)
  if (n1 < 3) return(list(chow_f = NA_real_, chow_p = NA_real_))
  rss <- function(i) sum(stats::lm.fit(cbind(1, data$market[i]), data$ret[i])$residuals^2)
  r <- rss(!near) + rss(near)
  f <- ((rss(rep(TRUE, n)) - r) / 2) / (r / (n - 4))
  list(chow_f = f, chow_p = stats::pf(f, 2, n - 4, lower.tail = FALSE))
}

beta_summary <- function(b) {
  list(beta_mean = mean(b), beta_sd = if (length(b) > 1) stats::sd(b) else 0,
       beta_min = min(b), beta_max = max(b))
}

#' @rdname es_models_tv
#' @export
es_model_dcc <- function() {
  es_model("dcc", requires = "market", label = "Market model, DCC-GARCH(1,1) beta",
           reference = "Engle (2002); Engle and Sheppard (2001)",
           fit = function(data) {
             o <- order(data$event_time)
             n <- length(o)
             mu <- c(mean(data$ret), mean(data$market))
             u <- cbind(data$ret - mu[1], data$market - mu[2])[o, , drop = FALSE]
             g <- lapply(1:2, function(j) fit_garch(u[, j], "garch"))
             h <- cbind(garch_path(g[[1]]$garch_par, u[, 1], "garch"),
                        garch_path(g[[2]]$garch_par, u[, 2], "garch"))
             d <- fit_dcc(u / sqrt(h))
             beta <- d$rho[seq_len(n)] * sqrt(h[, 1] / h[, 2])
             e <- numeric(n)
             e[o] <- u[, 1] - beta * u[, 2]
             f <- list(garch = g, mu = mu, dcc = d, last_time = max(data$event_time))
             b1 <- dcc_forecast(f, f$last_time + 1)$beta
             c(f, list(coef = c(alpha = mu[1] - b1 * mu[2], beta_market = b1),
                       sigma = sqrt(sum(e^2) / (n - 2)), df = n - 2, residuals = e,
                       XtX_inv = solve(crossprod(cbind(1, data$market))),
                       beta_path = data.frame(event_time = data$event_time[o], beta = beta),
                       params = c(list(dcc_a = d$a, dcc_b = d$b, dcc_persistence = d$a + d$b,
                                       rho_bar = d$rho_bar),
                                  leg_params(g[[1]], "firm"), leg_params(g[[2]], "market"),
                                  beta_summary(beta),
                                  list(beta_last = beta[n], dcc_converged = d$converged))))
           },
           predict = function(fitted, newdata) {
             fitted$mu[1] + dcc_forecast(fitted, newdata$event_time)$beta *
               (newdata$market - fitted$mu[2])
           },
           forecast_cov = function(fitted, newdata) {
             X0 <- cbind(1, newdata$market)
             diag(dcc_forecast(fitted, newdata$event_time)$h_resid / fitted$sigma^2, nrow(X0)) +
               X0 %*% fitted$XtX_inv %*% t(X0)
           })
}

leg_params <- function(g, leg) {
  p <- g$params[c("omega", "arch", "garch", "persistence")]
  stats::setNames(p, paste0(leg, "_", names(p)))
}

# DCC(1,1) correlations of the standardised residuals z (n x 2) on days
# 1..n+1; day n+1 is the one-step forecast.
dcc_rho <- function(a, b, z, rho_bar) {
  q <- function(x, target) {
    c(target, stats::filter((1 - a - b) * target + a * x, b, method = "recursive", init = target))
  }
  q(z[, 1] * z[, 2], rho_bar) / sqrt(q(z[, 1]^2, 1) * q(z[, 2]^2, 1))
}

# Correlation part of the Gaussian log-likelihood (Engle 2002, eq. 26), negated.
dcc_nll <- function(rho, z) {
  d <- 1 - rho^2
  0.5 * sum(log(d) + (z[, 1]^2 + z[, 2]^2 - 2 * rho * z[, 1] * z[, 2]) / d)
}

# QML for (a, b) with correlation targeting. x[1] sets the persistence a + b
# and x[2] the share of it that is a, so a, b >= 0 and a + b < 1 always hold.
fit_dcc <- function(z) {
  n <- nrow(z)
  rho_bar <- stats::cov2cor(crossprod(z))[1, 2]
  unpack <- function(x) {
    p <- 0.999 * stats::plogis(x[1])
    p * c(stats::plogis(x[2]), 1 - stats::plogis(x[2]))
  }
  nll <- function(ab) {
    v <- dcc_nll(dcc_rho(ab[1], ab[2], z, rho_bar)[seq_len(n)], z)
    if (is.finite(v)) v else 1e10
  }
  o <- tryCatch(stats::optim(c(3, -3), function(x) nll(unpack(x))), error = function(e) NULL)
  ok <- !is.null(o) && o$convergence == 0 && o$value < 1e10
  if (!ok) {
    es_warn("The DCC likelihood could not be maximised; using a constant correlation (a = b = 0).",
            "dcc_fallback")
  }
  # a = 0 is the constant-correlation model; keep it when it fits at least as well
  ab <- if (ok && o$value < nll(c(0, 0))) unpack(o$par) else c(0, 0)
  list(a = ab[1], b = ab[2], rho_bar = rho_bar, rho = dcc_rho(ab[1], ab[2], z, rho_bar),
       converged = ok)
}

# Beta and residual-variance forecasts k = event_time - T days ahead. Days
# before the estimation sample (post-event estimation) get long-run values.
dcc_forecast <- function(f, event_time) {
  k <- event_time - f$last_time
  k[k < 1] <- Inf
  h1 <- garch_forecast(f$garch[[1]], k)
  h2 <- garch_forecast(f$garch[[2]], k)
  d <- f$dcc
  rho <- d$rho_bar + (d$a + d$b)^(k - 1) * (d$rho[length(d$rho)] - d$rho_bar)
  list(beta = rho * sqrt(h1 / h2), h_resid = h1 * (1 - rho^2))
}

#' Beta path of a time-varying market model
#'
#' Refits the model of an [es_fit()] result on each event's estimation
#' window and returns its beta path: the rolling-window slopes of
#' [es_model_rolling()] (one per window, dated by its last day) or the
#' conditional betas of [es_model_dcc()].
#'
#' @param fit An `es_fit` object from a model with a beta path.
#' @return A tibble with columns `event_id`, `firm`, `event_time` and `beta`.
#' @family models
#' @export
#' @examples
#' d <- es_data(sim_returns, sim_events, market = "mkt")
#' b <- es_beta_path(es_fit(d, model = es_model_rolling()))
#' head(b)
es_beta_path <- function(fit) {
  check_fit(fit)
  ar <- as.data.frame(fit$ar)
  need <- c("ret", fit$model$requires)
  no_path <- function(ok) {
    es_check(ok, sprintf("Model `%s` has no beta path.", fit$model$name), type = "model",
             fix = "Fit with es_model_rolling() or es_model_dcc().")
  }
  no_path(all(need %in% names(ar)))
  est <- ar[ar$window == "estimation" & stats::complete.cases(ar[need]), , drop = FALSE]
  paths <- lapply(split(est, est$event_id)[fit$params$event_id], function(e) {
    p <- fit$model$fit(e)$beta_path
    no_path(!is.null(p))
    cbind(event_id = e$event_id[1], firm = e$firm[1], p)
  })
  tibble::as_tibble(do.call(rbind, unname(paths)))
}
