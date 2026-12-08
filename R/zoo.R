#' Factor-zoo model: principal components of many factors
#'
#' Expected returns from the market and the first `k` principal components
#' of a large set of factor returns, the "factor zoo" (Feng, Giglio and Xiu
#' 2020), such as the 153 factors of Jensen, Kelly and Pedersen (2023) from
#' [es_jkp_factors()]. In each event's estimation window the factors are
#' centred (and scaled when `scale = TRUE`), their principal components are
#' computed, and the firm's excess return is regressed by OLS on the `extra`
#' roles and the first `k` components:
#' \deqn{R_{it} - R_{ft} = \alpha_i + \beta_i' X_t + \gamma_i' W_k' D^{-1} (Z_t - \bar Z) + \varepsilon_{it}}
#' where \eqn{Z_t} holds the zoo factors, \eqn{\bar Z} and \eqn{D} their
#' estimation-window means and standard deviations (\eqn{D = I} when
#' `scale = FALSE`), and \eqn{W_k} the first `k` principal directions.
#' Event-window factors are projected on the same estimation-window
#' directions, so nothing from the event window enters the fit. The sign
#' and order of the components are set anew in each window, so compare
#' abnormal returns across events, not the coefficients on `pc1`, `pc2`.
#'
#' Factors start and stop at different dates. Each event uses the factors
#' observed on every day of its estimation and event windows (reported as
#' `n_factors`), so a gap in one factor does not drop the event.
#'
#' **Why components and not the factors themselves.** A firm regression on
#' 150 factors over 250 days overfits: the estimation-window residuals are
#' too small and every standardised test rejects too often. A few
#' components span most of the zoo's common variation (Kozak, Nagel and
#' Santosh 2020). Because the directions \eqn{W_k} depend only on factor
#' returns, the abnormal-return variance is the exact OLS prediction-error
#' formula (MacKinlay 1997, eq. 7-8) given the factors, as for any other
#' linear model. Selecting factors by the firm's own returns, as a lasso
#' would, breaks that formula.
#'
#' **How many components.** `k = "er"` picks, per estimation window, the
#' number that maximises the ratio of adjacent eigenvalues (Ahn and
#' Horenstein 2013), between 1 and 20.
#'
#' @param factors Roles of the zoo factors. `NULL` (default) uses every
#'   factor role of the data except `market`, `rf`, `mktrf` and `extra`.
#' @param k Number of components: a whole number, or `"er"` for the
#'   eigenvalue-ratio choice.
#' @param extra Roles kept as regressors next to the components. Default
#'   `"mktrf"`, the excess market return. Use `character()` for none.
#' @param excess Model returns in excess of the `rf` role? With
#'   `excess = FALSE` and `extra = "market"` it is the market model plus
#'   components, for data without a risk-free rate.
#' @param scale Scale each factor to unit variance before the components
#'   are computed? Zoo factors differ in volatility, so the default `TRUE`
#'   keeps a few volatile ones from dominating.
#' @return An `es_model`. `es_fit()` reports per event the coefficients on
#'   `extra` and on `pc1`, `pc2`, ..., and the parameters `k`,
#'   `n_factors` (the factors used) and `zoo_r2`, the share of their
#'   variance the components explain.
#' @references
#' Ahn, S. C., & Horenstein, A. R. (2013). Eigenvalue ratio test for the
#' number of factors. *Econometrica*, 81(3), 1203-1227.
#'
#' Feng, G., Giglio, S., & Xiu, D. (2020). Taming the factor zoo: A test of
#' new factors. *Journal of Finance*, 75(3), 1327-1370.
#'
#' Jensen, T. I., Kelly, B., & Pedersen, L. H. (2023). Is there a
#' replication crisis in finance? *Journal of Finance*, 78(5), 2465-2518.
#'
#' Kozak, S., Nagel, S., & Santosh, S. (2020). Shrinking the cross-section.
#' *Journal of Financial Economics*, 135(2), 271-292.
#'
#' MacKinlay, A. C. (1997). Event studies in economics and finance.
#' *Journal of Economic Literature*, 35(1), 13-39.
#' @family models
#' @export
#' @examples
#' # Ten simulated zoo factors driven by two common shocks
#' set.seed(1)
#' md <- data.frame(date = sort(unique(sim_returns$date)))
#' n <- nrow(md)
#' common <- matrix(rnorm(2 * n, 0, 0.01), n)
#' zoo <- common %*% matrix(rnorm(20), 2) + matrix(rnorm(10 * n, 0, 0.003), n)
#' md[paste0("f", 1:10)] <- zoo
#' md$rf <- 0
#' md$mkt <- aggregate(ret ~ date, sim_returns, mean)$ret
#' d <- es_data(sim_returns, sim_events,
#'   market_data = md, market = "mkt", rf = "rf",
#'   factors = paste0("f", 1:10)
#' )
#' fit <- es_fit(d, model = es_model_zoo(k = 2))
#' head(fit$params[c("event_id", "k", "zoo_r2", "beta_mktrf", "beta_pc1")])
es_model_zoo <- function(factors = NULL, k = 5L, extra = "mktrf", excess = TRUE, scale = TRUE) {
  es_check(is.null(factors) || (is.character(factors) && !anyNA(factors)),
    "`factors` must be NULL or a character vector of role names.",
    type = "model", fix = "Use e.g. `factors = names(es_jkp_factors())[-1]`."
  )
  er <- identical(k, "er")
  if (!er) k <- check_count(k, "k", min = 1)
  es_check(is.character(extra) && !anyNA(extra), "`extra` must be a character vector of role names.",
    type = "model", fix = "Use `extra = \"mktrf\"` or `extra = character()`."
  )
  es_check(isTRUE(excess) || isFALSE(excess), "`excess` must be TRUE or FALSE.", type = "model")
  es_check(isTRUE(scale) || isFALSE(scale), "`scale` must be TRUE or FALSE.", type = "model")
  check_zoo <- function(zoo, type) {
    es_check(length(zoo) >= 2,
      sprintf("Model `zoo` needs at least two factor roles besides `extra`; it has %d.", length(zoo)),
      type = type, fix = "Pass the zoo factors to es_data() through `factors`, e.g. from es_jkp_factors()."
    )
    es_check(er || k <= length(zoo),
      sprintf("`k` = %d exceeds the %d zoo factors.", k, length(zoo)),
      type = "model", fix = "Lower `k`, or use `k = \"er\"`."
    )
  }
  if (!is.null(factors)) {
    factors <- setdiff(factors, extra)
    check_zoo(factors, "model")
  }
  reference <- "Kozak, Nagel and Santosh (2020); Jensen, Kelly and Pedersen (2023)"
  unprepared <- function(...) {
    es_abort("Model `zoo` reads its factors from the data, so use it through es_fit().",
      type = "model", fix = "Call es_fit(es_data(...), model = es_model_zoo())."
    )
  }
  m <- es_model("zoo",
    fit = unprepared, predict = unprepared, requires = c(extra, if (excess) "rf"),
    label = "Factor zoo: market and principal components of many factors", reference = reference
  )

  m$prepare <- function(x) {
    zoo <- factors %||% setdiff(available_roles(x), c("market", "rf", "mktrf", extra))
    missing <- setdiff(zoo, available_roles(x))
    es_check(!length(missing),
      sprintf("Model `zoo` needs role%s %s, but the data do not provide %s.", plural(length(missing)),
        fmt_vec(missing), if (length(missing) > 1) "them" else "it"
      ),
      type = "missing_role", fix = role_fix(missing)
    )
    check_zoo(zoo, "missing_role")
    # Factors start and stop at different dates. Each event uses the factors
    # observed on every day of its estimation and event windows, so one gap
    # in one factor does not drop the event.
    gaps <- rowsum(is.na(as.matrix(x$panel[zoo])) * 1, x$panel$event_id)

    components <- function(data, f) {
      pcs <- sweep(sweep(as.matrix(data[f$factors]), 2, f$center), 2, f$spread, "/") %*% f$W
      colnames(pcs) <- paste0("pc", seq_len(ncol(pcs)))
      cbind(data, pcs)
    }
    m$fit <- function(data) {
      use <- zoo[gaps[as.character(data$event_id[1]), ] == 0]
      es_check(length(use) >= max(2, if (!er) k),
        sprintf("only %d zoo factors cover the estimation and event windows", length(use)),
        type = "model"
      )
      Z <- as.matrix(data[use])
      center <- colMeans(Z)
      spread <- if (scale) apply(Z, 2, stats::sd) else rep(1, ncol(Z))
      es_check(all(spread > 0), "a zoo factor is constant in the estimation window", type = "collinear")
      s <- svd(sweep(sweep(Z, 2, center), 2, spread, "/"), nu = 0)
      rank <- sum(s$d > sqrt(.Machine$double.eps) * s$d[1])
      ev <- s$d^2
      kk <- if (er) {
        kmax <- max(1L, min(20L, rank - 1L, nrow(Z) - length(extra) - 3L))
        which.max(ev[seq_len(kmax)] / ev[seq_len(kmax) + 1L])
      } else {
        k
      }
      es_check(kk <= rank,
        sprintf("the zoo factors span only %d components in the estimation window (k = %d)", rank, kk),
        type = "collinear"
      )
      es_check(nrow(Z) > kk + length(extra) + 1, "not enough estimation observations for the components",
        type = "model"
      )
      f <- list(factors = use, center = center, spread = spread, W = s$v[, seq_len(kk), drop = FALSE])
      f$lin <- es_linear_model("zoo", regressors = c(extra, paste0("pc", seq_len(kk))), excess = excess)
      out <- f$lin$fit(components(data, f))
      out$zoo <- f
      out$params <- list(k = kk, n_factors = length(use), zoo_r2 = sum(ev[seq_len(kk)]) / sum(ev))
      out
    }
    m$predict <- function(fitted, newdata) fitted$zoo$lin$predict(fitted, components(newdata, fitted$zoo))
    m$forecast_cov <- function(fitted, newdata) {
      fitted$zoo$lin$forecast_cov(fitted, components(newdata, fitted$zoo))
    }
    m$label <- sprintf(
      "Factor zoo: %s and %s components of %d factors",
      if (length(extra)) paste(extra, collapse = ", ") else "no extra roles",
      if (er) "eigenvalue-ratio" else k, length(zoo)
    )
    m$prepare <- NULL
    m
  }
  m
}
