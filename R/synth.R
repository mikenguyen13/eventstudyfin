#' Synthetic control for one treated unit
#'
#' The synthetic control method of Abadie and Gardeazabal (2003) and Abadie,
#' Diamond and Hainmueller (2010) on a long-format panel of any outcome: one
#' treated unit (a region, a country, a firm) is compared with a weighted
#' average of donor units, with non-negative weights summing to one, that
#' resembles it before `treat_time`. The gap between the treated unit and
#' this synthetic control from `treat_time` on estimates the effect, and
#' in-space placebos give a permutation p-value. For abnormal returns of
#' event firms use [es_model_synth()] instead.
#'
#' @section Predictors:
#' Predictors are measured before treatment, one value per unit:
#' * each column in `predictors`, averaged over `pre_period` (missing values
#'   skipped);
#' * each element of `special`: a vector of periods gives the outcome
#'   averaged over them (one period gives its value), and
#'   `list(column, periods)` the average of another column, like the
#'   `special.predictors` of the Synth package (Abadie et al. 2011). An
#'   atomic vector such as `c(1975, 1980)` is one predictor per period;
#' * with neither, the outcome in every period of `pre_period`.
#'
#' @section Weights:
#' With \eqn{X_1} (\eqn{k \times 1}) and \eqn{X_0} (\eqn{k \times J}) the
#' predictors of the treated unit and the \eqn{J} donors, the weights are
#' \deqn{W(V) = \arg\min_{w \ge 0,\ \sum_j w_j = 1} (X_1 - X_0 w)' V (X_1 - X_0 w),}
#' computed exactly by Wolfe's (1976) nearest-point algorithm, an active-set
#' method that returns a vertex solution with at most \eqn{k + 1} positive
#' weights. When the treated unit lies inside the convex hull of the donors
#' many weight vectors fit perfectly and this one is the sparse choice;
#' Abadie and L'Hour (2021) discuss penalties that make it unique.
#'
#' Each predictor is divided by its standard deviation across the treated
#' unit and the donors of the fit, and \eqn{V} is diagonal with
#' \eqn{\sum_h v_h = 1} on these scaled predictors, so `v` compares
#' predictors measured in different units. `v` chooses \eqn{V}:
#' * `"optimize"` (default): the \eqn{V} whose weights minimise the outcome
#'   mean squared prediction error over `pre_period`,
#'   \eqn{T_0^{-1} \sum_t (Y_{1t} - \sum_j W_j(V) Y_{jt})^2} (Abadie and
#'   Gardeazabal 2003; Abadie et al. 2010). This nested problem is not
#'   convex. It is searched on \eqn{\log V}: candidate starts (the
#'   regression \eqn{V}, equal \eqn{V}, \eqn{V} inversely proportional to
#'   the squared predictor gaps of the best outcome fit, and \eqn{20k}
#'   Dirichlet draws, half of them sparse) are screened; the best eight are
#'   refined by BFGS with the exact gradient on the current set of positive
#'   weights, each followed by a short Nelder and Mead (1965) pass that
#'   crosses the kinks where that set changes, and the two best results by
#'   two longer Nelder-Mead passes. The search stops early if the MSPE
#'   reaches its lower bound, the MSPE of the best simplex weights for the
#'   pre-period outcomes themselves. Without `predictors` and `special` the
#'   bound is attained by equal weights on the unscaled outcomes, so no
#'   search runs. Otherwise the result is a local optimum: compare
#'   `pre_rmspe` across a few `seed` values when the fit matters. The
#'   weights are always recomputed from the reported \eqn{V}, which may be
#'   extreme or not unique: only the fit it yields is identified.
#' * `"regression"`: the starting value alone. Each period's outcome in
#'   `pre_period` is regressed, across the treated unit and the donors, on
#'   an intercept and the scaled predictors (minimum-norm least squares
#'   when units are few), and \eqn{v_h} is proportional to the sum over
#'   periods of the squared slope on predictor \eqn{h}.
#' * `"equal"`: \eqn{v_h = 1/k}.
#'
#' @section Placebo inference:
#' `inference = "placebo"` runs in-space placebos (Abadie et al. 2010,
#' 2015): each donor in turn plays the treated unit at `treat_time`, with
#' the other donors as its pool and \eqn{V} chosen by the same rule. The
#' treated unit is never in a placebo's pool, because its post-treatment
#' outcomes carry the effect. For every unit \eqn{r} is the ratio of the
#' post-treatment to the pre-treatment RMSPE of its gap, and the p-value is
#' \deqn{p = \frac{\#\{j \in \{1\} \cup P : r_j \ge r_1\}}{|P| + 1},}
#' the rank of the treated unit's ratio from the top among itself and the
#' kept placebos \eqn{P}, divided by their number (Abadie et al. 2010
#' report \eqn{1/39} for California; Abadie 2021). Ties count
#' against the treated unit, and the smallest attainable p is
#' \eqn{1/(|P| + 1)}. `pre_filter` keeps only the placebos whose
#' pre-treatment MSPE is at most `pre_filter` times the treated unit's
#' (Abadie et al. 2010 show 20, 5 and 2), for the p-value and the placebo
#' plot; `NULL` keeps every placebo. The ratio already scales each post
#' period gap by its pre-treatment fit, so filtering matters less for the
#' p-value than for the plot (Abadie et al. 2015).
#'
#' @param data A long data frame, one row per unit and period.
#' @param unit,time,outcome Column names: unit id, period (numeric or
#'   Date) and outcome.
#' @param treated Id of the treated unit.
#' @param treat_time First treated period. Earlier periods are the
#'   pre-treatment periods.
#' @param predictors `NULL` or columns averaged over `pre_period`.
#' @param special `NULL`, or periods whose outcome values are predictors:
#'   a list whose elements are periods (averaged into one predictor) or
#'   `list(column, periods)`; an atomic vector gives one predictor per
#'   period. Names of the list name the predictors.
#' @param donors Donor unit ids. Default: every other unit. Donors with a
#'   missing outcome or predictor are dropped with a warning.
#' @param v How to choose the predictor weights: `"optimize"`,
#'   `"equal"` or `"regression"` (see Weights).
#' @param pre_period Pre-treatment periods over which predictors are
#'   averaged and the MSPE is minimised. Default: all of them.
#' @param inference `"placebo"` (default) or `"none"`.
#' @param pre_filter `NULL` or a positive number: placebos with a
#'   pre-treatment MSPE above `pre_filter` times the treated unit's are
#'   left out of the p-value and the placebo plot.
#' @param seed Optional seed for the random Dirichlet starting draws of the
#'   \eqn{V} search; the global random state is restored. Results with
#'   `v = "optimize"` and predictors depend on it only through which local
#'   optimum the search finds.
#' @param x,object An `es_synth` object.
#' @param what For `tidy()`: `"path"`, `"weights"`, `"placebo"` (one row
#'   per unit), `"placebo_path"` (gaps of every unit by period) or
#'   `"balance"`.
#' @param type For `autoplot()`: `"path"` (treated and synthetic),
#'   `"gap"`, `"placebo"` (gaps of the treated unit and the kept placebos)
#'   or `"ratio"` (post/pre RMSPE ratios).
#' @param ... Unused.
#' @return An object of class `es_synth`, a list with
#' \describe{
#'   \item{weights}{tibble of donor `unit` (character) and `weight`,
#'     largest first.}
#'   \item{v}{tibble of `predictor` and `v`, the diagonal of \eqn{V} for
#'     the scaled predictors.}
#'   \item{balance}{tibble of `predictor`, `v`, and its value for the
#'     `treated` unit, the `synthetic` control and the `donor_mean`, on the
#'     original scale.}
#'   \item{path}{tibble of `time`, `treated`, `synthetic`, `gap` (treated
#'     minus synthetic) and `post`.}
#'   \item{pre_rmspe, post_rmspe, ratio}{root mean squared gap before and
#'     from `treat_time`, and post / pre.}
#'   \item{att}{mean gap from `treat_time` on.}
#'   \item{p_value}{placebo p-value, `NA` without placebos.}
#'   \item{placebo}{tibble with one row per unit, the treated unit first:
#'     `unit`, `treated`, `pre_rmspe`, `post_rmspe`, `ratio`, `kept` (passes
#'     `pre_filter`) and `rank` (among the kept units, largest ratio
#'     first); `NULL` without placebos.}
#'   \item{placebo_path}{tibble of `unit`, `time`, `gap`, `treated`,
#'     `kept`; `NULL` without placebos.}
#'   \item{treated, treat_time, outcome}{as given.}
#'   \item{settings}{the arguments used, with the panel, for
#'     [es_synth_in_time()] and [es_synth_loo()].}
#' }
#' `tidy()` returns one of the tables, `glance()` one row with `att`,
#' `pre_rmspe`, `post_rmspe`, `ratio`, `p_value`, `n_donors` and
#' `n_placebos` (kept), and `autoplot()` a ggplot.
#' @references
#' Abadie, A. (2021). Using synthetic controls: Feasibility, data
#' requirements, and methodological aspects. *Journal of Economic
#' Literature*, 59(2), 391-425.
#'
#' Abadie, A., Diamond, A., & Hainmueller, J. (2010). Synthetic control
#' methods for comparative case studies: Estimating the effect of
#' California's tobacco control program. *Journal of the American
#' Statistical Association*, 105(490), 493-505.
#'
#' Abadie, A., Diamond, A., & Hainmueller, J. (2011). Synth: An R package
#' for synthetic control methods in comparative case studies. *Journal of
#' Statistical Software*, 42(13), 1-17.
#'
#' Abadie, A., Diamond, A., & Hainmueller, J. (2015). Comparative politics
#' and the synthetic control method. *American Journal of Political
#' Science*, 59(2), 495-510.
#'
#' Abadie, A., & Gardeazabal, J. (2003). The economic costs of conflict: A
#' case study of the Basque Country. *American Economic Review*, 93(1),
#' 113-132.
#'
#' Abadie, A., & L'Hour, J. (2021). A penalized synthetic control estimator
#' for disaggregated data. *Journal of the American Statistical
#' Association*, 116(536), 1817-1834.
#'
#' Nelder, J. A., & Mead, R. (1965). A simplex method for function
#' minimization. *The Computer Journal*, 7(4), 308-313.
#'
#' Wolfe, P. (1976). Finding the nearest point in a polytope. *Mathematical
#' Programming*, 11(1), 128-149.
#' @family causal
#' @export
#' @examples
#' set.seed(1)
#' panel <- expand.grid(unit = LETTERS[1:8], year = 2001:2015, stringsAsFactors = FALSE)
#' load <- c(A = 1, setNames(seq(0.4, 1.6, length.out = 7), LETTERS[2:8]))
#' trend <- cumsum(rnorm(15))
#' panel$y <- 10 + load[panel$unit] * trend[panel$year - 2000] + rnorm(nrow(panel), 0, 0.2)
#' i <- panel$unit == "A" & panel$year >= 2011
#' panel$y[i] <- panel$y[i] + 2
#' sc <- es_synth(panel, "unit", "year", "y", treated = "A", treat_time = 2011)
#' sc
#' tidy(sc, "weights")
#' glance(sc)
#' autoplot(sc, type = "placebo")
es_synth <- function(data, unit, time, outcome, treated, treat_time, predictors = NULL,
                     special = NULL, donors = NULL, v = c("optimize", "equal", "regression"),
                     pre_period = NULL, inference = c("placebo", "none"), pre_filter = 5,
                     seed = NULL) {
  check_data_frame(data, "data")
  check_string(unit, "unit")
  check_string(time, "time")
  check_string(outcome, "outcome")
  es_check(is.null(predictors) || (is.character(predictors) && !anyNA(predictors)),
           "`predictors` must be NULL or a character vector of column names.",
           fix = "Use e.g. `predictors = c(\"income\", \"population\")`.")
  sp <- synth_special(special, outcome)
  sp_cols <- unique(vapply(sp, `[[`, "", "column"))
  check_columns(data, c(unit = unit, time = time, outcome = outcome,
                        stats::setNames(as.character(predictors), rep("predictors", length(predictors))),
                        stats::setNames(sp_cols, rep("special", length(sp_cols)))), "data")
  v_method <- match_choice(v, c("optimize", "equal", "regression"), "v")
  inference <- match_choice(inference, c("placebo", "none"), "inference")
  es_check(is.null(pre_filter) || (is.numeric(pre_filter) && length(pre_filter) == 1 &&
                                     isTRUE(pre_filter > 0)),
           "`pre_filter` must be NULL or a positive number.",
           fix = "Use e.g. `pre_filter = 5`, or NULL to keep every placebo.")
  cols <- unique(c(unit, time, outcome, predictors, sp_cols))
  d <- as.data.frame(data)[cols]
  for (col in unique(c(outcome, predictors, sp_cols))) {
    check_numeric_col(d[[col]], col, if (col == outcome) "outcome" else "predictors")
  }
  tt <- d[[time]]
  es_check(is.numeric(tt) || inherits(tt, c("Date", "POSIXt")),
           sprintf("Column `%s` (`time`) must be numeric or a Date, not %s.", time, class(tt)[1]),
           type = "column_type", fix = "Use years or period numbers, or convert with as.Date().")
  ids <- as.character(d[[unit]])
  es_check(!anyDuplicated(data.frame(ids, tt)),
           sprintf("`data` has more than one row for some `%s` and `%s`.", unit, time),
           type = "duplicate", fix = "Keep one row per unit and period.")
  treated <- as.character(treated)
  es_check(length(treated) == 1 && treated %in% ids,
           sprintf("The treated unit `%s` is not in column `%s`.", treated[1], unit),
           fix = sprintf("Pass one id from `data$%s`.", unit))
  donors <- if (is.null(donors)) setdiff(unique(ids), treated) else unique(as.character(donors))
  es_check(!treated %in% donors, "The treated unit cannot also be a donor.",
           fix = "Remove it from `donors`.")
  miss <- setdiff(donors, ids)
  es_check(!length(miss), sprintf("Donor%s %s not in column `%s`.", plural(length(miss)),
                                  fmt_vec(miss), unit), fix = "Check the ids in `donors`.")
  es_check(length(treat_time) == 1 && !is.na(treat_time), "`treat_time` must be a single period.",
           fix = "Pass the first treated period, e.g. `treat_time = 1989`.")
  # The treated unit's periods define the panel; donors must cover them.
  times <- sort(unique(tt[ids == treated]))
  keep <- ids %in% c(treated, donors) & tt %in% times
  d <- d[keep, , drop = FALSE]
  ids <- ids[keep]
  tt <- tt[keep]
  pre <- times < treat_time
  es_check(any(pre) && !all(pre),
           sprintf("`treat_time` must leave periods both before and from it; the data cover %s to %s.",
                   format(times[1]), format(times[length(times)])),
           fix = "Pass the first treated period.")
  es_check(is.null(pre_period) || (length(pre_period) > 0 && all(pre_period %in% times[pre])),
           "`pre_period` must be periods in the data before `treat_time`.",
           fix = "Leave `pre_period = NULL` to use every pre-treatment period.")
  for (s in sp) {
    es_check(all(s$periods %in% times[pre]),
             sprintf("Special predictor `%s` uses periods that are not pre-treatment periods of the data.", s$name),
             fix = "Use periods before `treat_time`.")
  }

  units <- c(treated, donors)
  wide <- function(col) {
    M <- matrix(NA_real_, length(times), length(units), dimnames = list(NULL, units))
    M[cbind(match(tt, times), match(ids, units))] <- d[[col]]
    M
  }
  Y <- wide(outcome)
  pp <- if (is.null(pre_period)) pre else times %in% pre_period
  avg <- function(col, rows) colMeans(wide(col)[rows, , drop = FALSE], na.rm = TRUE)
  X <- rbind(do.call(rbind, lapply(stats::setNames(predictors, predictors), avg, rows = pp)),
             do.call(rbind, lapply(stats::setNames(sp, vapply(sp, `[[`, "", "name")),
                                   function(s) avg(s$column, match(s$periods, times)))))
  outcome_only <- is.null(X)
  if (outcome_only) X <- `rownames<-`(Y[pp, , drop = FALSE], sprintf("%s(%s)", outcome, as.character(times[pp])))
  rownames(X) <- make.unique(rownames(X))
  es_check(!anyNA(Y[, 1]) && !anyNA(X[, 1]),
           sprintf("The treated unit `%s` has missing outcomes or predictors.", treated),
           type = "missing_value", fix = "Complete its series, or drop the periods or predictors concerned.")
  bad <- colSums(is.na(Y)) + colSums(is.na(X)) > 0
  if (any(bad)) {
    es_warn(sprintf("Dropped %d donor%s with missing outcomes or predictors: %s.", sum(bad),
                    plural(sum(bad)), fmt_vec(units[bad])), type = "missing_value")
    Y <- Y[, !bad, drop = FALSE]
    X <- X[, !bad, drop = FALSE]
    units <- units[!bad]
    donors <- units[-1]
  }
  es_check(length(donors) >= 1 + (inference == "placebo"),
           sprintf("%d usable donor%s: too few for %s.", length(donors), plural(length(donors)),
                   if (inference == "placebo") "placebo inference" else "a synthetic control"),
           fix = "Add donors, or use `inference = \"none\"`.")

  Z <- Y[pp, , drop = FALSE]
  dn <- seq_along(donors) + 1L
  fits <- with_seed(seed, {
    one <- function(tr, pool) synth_core(X, Z, Y, pre, tr, pool, v_method, outcome_only)
    c(list(one(1L, dn)),
      if (inference == "placebo") lapply(dn, function(j) one(j, setdiff(dn, j))))
  })
  m <- fits[[1]]
  w <- m$w
  out <- list(
    weights = tibble::tibble(unit = donors, weight = w)[order(-w), ],
    v = tibble::tibble(predictor = rownames(X), v = m$v),
    balance = tibble::tibble(predictor = rownames(X), v = m$v, treated = unname(X[, 1]),
                             synthetic = unname(drop(X[, dn, drop = FALSE] %*% w)),
                             donor_mean = unname(rowMeans(X[, dn, drop = FALSE]))),
    path = tibble::tibble(time = times, treated = unname(Y[, 1]), synthetic = m$synthetic,
                          gap = m$gap, post = !pre),
    pre_rmspe = m$pre_rmspe, post_rmspe = m$post_rmspe, ratio = m$post_rmspe / m$pre_rmspe,
    att = mean(m$gap[!pre]), p_value = NA_real_, placebo = NULL, placebo_path = NULL,
    treated = treated, treat_time = treat_time, outcome = outcome)
  if (inference == "placebo") {
    pre_r <- vapply(fits, `[[`, 0, "pre_rmspe")
    post_r <- vapply(fits, `[[`, 0, "post_rmspe")
    ratio <- post_r / pre_r
    kept <- if (is.null(pre_filter)) rep(TRUE, length(fits)) else pre_r^2 <= pre_filter * pre_r[1]^2
    kept[1] <- TRUE
    rk <- rep(NA_integer_, length(fits))
    # rank(-r, "max") counts the kept units whose ratio is at least r.
    rk[kept] <- as.integer(rank(-ratio[kept], ties.method = "max"))
    is_tr <- seq_along(fits) == 1
    if (sum(kept) == 1) {
      es_warn("No placebo passes `pre_filter`; the p-value is NA.", type = "placebo")
    } else {
      out$p_value <- rk[1] / sum(kept)
    }
    out$placebo <- tibble::tibble(unit = units, treated = is_tr, pre_rmspe = pre_r,
                                  post_rmspe = post_r, ratio = ratio, kept = kept, rank = rk)
    out$placebo_path <- tibble::tibble(unit = rep(units, each = length(times)),
                                       time = rep(times, length(units)),
                                       gap = unlist(lapply(fits, `[[`, "gap"), use.names = FALSE),
                                       treated = rep(is_tr, each = length(times)),
                                       kept = rep(kept, each = length(times)))
  }
  out$settings <- list(data = d, unit = unit, time = time, outcome = outcome, treated = treated,
                       treat_time = treat_time, predictors = predictors, special = special,
                       donors = donors, v = v_method, pre_period = pre_period,
                       inference = inference, pre_filter = pre_filter, seed = seed)
  structure(out, class = "es_synth")
}

