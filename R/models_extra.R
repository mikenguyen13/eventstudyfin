#' Expected-return models for thin trading and time-varying volatility
#'
#' Models beyond OLS factor models, used like any other (`es_fit(d, model =
#' "garch")`):
#'
#' | name | expected return | variance of AR | use when |
#' |---|---|---|---|
#' | `"scholes_williams"` | \eqn{\alpha + \beta^{SW} R_{mt}} | \eqn{\sigma^2} | non-synchronous trading biases OLS betas |
#' | `"dimson"` | \eqn{\alpha + (\sum_{k=-K}^{K}\beta_k) R_{mt}} | \eqn{\sigma^2} | as above, `K` leads and lags |
#' | `"trade_to_trade"` | \eqn{n_t\alpha + \beta R_{mt}^{(n_t)}} | \eqn{n_t\sigma^2} | thinly traded stocks (returns span \eqn{n_t} days) |
#' | `"garch"`, `"gjr_garch"`, `"egarch"` | \eqn{\alpha + \beta R_{mt}} | conditional \eqn{h_t} forecast | volatility clustering |
#'
#' **Scholes and Williams (1977)**:
#' \eqn{\beta^{SW} = (\beta^- + \beta^0 + \beta^+)/(1 + 2\rho_m)}, the
#' slopes on the lagged, contemporaneous and leading market return over
#' \eqn{1 + 2\rho_m}, with \eqn{\rho_m} the first-order autocorrelation of the
#' market; \eqn{\alpha = \bar R_i - \beta^{SW}\bar R_m}.
#'
#' **Dimson (1979)**: one regression on \eqn{R_{m,t-K},\dots,R_{m,t+K}}; the
#' beta is the sum of the slopes. Expected returns use the summed beta on the
#' contemporaneous market return, as in the original.
#'
#' For both, the prediction-error correction uses the market-model formula
#' \eqn{X_0(X'X)^{-1}X_0'}, an approximation.
#'
#' **Trade-to-trade (Maynes and Rumsey 1993)**: build the data with
#' `es_data(trade_to_trade = TRUE)`, which compounds the market over the
#' \eqn{n_t} days each return spans and records `gap` \eqn{= n_t}. The model is
#' fitted by weighted least squares with weights \eqn{1/n_t}, since the
#' variance of a multi-day return grows with its length, and abnormal returns
#' are standardised by \eqn{\sigma\sqrt{n_t}}.
#'
#' **GARCH family**: the mean is the OLS market model; the residual variance
#' follows a GARCH(1,1) (Bollerslev 1986), GJR-GARCH (Glosten, Jagannathan
#' and Runkle 1993) or EGARCH(1,1) (Nelson 1991), fitted by Gaussian
#' quasi-maximum likelihood on the estimation-window residuals. Event-window
#' abnormal returns keep the market-model mean but are standardised by the
#' forecast conditional variance at each event day, so a volatile period
#' before the event no longer inflates standardised tests (Savickas 2003).
#' Fitted parameters are in `fit$params` (`omega`, `arch`, `garch`, `gamma`,
#' `persistence`).
#'
#' @param lags For `es_model_dimson()`: number of leads and lags \eqn{K}.
#' @param variance For `es_model_garch()`: `"garch"`, `"gjr"` or `"egarch"`.
#' @return An `es_model` object.
#' @references
#' Bollerslev, T. (1986). Generalized autoregressive conditional
#' heteroskedasticity. *Journal of Econometrics*, 31(3), 307-327.
#'
#' Dimson, E. (1979). Risk measurement when shares are subject to infrequent
#' trading. *Journal of Financial Economics*, 7(2), 197-226.
#'
#' Glosten, L. R., Jagannathan, R., & Runkle, D. E. (1993). On the relation
#' between the expected value and the volatility of the nominal excess
#' return on stocks. *Journal of Finance*, 48(5), 1779-1801.
#'
#' Maynes, E., & Rumsey, J. (1993). Conducting event studies with thinly
#' traded stocks. *Journal of Banking and Finance*, 17(1), 145-157.
#'
#' Nelson, D. B. (1991). Conditional heteroskedasticity in asset returns: A
#' new approach. *Econometrica*, 59(2), 347-370.
#'
#' Savickas, R. (2003). Event-induced volatility and tests for abnormal
#' performance. *Journal of Financial Research*, 26(2), 165-178.
#'
#' Scholes, M., & Williams, J. (1977). Estimating betas from nonsynchronous
#' data. *Journal of Financial Economics*, 5(3), 309-327.
#' @name es_models_extra
#' @family models
#' @examples
#' d <- es_data(sim_returns, sim_events, market = "mkt")
#' es_fit(d, model = "scholes_williams")
#' es_fit(d, model = es_model_dimson(lags = 2))
#' g <- es_fit(d, model = "garch")
#' head(g$params)
NULL

