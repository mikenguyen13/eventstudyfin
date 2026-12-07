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
#' | `"ff6"` | FF5 + \eqn{UMD} | \eqn{\alpha_i, b} | FF5 roles + `umd` |
#' | `"q4"` | MKT + \eqn{ME, IA, ROE} | \eqn{\alpha_i, b} | `mktrf`, `me`, `ia`, `roe`, `rf` |
#' | `"q5"` | q4 + \eqn{EG} | \eqn{\alpha_i, b} | q4 roles + `eg` |
#' | `"sy4"` | MKT + \eqn{SMB_{SY}, MGMT, PERF} | \eqn{\alpha_i, b} | `mktrf`, `smb_sy`, `mgmt`, `perf`, `rf` |
#' | `"dhs3"` | MKT + \eqn{PEAD, FIN} | \eqn{\alpha_i, b} | `mktrf`, `pead`, `fin`, `rf` |
#' | `"bs6"` | \eqn{MKT,SMB,IA,ROE,UMD,HML_m} | \eqn{\alpha_i, b} | `mktrf`, `smb`, `ia`, `roe`, `umd`, `hml_m`, `rf` |
#'
#' The Carhart model is the four-factor model, sometimes called FF4. FF6 adds
#' momentum to FF5 (Fama and French 2018). The q-factor model (`"q4"`)
#' prices returns by investment and profitability (Hou, Xue and Zhang 2015)
#' and `"q5"` adds expected growth (Hou, Mo, Xue and Zhang 2021).
#' `"sy4"` is the mispricing model of Stambaugh and Yuan (2017), `"dhs3"`
#' the behavioural model of Daniel, Hirshleifer and Sun (2020), and `"bs6"`
#' the six-factor model Barillas and Shanken (2018) select across these
#' families, with the timely value factor of Asness and Frazzini (2013).
#' [es_factors()] downloads the factors of any of these models in the role
#' names above, so several models can be compared on one [es_data()]. All
#' use the Fama-French market factor `mktrf`: the q-factor market of Hou,
#' Xue and Zhang correlates 0.9999 with it in daily data from 1967 to 2025.
#' The Stambaugh-Yuan size factor is built differently from the Fama-French
#' one (daily correlation 0.88) and has its own role, `smb_sy`. DHS factors
#' are published monthly only. For a model on many factors at once, see
#' [es_model_zoo()].
#'
#' Which model to use matters little over short daily windows, where the
#' abnormal return is dominated by the event-day move, and much more for
#' long-horizon buy-and-hold returns and calendar-time alphas (Kothari and
#' Warner 2007).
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
#' Asness, C., & Frazzini, A. (2013). The devil in HML's details. *Journal
#' of Portfolio Management*, 39(4), 49-68.
#'
#' Barillas, F., & Shanken, J. (2018). Comparing asset pricing models.
#' *Journal of Finance*, 73(2), 715-754.
#'
#' Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The case
#' of event studies. *Journal of Financial Economics*, 14(1), 3-31.
#'
#' Carhart, M. M. (1997). On persistence in mutual fund performance.
#' *Journal of Finance*, 52(1), 57-82.
#'
#' Daniel, K., Hirshleifer, D., & Sun, L. (2020). Short- and long-horizon
#' behavioral factors. *Review of Financial Studies*, 33(4), 1673-1736.
#'
#' Fama, E. F., & French, K. R. (1993). Common risk factors in the returns on
#' stocks and bonds. *Journal of Financial Economics*, 33(1), 3-56.
#'
#' Fama, E. F., & French, K. R. (2015). A five-factor asset pricing model.
#' *Journal of Financial Economics*, 116(1), 1-22.
#'
#' Fama, E. F., & French, K. R. (2018). Choosing factors. *Journal of
#' Financial Economics*, 128(2), 234-252.
#'
#' Hou, K., Mo, H., Xue, C., & Zhang, L. (2021). An augmented q-factor model
#' with expected growth. *Review of Finance*, 25(1), 1-41.
#'
#' Hou, K., Xue, C., & Zhang, L. (2015). Digesting anomalies: An investment
#' approach. *Review of Financial Studies*, 28(3), 650-705.
#'
#' Kothari, S. P., & Warner, J. B. (2007). Econometrics of event studies. In
#' B. E. Eckbo (Ed.), *Handbook of Empirical Corporate Finance* (Vol. 1,
#' pp. 3-36). Elsevier.
#'
#' MacKinlay, A. C. (1997). Event studies in economics and finance.
#' *Journal of Economic Literature*, 35(1), 13-39.
#'
#' Sharpe, W. F. (1964). Capital asset prices: A theory of market equilibrium
#' under conditions of risk. *Journal of Finance*, 19(3), 425-442.
#'
#' Stambaugh, R. F., & Yuan, Y. (2017). Mispricing factors. *Review of
#' Financial Studies*, 30(4), 1270-1315.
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
  es_linear_model("mean",
    regressors = character(), intercept = TRUE,
    label = "Constant mean return",
    reference = "MacKinlay (1997); Brown and Warner (1985)"
  )
}

