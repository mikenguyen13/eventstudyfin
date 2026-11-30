#' Expected-return models
#'
#' Expected-return ("normal return") models are plain objects of class
#' `es_model`. Pass one to [es_fit()] by name (`model = "ff3"`) or as an
#' object (`model = es_model_market()`). Build your own with
#' [es_linear_model()] (any OLS factor model) or [es_model()] (anything else).
#'
#' | name | expected return | estimated | roles needed |
#' |---|---|---|---|
#' | `"mean"` | \eqn{\mu_i} | \eqn{\mu_i} | none |
#' | `"market_adjusted"` | \eqn{R_{mt}} | nothing | `market` |
#' | `"market"` | \eqn{\alpha_i + \beta_i R_{mt}} | \eqn{\alpha_i,\beta_i} | `market` |
#' | `"capm"` | \eqn{R_{ft} + \beta_i (R_{mt}-R_{ft})} | \eqn{\beta_i} | `mktrf`, `rf` |
#' | `"ff3"` | \eqn{R_{ft} + \alpha_i + b'(MKT,SMB,HML)} | \eqn{\alpha_i, b} | `mktrf`, `smb`, `hml`, `rf` |
#' | `"carhart"` | FF3 + \eqn{UMD} | \eqn{\alpha_i, b} | FF3 roles + `umd` |
#' | `"ff5"` | FF3 + \eqn{RMW, CMA} | \eqn{\alpha_i, b} | FF3 roles + `rmw`, `cma` |
#'
#' All estimated models are fitted by OLS on the estimation window. The
#' market model is the default throughout the package, following MacKinlay
#' (1997), who notes it improves on the constant-mean model by removing the
#' market component of return variance. The constant-mean model performs
#' surprisingly well in daily data (Brown and Warner 1985). The
#' market-adjusted model needs no estimation of the mean (useful when the
#' estimation window is contaminated) but still uses the estimation window to
#' estimate the abnormal-return variance for standardised tests. The `capm`
#' model imposes the CAPM restriction (zero intercept in excess returns),
#' MacKinlay's (1997) "economic model"; use `"ff3"` etc. for unrestricted
#' factor models, which estimate an intercept as is standard.
#'
#' @references
#' Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The case
#' of event studies. *Journal of Financial Economics*, 14(1), 3-31.
#'
#' Carhart, M. M. (1997). On persistence in mutual fund performance.
#' *Journal of Finance*, 52(1), 57-82.
#'
#' Fama, E. F., & French, K. R. (1993). Common risk factors in the returns on
#' stocks and bonds. *Journal of Financial Economics*, 33(1), 3-56.
#'
#' Fama, E. F., & French, K. R. (2015). A five-factor asset pricing model.
#' *Journal of Financial Economics*, 116(1), 1-22.
#'
#' MacKinlay, A. C. (1997). Event studies in economics and finance.
#' *Journal of Economic Literature*, 35(1), 13-39.
#'
#' Sharpe, W. F. (1964). Capital asset prices: A theory of market equilibrium
#' under conditions of risk. *Journal of Finance*, 19(3), 425-442.
#'
#' @name es_models
#' @family models
#' @return An `es_model` object.
#' @examples
#' es_model_market()
#' es_list_models()
NULL

#' @rdname es_models
#' @export
es_model_mean <- function() {
  es_linear_model("mean", regressors = character(), intercept = TRUE,
                  label = "Constant mean return",
                  reference = "MacKinlay (1997); Brown and Warner (1985)")
}

#' @rdname es_models
#' @export
es_model_market_adjusted <- function() {
  es_linear_model("market_adjusted", regressors = character(), intercept = FALSE,
                  offset = "market", label = "Market-adjusted return",
                  reference = "Brown and Warner (1985)")
}

#' @rdname es_models
#' @export
es_model_market <- function() {
  es_linear_model("market", regressors = "market", intercept = TRUE,
                  label = "Market model",
                  reference = "MacKinlay (1997); Fama, Fisher, Jensen and Roll (1969)")
}

#' @rdname es_models
#' @export
es_model_capm <- function() {
  es_linear_model("capm", regressors = "mktrf", intercept = FALSE, excess = TRUE,
                  label = "CAPM (zero intercept, excess returns)",
                  reference = "Sharpe (1964); MacKinlay (1997)")
}