# `special` as a list of (column, periods, name): bare periods mean the
# outcome, list(column, periods) another column.
synth_special <- function(special, outcome) {
  if (is.null(special)) return(list())
  es_check((is.list(special) || is.atomic(special)) && length(special) > 0,
           "`special` must be NULL, a list of periods, or a vector of periods.",
           fix = "Use e.g. `special = list(1975, 1980:1984, list(\"income\", 1980))`.")
  sp <- as.list(special)
  nm <- names(sp) %||% rep("", length(sp))
  lapply(seq_along(sp), function(i) {
    s <- sp[[i]]
    pair <- is.list(s) && length(s) == 2 && is.character(s[[1]]) && length(s[[1]]) == 1
    p <- if (pair) s[[2]] else s
    es_check((pair || is.atomic(s)) && is.atomic(p) && length(p) > 0 && !anyNA(p),
             sprintf("Element %d of `special` must be periods or list(column, periods).", i),
             fix = "Use e.g. `special = list(1975, 1980:1984, list(\"income\", 1980))`.")
    col <- if (pair) s[[1]] else outcome
    lab <- if (length(p) == 1) as.character(p) else paste(as.character(range(p)), collapse = "-")
    list(column = col, periods = p, name = if (nzchar(nm[i])) nm[i] else sprintf("%s(%s)", col, lab))
  })
}