#' @rdname es_models
#' @export
es_model_market_adjusted <- function() {
  es_linear_model("market_adjusted",
    regressors = character(), intercept = FALSE,
    offset = "market", label = "Market-adjusted return",
    reference = "Brown and Warner (1985)"
  )
}

#' @rdname es_models
#' @export
es_model_market <- function() {
  es_linear_model("market",
    regressors = "market", intercept = TRUE,
    label = "Market model",
    reference = "MacKinlay (1997); Fama, Fisher, Jensen and Roll (1969)"
  )
}

#' @rdname es_models
#' @export
es_model_capm <- function() {
  es_linear_model("capm",
    regressors = "mktrf", intercept = FALSE, excess = TRUE,
    label = "CAPM (zero intercept, excess returns)",
    reference = "Sharpe (1964); MacKinlay (1997)"
  )
}

#' @rdname es_models
#' @export
es_model_ff3 <- function() {
  es_linear_model("ff3",
    regressors = c("mktrf", "smb", "hml"), excess = TRUE,
    label = "Fama-French three-factor",
    reference = "Fama and French (1993)"
  )
}

#' @rdname es_models
#' @export
es_model_carhart <- function() {
  es_linear_model("carhart",
    regressors = c("mktrf", "smb", "hml", "umd"),
    excess = TRUE, label = "Carhart four-factor",
    reference = "Carhart (1997)"
  )
}

#' @rdname es_models
#' @export
es_model_ff5 <- function() {
  es_linear_model("ff5",
    regressors = c("mktrf", "smb", "hml", "rmw", "cma"),
    excess = TRUE, label = "Fama-French five-factor",
    reference = "Fama and French (2015)"
  )
}

#' @rdname es_models
#' @export
es_model_ff6 <- function() {
  es_linear_model("ff6",
    regressors = c("mktrf", "smb", "hml", "rmw", "cma", "umd"),
    excess = TRUE, label = "Fama-French six-factor",
    reference = "Fama and French (2018)"
  )
}

#' @rdname es_models
#' @export
es_model_q4 <- function() {
  es_linear_model("q4",
    regressors = c("mktrf", "me", "ia", "roe"),
    excess = TRUE, label = "Hou-Xue-Zhang q-factor",
    reference = "Hou, Xue and Zhang (2015)"
  )
}

#' @rdname es_models
#' @export
es_model_q5 <- function() {
  es_linear_model("q5",
    regressors = c("mktrf", "me", "ia", "roe", "eg"),
    excess = TRUE, label = "Hou-Mo-Xue-Zhang q5",
    reference = "Hou, Mo, Xue and Zhang (2021)"
  )
}

