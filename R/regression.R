# Internal (weighted) least squares with the covariance estimators used by
# es_cross_section() and es_calendar_time(). Kept here, not in sandwich, so
# the core package needs no extra dependency; tests check it against
# sandwich and lm().
#
# se: "classical", "HC0"-"HC3" (White 1980; MacKinnon and White 1985),
# "cluster" (CR1, one- or two-way; Cameron, Gelbach and Miller 2011),
# "HAC" (Newey and West 1987, Bartlett kernel).
ls_fit <- function(X, y, w = NULL, se = "classical", cluster = NULL, lag = NULL) {
  n <- nrow(X)
  k <- ncol(X)
  sw <- if (is.null(w)) rep(1, n) else sqrt(w)
  Xw <- X * sw
  yw <- y * sw
  qx <- qr(Xw)
  es_check(qx$rank == k, "The regressors are collinear.",
    type = "model",
    fix = "Drop redundant variables or factor levels."
  )
  bread <- chol2inv(qr.R(qx))[order(qx$pivot), order(qx$pivot), drop = FALSE]
  b <- drop(bread %*% crossprod(Xw, yw))
  e <- drop(yw - Xw %*% b)
  df <- n - k
  meat <- function(u) crossprod(Xw * u)
  sandwich <- function(m) bread %*% m %*% bread
  V <- switch(se,
    classical = sum(e^2) / df * bread,
    HC0 = sandwich(meat(e)),
    HC1 = sandwich(meat(e)) * n / df,
    HC2 = sandwich(meat(e / sqrt(1 - hat_values(Xw, bread)))),
    HC3 = sandwich(meat(e / (1 - hat_values(Xw, bread)))),
    cluster = {
      cl <- as.data.frame(cluster)
      # Two-way: V_a + V_b - V_ab (Cameron, Gelbach and Miller 2011)
      parts <- if (ncol(cl) == 1) {
        list(list(cl[[1]], 1))
      } else {
        list(list(cl[[1]], 1), list(cl[[2]], 1), list(paste(cl[[1]], cl[[2]], sep = "\r"), -1))
      }
      Reduce(`+`, lapply(parts, function(p) p[[2]] * cluster_vcov(Xw, e, p[[1]], bread, n, k)))
    },
    HAC = {
      L <- lag %||% floor(4 * (n / 100)^(2 / 9))
      u <- Xw * e
      m <- crossprod(u)
      for (l in seq_len(min(L, n - 1))) {
        g <- crossprod(u[-seq_len(l), , drop = FALSE], u[seq_len(n - l), , drop = FALSE])
        m <- m + (1 - l / (L + 1)) * (g + t(g))
      }
      sandwich(m) * n / df
    }
  )
  if (se == "cluster") df <- min(vapply(as.data.frame(cluster), function(z) length(unique(z)), 1L)) - 1L
  dimnames(V) <- list(colnames(X), colnames(X))
  # weighted R-squared; uncentred without an intercept
  ybar <- if (colnames(X)[1] %in% c("(Intercept)", "alpha")) sum(sw * yw) / sum(sw^2) else 0
  r2 <- 1 - sum(e^2) / sum((yw - ybar * sw)^2)
  list(
    coef = stats::setNames(b, colnames(X)), vcov = V, df = df, residuals = e / sw,
    sigma = sqrt(sum(e^2) / (n - k)), r_squared = r2, n = n, k = k, bread = bread
  )
}

hat_values <- function(Xw, bread) rowSums((Xw %*% bread) * Xw)

# CR1: G/(G-1) * (n-1)/(n-k), as Stata and sandwich::vcovCL(type = "HC1").
cluster_vcov <- function(Xw, e, cl, bread, n, k) {
  G <- length(unique(cl))
  s <- rowsum(Xw * e, as.character(cl))
  bread %*% crossprod(s) %*% bread * (G / (G - 1)) * ((n - 1) / (n - k))
}

coef_table <- function(f, dist = "t") {
  se <- sqrt(diag(f$vcov))
  stat <- f$coef / se
  p <- 2 * stats::pt(-abs(stat), df = max(f$df, 1))
  tibble::tibble(
    term = names(f$coef), estimate = unname(f$coef), std_error = unname(se),
    statistic = unname(stat), df = f$df, p_value = unname(p),
    stars = sig_stars(unname(p))
  )
}