# Market-model pieces shared by the beta-adjusted models: residuals, sigma,
# and (X'X)^-1 for the approximate prediction-error correction.
market_fitted <- function(data, alpha, beta, extra = list()) {
  X <- cbind(1, data$market)
  e <- data$ret - alpha - beta * data$market
  n <- length(e)
  c(list(coef = c(alpha = alpha, beta_market = beta), sigma = sqrt(sum(e^2) / (n - 2)),
         df = n - 2, residuals = e, XtX_inv = solve(crossprod(X))), extra)
}

market_predict <- function(fitted, newdata) {
  fitted$coef[["alpha"]] + fitted$coef[["beta_market"]] * newdata$market
}

market_cov <- function(fitted, newdata) {
  X0 <- cbind(1, newdata$market)
  diag(nrow(X0)) + X0 %*% fitted$XtX_inv %*% t(X0)
}

# Market return k days away, looked up by relative day (NA if not observed).
shift_market <- function(data, k) data$market[match(data$event_time + k, data$event_time)]

#' @rdname es_models_extra
#' @export
es_model_scholes_williams <- function() {
  es_model("scholes_williams", requires = "market", label = "Scholes-Williams market model",
           reference = "Scholes and Williams (1977)", predict = market_predict,
           forecast_cov = market_cov, fit = function(data) {
    slope <- function(m) {
      ok <- !is.na(m)
      stats::cov(data$ret[ok], m[ok]) / stats::var(m[ok])
    }
    lag <- shift_market(data, -1)
    rho <- stats::cor(data$market, lag, use = "complete.obs")
    beta <- (slope(lag) + slope(data$market) + slope(shift_market(data, 1))) / (1 + 2 * rho)
    market_fitted(data, mean(data$ret) - beta * mean(data$market), beta,
                  list(params = list(rho_market = rho)))
  })
}

#' @rdname es_models_extra
#' @export
es_model_dimson <- function(lags = 1L) {
  lags <- check_count(lags, "lags", min = 1)
  es_model("dimson", requires = "market", label = sprintf("Dimson market model (%d leads/lags)", lags),
           reference = "Dimson (1979)", predict = market_predict, forecast_cov = market_cov,
           fit = function(data) {
    M <- vapply(-lags:lags, function(k) shift_market(data, k), numeric(nrow(data)))
    ok <- stats::complete.cases(M)
    es_check(sum(ok) > 2 * lags + 3, "Too few days with all leads and lags of the market.",
             type = "model")
    b <- stats::lm.fit(cbind(1, M[ok, , drop = FALSE]), data$ret[ok])$coefficients
    market_fitted(data, b[[1]], sum(b[-1]))
  })
}

#' @rdname es_models_extra
#' @export
es_model_trade_to_trade <- function() {
  design <- function(d) cbind(alpha = d$gap, beta_market = d$market)
  es_model("trade_to_trade", requires = "market",
           label = "Trade-to-trade market model (WLS)", reference = "Maynes and Rumsey (1993)",
           fit = function(data) {
             es_check(!is.null(data$gap), "The trade-to-trade model needs interval lengths.",
                      type = "model", fix = "Build the data with es_data(trade_to_trade = TRUE).")
             X <- design(data)
             w <- 1 / data$gap
             XtWX_inv <- solve(crossprod(X * w, X))
             b <- drop(XtWX_inv %*% crossprod(X * w, data$ret))
             e <- drop(data$ret - X %*% b)
             n <- length(e)
             list(coef = b, sigma = sqrt(sum(w * e^2) / (n - 2)), df = n - 2, residuals = e,
                  XtWX_inv = XtWX_inv)
           },
           predict = function(fitted, newdata) drop(design(newdata) %*% fitted$coef),
           # Var(AR) = sigma^2 (n_t + x0'(X'WX)^-1 x0): per-day variance times the span
           forecast_cov = function(fitted, newdata) {
             X0 <- design(newdata)
             diag(newdata$gap, nrow(X0)) + X0 %*% fitted$XtWX_inv %*% t(X0)
           })
}