# One synthetic control: column `tr` of X (predictors x units), Z (pre_period
# outcomes) and Y (all outcomes) against the donor columns `dn`.
synth_core <- function(X, Z, Y, pre, tr, dn, v_method, outcome_only) {
  u <- c(tr, dn)
  # V acts on predictors scaled to unit variance across the units of this fit.
  s <- apply(X[, u, drop = FALSE], 1, stats::sd)
  s[!(s > 0)] <- 1
  Xs <- X[, u, drop = FALSE] / s
  X0 <- Xs[, -1, drop = FALSE]
  k <- nrow(X)
  # Equal weights on the unscaled outcomes minimise the outcome MSPE, so with
  # outcome predictors alone the nested search has a closed form.
  v <- if (k == 1) 1 else if (v_method == "equal") rep(1 / k, k) else
    if (outcome_only && v_method == "optimize") s^2 / sum(s^2) else {
      v0 <- v_regression(Xs, Z[, u, drop = FALSE])
      if (v_method == "regression") v0 else v_search(X0, Xs[, 1], Z[, dn, drop = FALSE], Z[, tr], v0)
    }
  w <- simplex_wolfe(sqrt(v) * X0, sqrt(v) * Xs[, 1])
  synthetic <- drop(Y[, dn, drop = FALSE] %*% w)
  gap <- unname(Y[, tr] - synthetic)
  list(w = w, v = unname(v), synthetic = synthetic, gap = gap,
       pre_rmspe = sqrt(mean(gap[pre]^2)), post_rmspe = sqrt(mean(gap[!pre]^2)))
}