#' @rdname es_models
#' @export
es_model_ff3 <- function() {
  es_linear_model("ff3", regressors = c("mktrf", "smb", "hml"), excess = TRUE,
                  label = "Fama-French three-factor",
                  reference = "Fama and French (1993)")
}

#' @rdname es_models
#' @export
es_model_carhart <- function() {
  es_linear_model("carhart", regressors = c("mktrf", "smb", "hml", "umd"),
                  excess = TRUE, label = "Carhart four-factor",
                  reference = "Carhart (1997)")
}

#' @rdname es_models
#' @export
es_model_ff5 <- function() {
  es_linear_model("ff5", regressors = c("mktrf", "smb", "hml", "rmw", "cma"),
                  excess = TRUE, label = "Fama-French five-factor",
                  reference = "Fama and French (2015)")
}

#' Build an OLS factor model
#'
#' Creates an `es_model` for any linear factor model estimated by OLS on the
#' estimation window:
#' \deqn{R_{it} - [R_{ft}] - [O_t] = \alpha_i + \sum_k \beta_{ik} F_{kt} + \varepsilon_{it}}
#' where \eqn{R_{ft}} is subtracted when `excess = TRUE` and \eqn{O_t} is an
#' optional `offset` role with coefficient fixed at one. The expected return
#' in the event window is the fitted value plus `rf` and the offset.
#'
#' The prediction-error covariance used to standardise abnormal returns is
#' the exact OLS formula
#' \eqn{\sigma_i^2 (I + X_0 (X'X)^{-1} X_0')} (MacKinlay 1997, eq. 7-8),
#' with \eqn{\sigma_i^2 = RSS/(n - k)} and `k` the number of estimated
#' coefficients.
#'
#' @param name Short, unique name (used in output and the registry).
#' @param regressors Character vector of roles used as regressors. Roles come
#'   from [es_data()] (`market`, `mktrf`, `smb`, ..., or any factor name you
#'   supplied).
#' @param intercept Estimate an intercept (\eqn{\alpha_i})?
#' @param excess Model returns in excess of the `rf` role?
#' @param offset Optional role added to expected returns with coefficient one
#'   (e.g. `"market"` for the market-adjusted model).
#' @param label Human-readable label.
#' @param reference Citation shown by [es_list_models()].
#' @return An `es_model` object.
#' @family models
#' @export
#' @examples
#' # A two-factor model with a user-supplied industry factor
#' m <- es_linear_model("mkt_ind", regressors = c("market", "industry"))
#' m
es_linear_model <- function(name, regressors = character(), intercept = TRUE,
                            excess = FALSE, offset = NULL, label = name,
                            reference = "") {
  check_string(name, "name")
  if (!is.character(regressors)) {
    es_abort("`regressors` must be a character vector of role names.", type = "model",
             fix = "Use e.g. `regressors = c(\"market\")`.")
  }
  check_string(offset, "offset", null_ok = TRUE)
  if (!intercept && !length(regressors) && is.null(offset)) {
    es_abort("A model without intercept, regressors or offset predicts zero returns.",
             type = "model", fix = "Add an intercept, regressors, or an offset role.")
  }
  requires <- unique(c(regressors, if (excess) "rf", offset))
  coef_names <- c(if (intercept) "alpha", if (length(regressors)) paste0("beta_", regressors))

  design <- function(data) {
    X <- matrix(numeric(0), nrow = nrow(data), ncol = 0)
    if (intercept) X <- cbind(X, alpha = 1)
    for (r in regressors) X <- cbind(X, data[[r]])
    colnames(X) <- coef_names
    X
  }
  base <- function(data) {
    b <- numeric(nrow(data))
    if (excess) b <- b + data[["rf"]]
    if (!is.null(offset)) b <- b + data[[offset]]
    b
  }
  fit <- function(data) {
    y <- data[["ret"]] - base(data)
    X <- design(data)
    n <- length(y)
    k <- ncol(X)
    if (k == 0) {
      # nothing estimated (e.g. market-adjusted): abnormal returns are y
      # itself; sigma is their demeaned standard deviation with n - 1 degrees
      # of freedom, as in Brown and Warner (1980, 1985)
      return(list(coef = stats::setNames(numeric(0), character(0)),
                  sigma = stats::sd(y), df = n - 1, residuals = y,
                  XtX_inv = matrix(numeric(0), 0, 0)))
    }
    q <- qr(X)
    if (q$rank < k) {
      es_abort("Regressors are collinear in the estimation window.", type = "collinear",
               fix = "Check for constant or duplicated factor columns.")
    }
    b <- qr.coef(q, y)
    e <- as.vector(y - X %*% b)
    if (n - k < 1) {
      es_abort("Not enough estimation observations for the number of coefficients.",
               type = "model")
    }
    Rinv <- backsolve(qr.R(q), diag(k))
    piv <- order(q$pivot)
    XtX_inv <- (Rinv %*% t(Rinv))[piv, piv, drop = FALSE]
    dimnames(XtX_inv) <- list(coef_names, coef_names)
    list(coef = stats::setNames(as.vector(b), coef_names),
         sigma = sqrt(sum(e^2) / (n - k)), df = n - k, residuals = e,
         XtX_inv = XtX_inv)
  }
  predict <- function(fitted, newdata) {
    X <- design(newdata)
    as.vector(base(newdata) + if (ncol(X)) X %*% fitted$coef else 0)
  }
  forecast_cov <- function(fitted, newdata) {
    X <- design(newdata)
    L <- nrow(newdata)
    if (!ncol(X)) return(diag(L))
    diag(L) + X %*% fitted$XtX_inv %*% t(X)
  }
  m <- es_model(name, fit = fit, predict = predict, requires = requires,
                forecast_cov = forecast_cov, label = label, reference = reference)
  m$linear <- list(regressors = regressors, intercept = intercept,
                   excess = excess, offset = offset)
  m
}