#' @rdname es_models
#' @export
es_model_sy4 <- function() {
  es_linear_model("sy4",
    regressors = c("mktrf", "smb_sy", "mgmt", "perf"),
    excess = TRUE, label = "Stambaugh-Yuan mispricing four-factor",
    reference = "Stambaugh and Yuan (2017)"
  )
}

#' @rdname es_models
#' @export
es_model_dhs3 <- function() {
  es_linear_model("dhs3",
    regressors = c("mktrf", "pead", "fin"),
    excess = TRUE, label = "Daniel-Hirshleifer-Sun behavioural three-factor",
    reference = "Daniel, Hirshleifer and Sun (2020)"
  )
}

#' @rdname es_models
#' @export
es_model_bs6 <- function() {
  es_linear_model("bs6",
    regressors = c("mktrf", "smb", "ia", "roe", "umd", "hml_m"),
    excess = TRUE, label = "Barillas-Shanken six-factor",
    reference = "Barillas and Shanken (2018); Asness and Frazzini (2013)"
  )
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
  check_string(offset, "offset", null_ok = TRUE)
  es_check(is.character(regressors), "`regressors` must be a character vector of role names.",
    type = "model", fix = "Use e.g. `regressors = c(\"market\")`."
  )
  es_check(intercept || length(regressors) || !is.null(offset),
    "A model without intercept, regressors or offset predicts zero returns.",
    type = "model", fix = "Add an intercept, regressors, or an offset role."
  )
  requires <- unique(c(regressors, if (excess) "rf", offset))
  coef_names <- c(if (intercept) "alpha", if (length(regressors)) paste0("beta_", regressors))

  # y = ret - base = X b + e, where base holds the parts with known coefficient 1
  design <- function(data) {
    X <- do.call(cbind, c(if (intercept) list(rep(1, nrow(data))), unname(as.list(data[regressors]))))
    if (is.null(X)) X <- matrix(numeric(0), nrow(data), 0)
    colnames(X) <- coef_names
    X
  }
  base <- function(data) {
    (if (excess) data$rf else 0) + (if (is.null(offset)) 0 else data[[offset]])
  }
  fit <- function(data) {
    y <- data$ret - base(data)
    X <- design(data)
    n <- length(y)
    k <- ncol(X)
    if (k == 0) {
      # Nothing estimated (market-adjusted): the abnormal returns are y itself,
      # and sigma is their demeaned SD with n - 1 df (Brown and Warner 1980, 1985).
      return(list(
        coef = numeric(0), sigma = stats::sd(y), df = n - 1, residuals = y,
        XtX_inv = matrix(numeric(0), 0, 0)
      ))
    }
    es_check(n > k, "Not enough estimation observations for the number of coefficients.",
      type = "model"
    )
    q <- qr(X)
    es_check(q$rank == k, "Regressors are collinear in the estimation window.",
      type = "collinear", fix = "Check for constant or duplicated factor columns."
    )
    b <- qr.coef(q, y)
    e <- as.vector(y - X %*% b)
    # (X'X)^-1 from the QR factor, kept for the prediction-error variance
    XtX_inv <- chol2inv(qr.R(q))[order(q$pivot), order(q$pivot), drop = FALSE]
    dimnames(XtX_inv) <- list(coef_names, coef_names)
    list(
      coef = stats::setNames(b, coef_names), sigma = sqrt(sum(e^2) / (n - k)),
      df = n - k, residuals = e, XtX_inv = XtX_inv
    )
  }
  predict <- function(fitted, newdata) {
    X <- design(newdata)
    as.vector(base(newdata) + if (ncol(X)) X %*% fitted$coef else 0)
  }
  # Cov(AR) = sigma^2 (I + X0 (X'X)^-1 X0'), MacKinlay (1997) eq. 7-8
  forecast_cov <- function(fitted, newdata) {
    X <- design(newdata)
    diag(nrow(X)) + if (ncol(X)) X %*% fitted$XtX_inv %*% t(X) else 0
  }
  m <- es_model(name,
    fit = fit, predict = predict, requires = requires,
    forecast_cov = forecast_cov, label = label, reference = reference
  )
  m$linear <- list(
    regressors = regressors, intercept = intercept,
    excess = excess, offset = offset
  )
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
#'   row of `data`). Optionally `params`, a named list of scalars reported as
#'   extra columns of `fit$params`. Any other elements are kept and passed to
#'   `predict`.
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
#'     list(
#'       coef = c(median = m), sigma = stats::sd(e), df = nrow(data) - 1,
#'       residuals = e
#'     )
#'   },
#'   predict = function(fitted, newdata) {
#'     rep(fitted$coef[["median"]], nrow(newdata))
#'   }
#' )
#' d <- es_data(sim_returns, sim_events, market = "mkt")
#' fit <- es_fit(d, model = median_model)
es_model <- function(name, fit, predict, requires = character(),
                     forecast_cov = NULL, label = name, reference = "") {
  check_string(name, "name")
  es_check(is.function(fit) && is.function(predict), "`fit` and `predict` must be functions.",
    type = "model", fix = "See ?es_model for the required signatures."
  )
  es_check(is.null(forecast_cov) || is.function(forecast_cov),
    "`forecast_cov` must be a function or NULL.",
    type = "model"
  )
  structure(
    list(
      name = name, label = label, fit = fit, predict = predict,
      requires = as.character(requires), forecast_cov = forecast_cov,
      reference = reference
    ),
    class = "es_model"
  )
}

#' @export
print.es_model <- function(x, ...) {
  cat(sprintf("<es_model> %s: %s\n", x$name, x$label))
  cat(sprintf(
    "  Requires roles: %s\n",
    if (length(x$requires)) paste(x$requires, collapse = ", ") else "(none)"
  ))
  if (!is.null(x$linear)) {
    cat(sprintf(
      "  OLS%s%s, regressors: %s\n",
      if (x$linear$intercept) " with intercept" else " without intercept",
      if (x$linear$excess) ", excess returns" else "",
      if (length(x$linear$regressors)) paste(x$linear$regressors, collapse = ", ") else "(none)"
    ))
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
.es_registry$exchanges <- list()

builtin_models <- function() {
  list(
    mean = es_model_mean, market_adjusted = es_model_market_adjusted,
    market = es_model_market, capm = es_model_capm, ff3 = es_model_ff3,
    carhart = es_model_carhart, ff5 = es_model_ff5, ff6 = es_model_ff6,
    q4 = es_model_q4, q5 = es_model_q5, sy4 = es_model_sy4, dhs3 = es_model_dhs3,
    bs6 = es_model_bs6, zoo = es_model_zoo, control = es_model_control,
    did = es_model_did, synth = es_model_synth, classo = es_model_classo, sdid = es_model_sdid,
    gsynth = es_model_gsynth, scholes_williams = es_model_scholes_williams,
    dimson = es_model_dimson, trade_to_trade = es_model_trade_to_trade,
    garch = es_model_garch, gjr_garch = function() es_model_garch("gjr"),
    egarch = function() es_model_garch("egarch"), rolling = es_model_rolling,
    dcc = es_model_dcc, world = es_model_world
  )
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
  registry_add("models", model, "es_model", builtin_models(), overwrite,
    fix = "Create one with es_model() or es_linear_model()."
  )
}

#' @rdname es_register_model
#' @param name Name to remove (the MIC for an exchange).
#' @param what `"model"`, `"test"`, `"source"` or `"exchange"`.
#' @export
es_unregister <- function(name, what = c("model", "test", "source", "exchange")) {
  what <- match_choice(what, c("model", "test", "source", "exchange"), "what")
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

resolve_model <- function(model) registry_get("models", model, "es_model", builtin_models(), "model")