# Regression start: one cross-sectional regression per period of the outcome
# on an intercept and the scaled predictors (minimum-norm least squares by the
# SVD); v_h is proportional to the sum of the squared slopes on predictor h.
v_regression <- function(Xs, Zu) {
  D <- cbind(1, t(Xs))
  s <- svd(D)
  ok <- s$d > max(dim(D)) * s$d[1] * .Machine$double.eps
  B <- s$v[, ok, drop = FALSE] %*% (crossprod(s$u[, ok, drop = FALSE], t(Zu)) / s$d[ok])
  v <- rowSums(B[-1, , drop = FALSE]^2)
  if (sum(v) > 0) v / sum(v) else rep(1 / length(v), length(v))
}

# Nested V search (Abadie and Gardeazabal 2003) on theta = log V: min over
# theta of the pre-period MSPE of z1 - Z0 W(V). The outer problem is not
# convex and is flat wherever W(V) sits on a vertex, so the search screens
# many starts, runs BFGS with the exact gradient on the current active set
# from the eight best, each followed by a short Nelder-Mead pass to cross
# active sets, where the gradient jumps, then polishes the two best with
# Nelder-Mead. Reaching the MSPE of the best simplex fit to the outcomes
# themselves, which no V can beat, ends it early.
v_search <- function(X0, x1, Z0, z1, v0) {
  k <- nrow(X0)
  ws <- simplex_wolfe(Z0, z1)
  bound <- mean((z1 - Z0 %*% ws)^2) + 1e-10 * mean(z1^2)
  Q <- X0 - x1
  m <- list()
  # optim() calls f and gr at the same theta: solve once.
  at <- function(th) {
    if (!identical(th, m$th)) {
      v <- exp(th - max(th))
      v <- v / sum(v)
      w <- simplex_wolfe(sqrt(v) * X0, sqrt(v) * x1)
      m <<- list(th = th, v = v, S = which(w > 0), r = drop(z1 - Z0 %*% w))
    }
    m
  }
  f <- function(th) mean(at(th)$r^2)
  # On a fixed active set S, w_S = u / sum(u) with u = M^-1 1 and
  # M = Q_S' V Q_S + 11' (Wolfe's affine minimiser), and dM/dv_h = q_h q_h'.
  gr <- function(th) {
    a <- at(th)
    QS <- Q[, a$S, drop = FALSE]
    Mi <- if (length(a$S) > 1) tryCatch(solve(crossprod(sqrt(a$v) * QS) + 1), error = function(e) NULL)
    if (is.null(Mi)) return(numeric(k))
    u <- rowSums(Mi)
    dU <- -(Mi %*% t(QS)) * rep(drop(QS %*% u), each = length(u))
    dw <- (dU - u %o% colSums(dU) / sum(u)) / sum(u)
    dv <- drop(crossprod(dw, crossprod(Z0[, a$S, drop = FALSE], a$r))) * -2 / length(a$r)
    a$v * (dv - sum(a$v * dv))
  }
  # Starts: the regression V, equal V, the inverse squared imbalance of the
  # MSPE-optimal weights (favouring predictors they already balance), and
  # 10k dense and 10k sparse Dirichlet draws; good V are often sparse.
  r2 <- drop(x1 - X0 %*% ws)^2
  E <- matrix(stats::rgamma(20 * k * k, rep(c(1, 0.2), each = 10 * k * k)), ncol = k, byrow = TRUE)
  st <- rbind(v0, 1, 1 / (r2 + 1e-8 * mean(r2) + 1e-300), E)
  th <- log(pmax(st / rowSums(st), 1e-8))
  val <- apply(th, 1, f)
  best <- list(par = th[which.min(val), ], value = min(val))
  # BFGS stalls where the active set changes, so its end values rank basins
  # poorly: a short Nelder-Mead pass from every end before choosing two.
  ends <- list()
  for (i in utils::head(order(val), 8)) {
    if (best$value <= bound) break
    o <- stats::optim(th[i, ], f, gr, method = "BFGS", control = list(maxit = 100))
    n <- stats::optim(o$par, f, control = list(maxit = 20 * k, reltol = 1e-8))
    if (n$value < o$value) o <- n
    if (o$value < best$value) best <- o
    ends <- c(ends, list(o))
  }
  for (o in utils::head(ends[order(vapply(ends, `[[`, 0, "value"))], 2)) {
    if (best$value <= bound) break
    for (j in 1:2) o <- stats::optim(o$par, f, control = list(maxit = 50 * k, reltol = 1e-10))
    if (o$value < best$value) best <- o
  }
  v <- exp(best$par - max(best$par))
  v / sum(v)
}