#' Build a custom expected-return model
#'
#' Wraps any estimation routine as an `es_model` usable by [es_fit()].
#'
#' @param name Short, unique name.
#' @param fit `function(data)` called once per event on the estimation
#'   window rows (a data frame with columns `ret` and every role in
#'   `requires`, complete cases only). Must return a list with elements
#'   `coef` (named numeric, may be empty), `sigma` (residual standard
#'   deviation), `df` (residual degrees of freedom) and `residuals` (one per
#'   row of `data`). Any other elements are kept and passed to `predict`.
#' @param predict `function(fitted, newdata)` returning expected returns for
#'   the rows of `newdata` (event-window rows).
#' @param requires Character vector of roles the model needs.
#' @param forecast_cov Optional `function(fitted, newdata)` returning the
#'   \eqn{L \times L} matrix \eqn{C} such that
#'   \eqn{Cov(AR) = \sigma^2 C} over the event-window rows. Defaults to the
#'   identity (no estimation-error correction).
#' @param label Human-readable label.
#' @param reference Citation string.
#' @return An `es_model` object.
#' @family models
#' @export
#' @examples
#' # Median-adjusted returns: expected return = estimation-window median
#' median_model <- es_model(
#'   "median",
#'   fit = function(data) {
#'     m <- stats::median(data$ret)
#'     e <- data$ret - m
#'     list(coef = c(median = m), sigma = stats::sd(e), df = nrow(data) - 1,
#'          residuals = e)
#'   },
#'   predict = function(fitted, newdata) rep(fitted$coef[["median"]], nrow(newdata))
#' )
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"), model = median_model)
es_model <- function(name, fit, predict, requires = character(),
                     forecast_cov = NULL, label = name, reference = "") {
  check_string(name, "name")
  if (!is.function(fit) || !is.function(predict)) {
    es_abort("`fit` and `predict` must be functions.", type = "model",
             fix = "See ?es_model for the required signatures.")
  }
  if (!is.null(forecast_cov) && !is.function(forecast_cov)) {
    es_abort("`forecast_cov` must be a function or NULL.", type = "model")
  }
  structure(list(name = name, label = label, fit = fit, predict = predict,
                 requires = as.character(requires), forecast_cov = forecast_cov,
                 reference = reference),
            class = "es_model")
}

#' @export
print.es_model <- function(x, ...) {
  cat(sprintf("<es_model> %s: %s\n", x$name, x$label))
  cat(sprintf("  Requires roles: %s\n",
              if (length(x$requires)) paste(x$requires, collapse = ", ") else "(none)"))
  if (!is.null(x$linear)) {
    cat(sprintf("  OLS%s%s, regressors: %s\n",
                if (x$linear$intercept) " with intercept" else " without intercept",
                if (x$linear$excess) ", excess returns" else "",
                if (length(x$linear$regressors)) paste(x$linear$regressors, collapse = ", ") else "(none)"))
  }
  if (nzchar(x$reference)) cat(sprintf("  Reference: %s\n", x$reference))
  invisible(x)
}