#' @rdname es_models_extra
#' @export
es_model_garch <- function(variance = c("garch", "gjr", "egarch")) {
  variance <- match_choice(variance, c("garch", "gjr", "egarch"), "variance")
  name <- c(garch = "garch", gjr = "gjr_garch", egarch = "egarch")[[variance]]
  es_model(name, requires = "market", predict = market_predict,
           label = c(garch = "Market model, GARCH(1,1) errors", gjr = "Market model, GJR-GARCH(1,1) errors",
                     egarch = "Market model, EGARCH(1,1) errors")[[variance]],
           reference = c(garch = "Bollerslev (1986)", gjr = "Glosten, Jagannathan and Runkle (1993)",
                         egarch = "Nelson (1991)")[[variance]],
           fit = function(data) {
             b <- qr.coef(qr(cbind(1, data$market)), data$ret)
             base <- market_fitted(data, b[[1]], b[[2]])
             g <- fit_garch(base$residuals[order(data$event_time)], variance)
             base$last_time <- max(data$event_time)
             c(base, g)
           },
           forecast_cov = function(fitted, newdata) {
             k <- newdata$event_time - fitted$last_time
             # an estimation window after the event has no forecast origin
             # before it: use the long-run (unconditional) variance
             k[k < 1] <- Inf
             h <- garch_forecast(fitted, k)
             X0 <- cbind(1, newdata$market)
             # conditional variance in units of sigma^2, plus the OLS mean correction
             diag(h / fitted$sigma^2, nrow(X0)) + X0 %*% fitted$XtX_inv %*% t(X0)
           })
}

# Conditional variances of residuals e under a GARCH-type recursion.
garch_path <- function(p, e, variance) {
  n <- length(e)
  h1 <- mean(e^2)
  if (variance == "egarch") {
    lh <- numeric(n)
    lh[1] <- log(h1)
    for (t in 2:n) {
      z <- e[t - 1] / exp(lh[t - 1] / 2)
      lh[t] <- p[1] + p[2] * (abs(z) - sqrt(2 / pi)) + p[3] * z + p[4] * lh[t - 1]
    }
    return(exp(lh))
  }
  shock <- (p[2] + if (variance == "gjr") p[3] * (e < 0) else 0) * e^2
  beta <- p[length(p)]
  c(h1, stats::filter(p[1] + shock[-n], beta, method = "recursive", init = h1))
}

# Gaussian QML with variance targeting (omega pinned by the sample variance)
# and unconstrained parameters, so the optimiser cannot leave the
# stationary region. Parameters returned: omega, arch, [gamma], garch.
fit_garch <- function(e, variance) {
  v <- mean(e^2)
  unpack <- function(x) {
    if (variance == "egarch") {
      b <- 0.999 * tanh(x[1])
      return(c((1 - b) * log(v), x[2], x[3], b))
    }
    pers <- 0.999 * stats::plogis(x[1])
    w <- exp(c(x[-1], 0)) / sum(exp(c(x[-1], 0)))   # shares of persistence
    if (variance == "garch") c(v * (1 - pers), pers * w[1], pers * w[2])
    else c(v * (1 - pers), pers * w[1], 2 * pers * w[2], pers * w[3])
  }
  persist <- function(p) switch(variance, garch = p[2] + p[3], gjr = p[2] + p[3] / 2 + p[4],
                                egarch = abs(p[4]))
  nll <- function(x) {
    h <- garch_path(unpack(x), e, variance)
    if (any(!is.finite(h) | h <= 0)) return(1e10)
    0.5 * sum(log(h) + e^2 / h)
  }
  start <- switch(variance, garch = c(2, -2), gjr = c(2, -3, -3), egarch = c(1.5, 0.1, 0))
  o <- stats::optim(start, nll, control = list(maxit = 1000))
  es_check(o$value < 1e10, "GARCH likelihood could not be evaluated.", type = "model")
  p <- unpack(o$par)
  h <- garch_path(p, e, variance)
  list(garch_par = p, variance = variance, h_last = h[length(h)], e_last = e[length(e)],
       persistence = persist(p),
       params = list(omega = p[1], arch = p[2], gamma = if (variance == "garch") 0 else p[3],
                     garch = p[length(p)], persistence = persist(p)))
}

# k-step-ahead conditional variance from the last estimation day.
garch_forecast <- function(f, k) {
  p <- f$garch_par
  if (f$variance == "egarch") {
    z <- f$e_last / sqrt(f$h_last)
    l1 <- p[1] + p[2] * (abs(z) - sqrt(2 / pi)) + p[3] * z + p[4] * log(f$h_last)
    # E[log h] recursion: shocks have mean zero beyond one step
    lbar <- p[1] / (1 - p[4])
    return(exp(lbar + p[4]^(k - 1) * (l1 - lbar)))
  }
  h1 <- p[1] + (p[2] + if (f$variance == "gjr") p[3] * (f$e_last < 0) else 0) * f$e_last^2 +
    p[length(p)] * f$h_last
  hbar <- p[1] / (1 - f$persistence)
  hbar + f$persistence^(k - 1) * (h1 - hbar)
}