# Least squares on the simplex, min ||b - A w|| over w >= 0, sum(w) = 1, as
# the point of the polytope conv{a_j - b} nearest the origin (Wolfe 1976).
# The active set S stays affinely independent; each major cycle adds the
# vertex most opposed to the current point, each minor cycle moves to the
# affine minimiser of S, stepping back to drop vertices whose weight would
# turn negative. Exact up to rounding, unlike Frank-Wolfe.
simplex_wolfe <- function(A, b, tol = 1e-12, max_iter = 10000L) {
  P <- A - as.vector(b)
  nrm <- colSums(P^2)
  S <- which.min(nrm)
  lam <- 1
  prev <- NULL
  for (it in seq_len(max_iter)) {
    repeat {
      # Affine minimiser of S: alpha ~ M^-1 1 with M = P_S'P_S + 11' = R'R.
      q <- qr(rbind(1, P[, S, drop = FALSE]))
      if (q$rank < length(S)) {
        # The new vertex lies in the affine hull of S, to rounding: drop it.
        S <- S[-length(S)]
        lam <- lam[-length(lam)] / sum(lam[-length(lam)])
        next
      }
      a <- rowSums(chol2inv(qr.R(q)))
      a <- a / sum(a)
      if (all(a > tol)) {
        lam <- a
        break
      }
      neg <- which(a <= tol)
      step <- lam[neg] / (lam[neg] - a[neg])
      lam <- min(step) * a + (1 - min(step)) * lam
      lam[neg[which.min(step)]] <- 0
      S <- S[lam > 0]
      lam <- lam[lam > 0] / sum(lam[lam > 0])
    }
    # Back at the previous corral: rounding cancelled the new vertex's weight,
    # which exact arithmetic never does, so x is optimal to working precision.
    if (identical(S, prev)) break
    x <- drop(P[, S, drop = FALSE] %*% lam)
    g <- drop(crossprod(P, x))
    j <- which.min(g)
    # Stop when the Frank-Wolfe gap x'(x - p_j) is negligible.
    if (sum(x^2) - g[j] <= tol * max(nrm[c(S, j)]) || j %in% S) break
    prev <- S
    S <- c(S, j)
    lam <- c(lam, 0)
  }
  w <- numeric(ncol(A))
  w[S] <- lam
  w
}