# ---------------------------------------------------------------------------
# Registry. The only mutable state in the package: a name -> constructor map
# so users can refer to their own models by name. Built-ins cannot be
# overwritten.

.es_registry <- new.env(parent = emptyenv())
.es_registry$models <- list()
.es_registry$tests <- list()
.es_registry$sources <- list()

builtin_models <- function() {
  list(mean = es_model_mean, market_adjusted = es_model_market_adjusted,
       market = es_model_market, capm = es_model_capm, ff3 = es_model_ff3,
       carhart = es_model_carhart, ff5 = es_model_ff5)
}

#' Register a model or test under a name
#'
#' Registered objects can be referred to by name in [es_fit()] /
#' [es_test()] / [event_study()]. The registry lives in the package
#' namespace for the current R session only; it is the package's only
#' mutable state. Passing objects directly (`model = my_model`) needs no
#' registration and is the most reproducible option.
#'
#' @param model An `es_model` (see [es_model()], [es_linear_model()]).
#' @param test An `es_test_method` (see [es_test_method()]).
#' @param overwrite Replace an existing user registration of the same name?
#' @return The registered object, invisibly.
#' @family extending
#' @export
#' @examples
#' es_register_model(es_linear_model("mkt_only_beta", "market", intercept = FALSE))
#' "mkt_only_beta" %in% es_list_models()$name
#' es_unregister("mkt_only_beta", what = "model")
es_register_model <- function(model, overwrite = FALSE) {
  if (!inherits(model, "es_model")) {
    es_abort("`model` must be an es_model object.", type = "model",
             fix = "Create one with es_model() or es_linear_model().")
  }
  if (model$name %in% names(builtin_models())) {
    es_abort(sprintf("`%s` is a built-in model name and cannot be replaced.", model$name),
             type = "registry", fix = "Choose a different `name`.")
  }
  if (!overwrite && model$name %in% names(.es_registry$models)) {
    es_abort(sprintf("A model named `%s` is already registered.", model$name),
             type = "registry", fix = "Use `overwrite = TRUE` or a different name.")
  }
  .es_registry$models[[model$name]] <- model
  invisible(model)
}

#' @rdname es_register_model
#' @param name Name to remove.
#' @param what `"model"`, `"test"` or `"source"`.
#' @export
es_unregister <- function(name, what = c("model", "test", "source")) {
  what <- match_choice(what, c("model", "test", "source"), "what")
  slot <- paste0(what, "s")
  .es_registry[[slot]][[name]] <- NULL
  invisible(NULL)
}

#' List available models
#'
#' @return A tibble with one row per model (built-in and registered):
#'   `name`, `label`, `requires`, `source`, `reference`.
#' @family models
#' @export
#' @examples
#' es_list_models()
es_list_models <- function() {
  b <- lapply(builtin_models(), function(f) f())
  u <- .es_registry$models
  all <- c(b, u)
  tibble::tibble(
    name = vapply(all, `[[`, "", "name"),
    label = vapply(all, `[[`, "", "label"),
    requires = vapply(all, function(m) paste(m$requires, collapse = ", "), ""),
    source = c(rep("built-in", length(b)), rep("registered", length(u))),
    reference = vapply(all, `[[`, "", "reference")
  )
}

resolve_model <- function(model) {
  if (inherits(model, "es_model")) return(model)
  if (is.character(model) && length(model) == 1) {
    b <- builtin_models()
    if (model %in% names(b)) return(b[[model]]())
    if (model %in% names(.es_registry$models)) return(.es_registry$models[[model]])
    es_abort(sprintf("Unknown model `%s`.", model), type = "model",
             fix = sprintf("Use one of %s, or pass an es_model object.",
                           fmt_vec(c(names(b), names(.es_registry$models)), 12)))
  }
  es_abort("`model` must be a model name or an es_model object.", type = "model",
           fix = "e.g. `model = \"market\"` or `model = es_model_ff3()`.")
}