#' @export
print.es_synth <- function(x, ...) {
  pos <- x$weights[x$weights$weight > 0, ]
  cat(sprintf("<es_synth> Synthetic control for `%s` on `%s`, treated from %s\n", x$treated,
              x$outcome, format(x$treat_time)))
  cat(sprintf("  %d donors (%d with positive weight), %d predictor%s, V: %s\n", nrow(x$weights),
              nrow(pos), nrow(x$v), plural(nrow(x$v)), x$settings$v))
  cat(sprintf("  Pre-RMSPE %.4g, post-RMSPE %.4g, ratio %.4g; ATT (mean post gap) %.4g\n",
              x$pre_rmspe, x$post_rmspe, x$ratio, x$att))
  if (!is.null(x$placebo)) {
    n <- sum(x$placebo$kept) - 1L
    cat(sprintf("  Placebo p = %s: rank %d of %d on the RMSPE ratio (%d in-space placebo%s, %s)\n",
                format_p(x$p_value), x$placebo$rank[1], n + 1L, n, plural(n),
                if (is.null(x$settings$pre_filter)) "no pre-fit filter" else
                  sprintf("pre-MSPE <= %g x treated", x$settings$pre_filter)))
  }
  top <- utils::head(pos, 5)
  cat(sprintf("  Weights: %s%s\n", paste(sprintf("%s %.3f", top$unit, top$weight), collapse = ", "),
              if (nrow(pos) > 5) sprintf(" (+%d more)", nrow(pos) - 5) else ""))
  invisible(x)
}

#' @rdname es_synth
#' @exportS3Method generics::tidy
tidy.es_synth <- function(x, what = c("path", "weights", "placebo", "placebo_path", "balance"), ...) {
  what <- match_choice(what, c("path", "weights", "placebo", "placebo_path", "balance"), "what")
  es_check(!what %in% c("placebo", "placebo_path") || !is.null(x$placebo),
           "`x` has no placebo results.", fix = "Refit with `inference = \"placebo\"`.")
  x[[what]]
}

#' @rdname es_synth
#' @exportS3Method generics::glance
glance.es_synth <- function(x, ...) {
  tibble::tibble(att = x$att, pre_rmspe = x$pre_rmspe, post_rmspe = x$post_rmspe, ratio = x$ratio,
                 p_value = x$p_value, n_donors = nrow(x$weights),
                 n_placebos = if (is.null(x$placebo)) 0L else sum(x$placebo$kept) - 1L)
}

#' @rdname es_synth
#' @exportS3Method ggplot2::autoplot
autoplot.es_synth <- function(object, type = c("path", "gap", "placebo", "ratio"), ...) {
  type <- match_choice(type, c("path", "gap", "placebo", "ratio"), "type")
  es_check(type %in% c("path", "gap") || !is.null(object$placebo),
           sprintf("`type = \"%s\"` needs placebo results.", type),
           fix = "Refit with `inference = \"placebo\"`.")
  p <- object$path
  start <- ggplot2::geom_vline(xintercept = object$treat_time, linetype = "dashed", colour = "grey50")
  zero <- ggplot2::geom_hline(yintercept = 0, colour = "grey60")
  xlab <- object$settings$time
  sub <- sprintf("ATT %.4g; pre-RMSPE %.4g%s", object$att, object$pre_rmspe,
                 if (is.na(object$p_value)) "" else sprintf("; placebo p = %s", format_p(object$p_value)))
  switch(type,
    path = {
      lab <- c(sprintf("Treated (%s)", object$treated), "Synthetic")
      long <- data.frame(time = rep(p$time, 2), value = c(p$treated, p$synthetic),
                         series = factor(rep(lab, each = nrow(p)), lab))
      ggplot2::ggplot(long, ggplot2::aes(.data$time, .data$value, colour = .data$series,
                                         linetype = .data$series)) +
        start + ggplot2::geom_line() +
        ggplot2::scale_colour_manual(values = c("#4C72B0", "#C44E52")) +
        ggplot2::labs(x = xlab, y = object$outcome, colour = NULL, linetype = NULL,
                      title = sprintf("%s and its synthetic control", object$treated), subtitle = sub)
    },
    gap = ggplot2::ggplot(p, ggplot2::aes(.data$time, .data$gap)) + zero + start +
      ggplot2::geom_line(colour = "#4C72B0") +
      ggplot2::labs(x = xlab, y = sprintf("Gap in %s (treated - synthetic)", object$outcome),
                    title = sprintf("Treated minus synthetic %s", object$treated), subtitle = sub),
    placebo = {
      pl <- object$placebo_path[object$placebo_path$kept, ]
      ggplot2::ggplot(pl, ggplot2::aes(.data$time, .data$gap, group = .data$unit)) + zero + start +
        ggplot2::geom_line(data = pl[!pl$treated, ], colour = "grey75") +
        ggplot2::geom_line(data = pl[pl$treated, ], colour = "#C44E52", linewidth = 0.9) +
        ggplot2::labs(x = xlab, y = sprintf("Gap in %s", object$outcome),
                      title = sprintf("%s (red) and in-space placebos", object$treated),
                      subtitle = sprintf("%d placebos%s; p = %s", sum(object$placebo$kept) - 1L,
                                         if (is.null(object$settings$pre_filter)) "" else
                                           sprintf(" with pre-MSPE <= %g x treated", object$settings$pre_filter),
                                         format_p(object$p_value)))
    },
    ratio = {
      tab <- object$placebo[object$placebo$kept, ]
      tab$unit <- factor(tab$unit, tab$unit[order(tab$ratio)])
      ggplot2::ggplot(tab, ggplot2::aes(.data$ratio, .data$unit, fill = .data$treated)) +
        ggplot2::geom_col() +
        ggplot2::scale_fill_manual(values = c(`FALSE` = "grey70", `TRUE` = "#C44E52"), guide = "none") +
        ggplot2::labs(x = "Post/pre-treatment RMSPE ratio", y = NULL,
                      title = "RMSPE ratios of the treated unit (red) and placebos",
                      subtitle = sprintf("p = %s: rank %d of %d", format_p(object$p_value),
                                         object$placebo$rank[1], nrow(tab)))
    })
}

#' In-time placebo for a synthetic control
#'
#' Re-estimates an [es_synth()] fit as if treatment had started at
#' `fake_time`, a pre-treatment period, using only the data before the real
#' `treat_time` (Abadie et al. 2015). A synthetic control that tracks the
#' treated unit from `fake_time` up to the real treatment supports the
#' design; a large fake effect warns that the post-treatment gap may not be
#' caused by the treatment.
#'
#' Predictors are recomputed over the periods before `fake_time`, and
#' `pre_period` is cut to them. `special` predictors must lie before
#' `fake_time`; pass new ones through `...` if they do not.
#'
#' @param x An `es_synth` object.
#' @param fake_time The placebo treatment period: after the first period of
#'   the data and before `treat_time`.
#' @param ... Further [es_synth()] arguments that replace those of `x`,
#'   such as `special`, `v` or `inference` (default `"none"`).
#' @return An `es_synth` object for the placebo date, whose `att` is the
#'   mean gap from `fake_time` to the period before the real treatment.
#' @references
#' Abadie, A., Diamond, A., & Hainmueller, J. (2015). Comparative politics
#' and the synthetic control method. *American Journal of Political
#' Science*, 59(2), 495-510.
#' @family causal
#' @export
#' @examples
#' set.seed(1)
#' panel <- expand.grid(unit = LETTERS[1:8], year = 2001:2015, stringsAsFactors = FALSE)
#' load <- c(A = 1, setNames(seq(0.4, 1.6, length.out = 7), LETTERS[2:8]))
#' trend <- cumsum(rnorm(15))
#' panel$y <- 10 + load[panel$unit] * trend[panel$year - 2000] + rnorm(nrow(panel), 0, 0.2)
#' sc <- es_synth(panel, "unit", "year", "y", treated = "A", treat_time = 2011,
#'                inference = "none")
#' fake <- es_synth_in_time(sc, fake_time = 2007)
#' fake$att
#' autoplot(fake)
es_synth_in_time <- function(x, fake_time, ...) {
  es_check(inherits(x, "es_synth"), "`x` must be an es_synth object.", fix = "Fit it with es_synth().")
  times <- x$path$time
  es_check(length(fake_time) == 1 && !is.na(fake_time) && fake_time > times[1] &&
             fake_time < x$treat_time,
           sprintf("`fake_time` must lie after %s and before the treatment at %s.", format(times[1]),
                   format(x$treat_time)),
           fix = "Pick a pre-treatment period that leaves earlier periods to fit on.")
  s <- x$settings
  d <- s$data[s$data[[s$time]] < x$treat_time, , drop = FALSE]
  args <- list(data = d, treat_time = fake_time, inference = "none",
               pre_period = if (!is.null(s$pre_period)) s$pre_period[s$pre_period < fake_time])
  synth_rerun(x, utils::modifyList(args, list(...), keep.null = TRUE))
}

#' Leave-one-out synthetic controls
#'
#' Re-estimates an [es_synth()] fit once for every donor with a positive
#' weight, leaving that donor out of the pool (Abadie et al. 2015). If the
#' estimated effect rests on one donor, the leave-one-out paths fan out
#' after treatment.
#'
#' @param x An `es_synth` object.
#' @return A tibble with one row per left-out donor and period: `dropped`
#'   (the donor left out), `time`, `treated`, `synthetic` and `gap`.
#' @references
#' Abadie, A., Diamond, A., & Hainmueller, J. (2015). Comparative politics
#' and the synthetic control method. *American Journal of Political
#' Science*, 59(2), 495-510.
#' @family causal
#' @export
#' @examples
#' set.seed(1)
#' panel <- expand.grid(unit = LETTERS[1:8], year = 2001:2015, stringsAsFactors = FALSE)
#' load <- c(A = 1, setNames(seq(0.4, 1.6, length.out = 7), LETTERS[2:8]))
#' trend <- cumsum(rnorm(15))
#' panel$y <- 10 + load[panel$unit] * trend[panel$year - 2000] + rnorm(nrow(panel), 0, 0.2)
#' sc <- es_synth(panel, "unit", "year", "y", treated = "A", treat_time = 2011,
#'                inference = "none")
#' loo <- es_synth_loo(sc)
#' unique(loo$dropped)
es_synth_loo <- function(x) {
  es_check(inherits(x, "es_synth"), "`x` must be an es_synth object.", fix = "Fit it with es_synth().")
  donors <- x$settings$donors
  es_check(length(donors) >= 2, "Leave-one-out needs at least two donors.",
           fix = "Fit `x` with more donors.")
  out <- lapply(x$weights$unit[x$weights$weight > 0], function(j) {
    p <- synth_rerun(x, list(donors = setdiff(donors, j), inference = "none"))$path
    tibble::tibble(dropped = j, time = p$time, treated = p$treated, synthetic = p$synthetic, gap = p$gap)
  })
  do.call(rbind, out)
}

# es_synth() again with the settings of `x`, those in the list `new` replaced.
# Named arguments (not do.call) keep the panel out of any error call.
synth_rerun <- function(x, new) {
  ok <- setdiff(names(formals(es_synth)), c("unit", "time", "outcome", "treated"))
  es_check(!length(new) || (!is.null(names(new)) && all(names(new) %in% ok)),
           sprintf("Cannot replace %s.", fmt_vec(setdiff(names(new), ok))),
           fix = sprintf("Pass only %s.", fmt_vec(ok, 12)))
  a <- x$settings
  a[names(new)] <- new
  es_synth(a$data, a$unit, a$time, a$outcome, a$treated, a$treat_time, predictors = a$predictors,
           special = a$special, donors = a$donors, v = a$v, pre_period = a$pre_period,
           inference = a$inference, pre_filter = a$pre_filter, seed = a$seed)
}
