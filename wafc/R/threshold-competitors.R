## wafc/R/threshold-competitors.R -- one threshold on the blocks for every
## method (step E9.1a, the gate G1).
##
## The question the gate asks is whether the advantage of structure of the
## WAFC survives when its competitors receive the same threshold by block.
## The threshold of wafc/R/threshold.R reads a block by the Euclidean norm
## of its wavelet coefficients, which only a fit on the wavelet design has.
## This file reads every fit by one functional of its components instead,
## so that the same rule can be applied to the WAFC, to the GAM, to the
## B-spline group LASSO and to the block LASSO of Klopp and Pensky.
##
## The statistic. For a fit whose component of the block (l, m) is g_lm,
##
##   N_lm = sqrt(mean_k gc_lm(v_k)^2),   v_k = (k - 1/2)/K,  K = 16384,
##
## where v is the modulator u_m on the scale of the design of the WAFC
## (wafc_rescale() with eps = 0, so that the training sample of u_m spans
## [0, 1] exactly, with its location and scale), and gc_lm is g_lm centred
## by its mean on the grid, gbar_lm. For the WAFC the columns of a block
## are periodized wavelets orthonormal on [0, 1), with the constant scaling
## function left out, so by Parseval N_lm is the norm of the coefficients
## of the block, the statistic of wafc_threshold(); the tests check it to a
## relative tolerance of 1e-6. The midpoint rule is what limits that: with
## K = 4096 the largest relative error is 3.2e-6 at J = 7 and 1.1e-5 at
## J = 8, with K = 16384 it is 2.7e-8 and 1.0e-7, and with K = 65536 it
## reaches about 1e-9, the precision of the table of the wavelets.
##
## The thresholded estimator. A block whose statistic is not above t is
## removed as a centred component: its centred part leaves the fit and its
## mean on the grid stays in the level c_l, so that removing a block never
## moves the level of the coefficient. The blocks kept are untouched. For
## the WAFC the mean of a block on the grid is zero up to the error of the
## midpoint rule, and the estimator is the one of wafc_threshold().
##
## The rules. "cv" and "cv1se" are the rules of wafc/R/threshold.R with the
## statistic above: every fold of the fit is refitted at the tuning the
## whole sample chose, with no new search; the candidates of t are
## exhaustive (the breakpoints are the statistics of the fold fits, and a
## thresholded fold fit is constant between two of them); the error of an
## interval is the mean over the folds of the squared error on the
## observations a fold leaves out, with its standard error between folds;
## and the t returned is chosen by wafc_thr_pick() of that file, the
## midpoint of the best interval. The refit of a fold, by method:
##
##   wafc    the fold fits of wafc_threshold_folds(), at (J, lambda) of the
##           whole sample;
##   gam     the same formula, the same basis dimension k and the smoothing
##           parameters fixed at the ones of the whole sample (sp), on the
##           engine of the fit; nothing is estimated but the coefficients;
##   bsgl    the same dimension df, the path of grpreg down to the lambda
##           of the whole sample, read at the point nearest to it;
##   klopp   the fold fits of wafc_thr_base_klopp(), which read the fold in
##           the same way.
##
## One more estimator of structure stands beside the threshold and is not
## thresholded: wafc_fit_bsgl_mcp(), the group MCP on the B-spline sieve at
## a given df with lambda by BIC, whose structure is its nonzero groups.
##
## Every object returned is a "wafc_competitor", read with predict(),
## beta(u), g(grid) and blocks, as every competitor is.

## Number of points of the grid of the statistic.
wafc_gthr_K <- 16384L

#' The grid of the block statistic
#'
#' The midpoints \eqn{v_k = (k - 1/2)/K} on the scale of the design of
#' the WAFC, carried back to the scale of each modulating covariate by the
#' location and the scale of \code{\link{wafc_rescale}} with
#' \code{eps = 0} on the training sample.
#'
#' @param u The modulating covariates of the training sample.
#' @param K The number of points.
#' @return A \eqn{K \times q} matrix, in the scale of \code{u}.
#' @keywords internal
wafc_gthr_grid <- function(u, K = wafc_gthr_K) {
  u <- wafc_as_matrix(u, "u")
  rs <- wafc_rescale(u, eps = 0)
  v <- (seq_len(K) - 0.5) / K
  out <- vapply(seq_len(ncol(u)),
                function(m) rs[["location"]][m] + rs[["scale"]][m] * v,
                numeric(K))
  out <- matrix(out, K, ncol(u))
  colnames(out) <- colnames(u)
  out
}

## The statistic N and the grid means gbar of a fit, both p by q.
wafc_gthr_stat <- function(fit, ugrid) {
  g <- fit[["g"]](ugrid)
  p <- nrow(g)
  q <- ncol(g)
  N <- matrix(0, p, q, dimnames = dimnames(g))
  gbar <- N
  for (l in seq_len(p)) {
    for (m in seq_len(q)) {
      v <- g[[l, m]]
      gbar[l, m] <- mean(v)
      N[l, m] <- sqrt(mean((v - gbar[l, m])^2))
    }
  }
  list(N = N, gbar = gbar)
}

## The cross-validated error at every candidate of t, as wafc_thr_cv() of
## wafc/R/threshold.R computes it, with the generic statistic and the
## generic removal of a block. On the rows a fold leaves out, removing the
## block (l, m) subtracts x_l (g_lm(u_m) - gbar_lm) from the prediction of
## the fold fit.
wafc_gthr_cv <- function(fits, stats, foldid, x, u, y) {
  K <- length(fits)
  brk <- sort(unique(c(0, unlist(lapply(stats, function(s) as.numeric(s[["N"]]))))))
  fold_err <- matrix(NA_real_, K, length(brk))
  for (k in seq_len(K)) {
    out <- which(foldid == k)
    f <- fits[[k]]
    xo <- x[out, , drop = FALSE]
    uo <- u[out, , drop = FALSE]
    eta <- as.numeric(stats::predict(f, xo, uo))
    G <- f[["g"]](uo)
    p <- nrow(G)
    q <- ncol(G)
    gb <- stats[[k]][["gbar"]]
    ## one column per block, in the order of as.vector() of a p by q matrix
    C <- matrix(0, length(out), p * q)
    for (m in seq_len(q)) {
      for (l in seq_len(p)) {
        C[, l + p * (m - 1L)] <- xo[, l] * (G[[l, m]] - gb[l, m])
      }
    }
    nk <- as.numeric(stats[[k]][["N"]])
    lev <- sort(unique(c(0, nk)))
    which_lev <- findInterval(brk, lev)
    e <- vapply(lev, function(tt) {
      drop <- nk <= tt
      r <- y[out] - eta
      if (any(drop)) r <- r + rowSums(C[, drop, drop = FALSE])
      mean(r^2)
    }, 0)
    fold_err[k, ] <- e[which_lev]
  }
  data.frame(lower = brk, upper = c(brk[-1L], Inf),
             error = colMeans(fold_err),
             se = apply(fold_err, 2L, stats::sd) / sqrt(K))
}

## The fit with the blocks not kept removed as centred components, as a
## "wafc_competitor".
wafc_gthr_object <- function(fit, kept, gbar, x, u) {
  p <- nrow(kept)
  q <- ncol(kept)
  cc <- fit[["cc"]] + rowSums(gbar * !kept)
  a0 <- if (is.null(fit[["intercept"]])) 0 else fit[["intercept"]]
  g_of <- function(newu) {
    g <- fit[["g"]](newu)
    for (l in seq_len(p)) {
      for (m in seq_len(q)) {
        if (!kept[l, m]) g[[l, m]] <- numeric(length(g[[l, m]]))
      }
    }
    g
  }
  beta_fun <- function(newu) {
    g <- g_of(newu)
    nr <- length(g[[1L, 1L]])
    out <- matrix(rep(cc, each = nr), nr, p,
                  dimnames = list(NULL, names(cc)))
    for (l in seq_len(p)) {
      for (m in seq_len(q)) out[, l] <- out[, l] + g[[l, m]]
    }
    out
  }
  out <- list(cc = cc, beta = beta_fun, g = g_of, blocks = kept,
              fitted = as.numeric(a0 + rowSums(x * beta_fun(u))),
              intercept = a0, xnames = rownames(kept),
              unames = colnames(kept), n = nrow(x), p = p, q = q)
  class(out) <- c("wafc_gthreshold", "wafc_competitor")
  out
}

## The whole-sample fit and the refit of a fold, for each kind of object.
## Each returns a list with `whole` (a "wafc_competitor"-like object with
## cc, g, beta, intercept, p and q) and `fold_fit(rows)`, which returns one
## of the same kind fitted on the rows.
wafc_gthr_base <- function(object, x, u, y, foldid) {
  if (inherits(object, "cv.wafc")) return(wafc_gthr_base_wafc(object))
  if (!inherits(object, "wafc_competitor")) {
    stop("'object' must be a \"cv.wafc\" fit or a \"wafc_competitor\".",
         call. = FALSE)
  }
  switch(object[["method"]],
         gam = wafc_gthr_base_gam(object, x, u, y),
         bsgl = wafc_gthr_base_bsgl(object, x, u, y),
         klopp = wafc_gthr_base_klopp(object, y, foldid),
         stop("no generic threshold for method \"", object[["method"]],
              "\".", call. = FALSE))
}

## A fit on the wavelet design given by its engine coefficients, read as a
## competitor; wafc_thr_object() folds the intercept into the constant
## covariate.
wafc_gthr_wavelet_fit <- function(a0, b, des) {
  all_kept <- matrix(TRUE, des[["p"]], des[["q"]])
  f <- wafc_thr_object(a0, b, des, all_kept)
  f[["p"]] <- des[["p"]]
  f[["q"]] <- des[["q"]]
  f
}

wafc_gthr_base_wafc <- function(object) {
  base <- wafc_thr_base(object)
  des <- base[["design"]]
  list(whole = wafc_gthr_wavelet_fit(base[["a0"]], base[["b"]], des),
       fold_fit = NULL, wafc = object, design = des,
       a0 = base[["a0"]], b = base[["b"]])
}

wafc_gthr_base_klopp <- function(object, y, foldid) {
  base <- wafc_thr_base_klopp(object, y, foldid)
  des <- base[["design"]]
  ff <- base[["fold_fit"]]
  list(whole = wafc_gthr_wavelet_fit(base[["a0"]], base[["b"]], des),
       fold_fit = function(rows) {
         v <- ff(rows)
         wafc_gthr_wavelet_fit(v[["a0"]], v[["b"]], des)
       }, design = des, a0 = base[["a0"]], b = base[["b"]])
}

## A fit of mgcv with one smooth s(u_m, by = x_l) per block and the p level
## terms, read as wafc_fit_gam() reads its fit.
wafc_gthr_gam_fit <- function(fit, xn, un, n) {
  p <- length(xn)
  q <- length(un)
  cc <- as.numeric(stats::coef(fit)[xn])
  names(cc) <- xn
  g_of <- function(newu) {
    newu <- wafc_as_matrix(newu, "newu")
    nd <- wafc_frame(matrix(1, nrow(newu), p), newu, xn, un)
    tm <- stats::predict(fit, newdata = nd, type = "terms")
    g <- vector("list", p * q)
    dim(g) <- c(p, q)
    b <- 0L
    for (l in seq_len(p)) {
      for (m in seq_len(q)) {
        b <- b + 1L
        g[[l, m]] <- as.numeric(tm[, wafc_gam_term(colnames(tm), b)])
      }
    }
    dimnames(g) <- list(xn, un)
    g
  }
  beta_fun <- function(newu) {
    g <- g_of(newu)
    nr <- length(g[[1L, 1L]])
    out <- matrix(rep(cc, each = nr), nr, p, dimnames = list(NULL, xn))
    for (l in seq_len(p)) {
      for (m in seq_len(q)) out[, l] <- out[, l] + g[[l, m]]
    }
    out
  }
  out <- list(fit = fit, cc = cc, beta = beta_fun, g = g_of, intercept = 0,
              xnames = xn, unames = un, n = n, p = p, q = q)
  class(out) <- "wafc_competitor"
  out
}

## Whether a fit of mgcv was fitted with select = TRUE: every smooth then
## carries the extra penalty on its null space, two penalties in all.
wafc_gthr_gam_select <- function(fit) {
  all(vapply(fit[["smooth"]], function(s) length(s[["S"]]), 0L) == 2L)
}

## The knots of the fit are read back from its cyclic smooths: the two ends of
## the period, which a fold refit would otherwise take from its own rows;
## mgcv places the interior knots as it did in the whole fit, from the rows
## and those ends. Interior knots given one by one are not recovered.
wafc_gthr_base_gam <- function(object, x, u, y) {
  fit <- object[["fit"]]
  xn <- object[["xnames"]]
  un <- object[["unames"]]
  dat <- wafc_frame(x, u, xn, un)
  dat[["y"]] <- y
  fo <- stats::formula(fit)
  sp <- fit[["sp"]]
  sel <- wafc_gthr_gam_select(fit)
  engine <- object[["extra"]][["engine"]]
  smooth.method <- object[["extra"]][["smooth.method"]]
  knots <- list()
  for (s in fit[["smooth"]]) {
    if (inherits(s, "cyclic.smooth")) knots[[s[["term"]]]] <- range(s[["xp"]])
  }
  fold_fit <- function(rows) {
    d <- dat[rows, , drop = FALSE]
    fi <- if (engine == "bam" && smooth.method == "REML") {
      mgcv::bam(fo, data = d, method = "fREML", discrete = TRUE,
                select = sel, sp = sp, knots = knots)
    } else if (engine == "bam") {
      mgcv::bam(fo, data = d, method = smooth.method, select = sel, sp = sp,
                knots = knots)
    } else {
      mgcv::gam(fo, data = d, method = smooth.method, select = sel, sp = sp,
                knots = knots)
    }
    wafc_gthr_gam_fit(fi, xn, un, length(rows))
  }
  list(whole = object, fold_fit = fold_fit, select = sel)
}

## A fit on the B-spline sieve of wafc_fit_bsgl() given by the coefficients
## of grpreg (intercept first), read as wafc_fit_bsgl() reads its fit.
wafc_gthr_bsgl_fit <- function(a0, b, sp, d, x, u, xn, un) {
  p <- length(xn)
  q <- length(un)
  cc <- b[seq_len(p)]
  names(cc) <- xn
  const <- which(vapply(seq_len(p), function(l) diff(range(x[, l])) == 0, TRUE))
  if (length(const) == 1L) {
    cc[const] <- cc[const] + a0 / x[1L, const]
    a0 <- 0
  }
  idx <- function(l, m) p + (d - 1L) * ((l - 1L) * q + m - 1L) + seq_len(d - 1L)
  nz <- matrix(FALSE, p, q, dimnames = list(xn, un))
  for (l in seq_len(p)) {
    for (m in seq_len(q)) nz[l, m] <- any(b[idx(l, m)] != 0)
  }
  g_of <- function(newu) {
    newu <- wafc_as_matrix(newu, "newu")
    B <- lapply(seq_len(q), function(m) wafc_bs_eval(newu[, m], sp, m))
    g <- vector("list", p * q)
    dim(g) <- c(p, q)
    for (l in seq_len(p)) {
      for (m in seq_len(q)) g[[l, m]] <- as.numeric(B[[m]] %*% b[idx(l, m)])
    }
    dimnames(g) <- list(xn, un)
    g
  }
  beta_fun <- function(newu) {
    g <- g_of(newu)
    nr <- length(g[[1L, 1L]])
    out <- matrix(rep(cc, each = nr), nr, p, dimnames = list(NULL, xn))
    for (l in seq_len(p)) {
      for (m in seq_len(q)) out[, l] <- out[, l] + g[[l, m]]
    }
    out
  }
  out <- list(cc = cc, beta = beta_fun, g = g_of, blocks = nz,
              intercept = a0, xnames = xn, unames = un, n = nrow(x),
              p = p, q = q, coef = c(a0, b))
  out[["fitted"]] <- as.numeric(a0 + rowSums(x * beta_fun(u)))
  class(out) <- "wafc_competitor"
  out
}

wafc_gthr_base_bsgl <- function(object, x, u, y) {
  xn <- object[["xnames"]]
  un <- object[["unames"]]
  p <- length(xn)
  q <- length(un)
  d <- object[["extra"]][["df"]]
  sp <- wafc_bs_spec(u, d, un)
  Z <- wafc_bs_design(x, u, sp)
  grp <- c(rep(0L, p), rep(seq_len(p * q), each = d - 1L))
  cvo <- object[["fit"]]
  s <- cvo[["lambda.min"]]
  path <- cvo[["lambda"]][seq_len(cvo[["min"]])]
  pen <- cvo[["fit"]][["penalty"]]
  fold_fit <- function(rows) {
    fi <- grpreg::grpreg(Z[rows, , drop = FALSE], y[rows], group = grp,
                         penalty = pen, lambda = path)
    k <- which.min(abs(fi[["lambda"]] - s))
    v <- as.numeric(fi[["beta"]][, k])
    wafc_gthr_bsgl_fit(v[1L], v[-1L], sp, d, x[rows, , drop = FALSE],
                       u[rows, , drop = FALSE], xn, un)
  }
  list(whole = object, fold_fit = fold_fit, spec = sp, Z = Z, group = grp)
}

#' Prepare the generic threshold of a fit
#'
#' Refits the folds of a fit at the tuning the whole sample chose, computes
#' the block statistic \eqn{N_{\ell m}} of the whole fit and of every fold
#' fit on the grid of \code{wafc_gthr_grid()}, and scores every candidate
#' of the threshold by cross-validation. The rules are then applied by
#' \code{\link{wafc_threshold_generic}}, so that \code{"cv"} and
#' \code{"cv1se"} share one preparation.
#'
#' @param object A \code{"cv.wafc"} fit (before any threshold), or a
#'   \code{"wafc_competitor"} of method \code{"gam"}, \code{"bsgl"} or
#'   \code{"klopp"}.
#' @param x,u,y The training sample the object was fitted on.
#' @param foldid The folds of the fit.
#' @param fold.fits For a \code{"cv.wafc"} object, the result of
#'   \code{\link{wafc_threshold_folds}} on it, when already computed.
#' @param K The number of points of the grid of the statistic.
#'
#' @return A list of class \code{"wafc_gthr_prep"} with the whole fit, the
#'   fold fits, the statistics \code{N} and grid means \code{gbar} of the
#'   whole fit (\eqn{p \times q}) and of each fold, the data frame
#'   \code{candidates} (\code{lower}, \code{upper}, \code{error},
#'   \code{se}), and the seconds \code{time}.
#'
#' @examples
#' d <- simulate_wafc(250, p = 3, q = 2, scenario = "smooth", seed = 1)
#' f <- rep_len(1:5, 250)
#' cv <- cv.wafc(d$x, d$u, d$y, J = 2:4, foldid = f, threshold = "none")
#' pr <- wafc_gthr_prepare(cv, d$x, d$u, d$y, f)
#' wafc_threshold_generic(pr, "cv1se")$blocks
#'
#' @export
wafc_gthr_prepare <- function(object, x, u, y, foldid, fold.fits = NULL,
                              K = wafc_gthr_K) {
  t0 <- proc.time()[["elapsed"]]
  x <- wafc_as_matrix(x, "x")
  u <- wafc_as_matrix(u, "u")
  y <- wafc_check_y(y, nrow(x))
  foldid <- wafc_foldid(foldid, nrow(x), 10L)
  base <- wafc_gthr_base(object, x, u, y, foldid)
  if (inherits(object, "cv.wafc")) {
    if (is.null(fold.fits)) fold.fits <- wafc_threshold_folds(object)
    if (!identical(as.integer(fold.fits[["foldid"]]), as.integer(foldid))) {
      stop("the folds of 'fold.fits' are not 'foldid'.", call. = FALSE)
    }
    des <- base[["design"]]
    fits <- lapply(fold.fits[["fits"]], function(v) {
      wafc_gthr_wavelet_fit(v[["a0"]], v[["b"]], des)
    })
  } else {
    fits <- lapply(seq_len(max(foldid)),
                   function(k) base[["fold_fit"]](which(foldid != k)))
  }
  ugrid <- wafc_gthr_grid(u, K)
  st <- wafc_gthr_stat(base[["whole"]], ugrid)
  fst <- lapply(fits, wafc_gthr_stat, ugrid = ugrid)
  cand <- wafc_gthr_cv(fits, fst, foldid, x, u, y)
  out <- list(whole = base[["whole"]], base = base, fits = fits,
              N = st[["N"]], gbar = st[["gbar"]], fold.stats = fst,
              candidates = cand, foldid = foldid, x = x, u = u, K = K,
              time = proc.time()[["elapsed"]] - t0)
  class(out) <- "wafc_gthr_prep"
  out
}

#' The generic threshold on the blocks of any fit
#'
#' Applies the rule \code{"cv"} or \code{"cv1se"} of
#' \code{\link{wafc_threshold}} to the block statistic
#' \eqn{N_{\ell m}} of \file{wafc/R/threshold-competitors.R}, and removes
#' every block whose statistic is not above the threshold chosen, as a
#' centred component whose mean stays in the level.
#'
#' @param prep The result of \code{\link{wafc_gthr_prepare}}.
#' @param rule \code{"cv1se"} or \code{"cv"}.
#'
#' @return An object of class \code{c("wafc_gthreshold",
#'   "wafc_competitor")}, read with \code{predict()}, \code{beta(u)},
#'   \code{g(grid)} and \code{blocks} (the blocks kept). Its \code{extra}
#'   has the threshold \code{t}, the \code{rule}, the matrices \code{norm}
#'   (the statistic \eqn{N}), \code{gbar} and \code{kept}, and the
#'   \code{candidates}; \code{time} is the seconds of the rule alone.
#'
#' @export
wafc_threshold_generic <- function(prep, rule = c("cv1se", "cv")) {
  t0 <- proc.time()[["elapsed"]]
  rule <- match.arg(rule)
  cand <- prep[["candidates"]]
  nrm <- prep[["N"]]
  t <- wafc_thr_pick(cand, max(c(nrm, cand[["lower"]])),
                     one.se = rule == "cv1se")
  kept <- nrm > t
  out <- wafc_gthr_object(prep[["whole"]], kept, prep[["gbar"]],
                          prep[["x"]], prep[["u"]])
  out[["method"]] <- paste0(wafc_gthr_method(prep[["whole"]]), ".", rule)
  out[["extra"]] <- list(t = t, rule = rule, norm = nrm,
                         gbar = prep[["gbar"]], kept = kept,
                         candidates = cand)
  out[["time"]] <- proc.time()[["elapsed"]] - t0
  out
}

## The name of the method a whole fit comes from.
wafc_gthr_method <- function(f) {
  m <- f[["method"]]
  if (is.null(m)) "wafc" else m
}

#' Group MCP on the B-spline sieve
#'
#' The sieve of \code{\link{wafc_fit_bsgl}} at one dimension \code{df},
#' with the group MCP of \pkg{grpreg} (\code{penalty = "grMCP"}), one group
#' per block \eqn{(\ell, m)} and the level terms unpenalized, and the
#' penalty level chosen by BIC on the path (\code{grpreg::select()}). The
#' MCP is nearly unbiased for large groups, so its structure, the groups
#' with a nonzero coefficient, is read without a threshold.
#'
#' @param x,u,y The data.
#' @param df The number of B-spline functions per block, typically the one
#'   \code{\link{wafc_fit_bsgl}} chose.
#' @param ... Passed to \code{\link[grpreg]{grpreg}}.
#'
#' @return An object of class \code{"wafc_competitor"} whose \code{extra}
#'   has \code{df}, \code{lambda} and \code{nzero} (the nonzero
#'   coefficients of the blocks).
#'
#' @examples
#' d <- simulate_wafc(250, p = 3, q = 2, scenario = "smooth", seed = 1)
#' wafc_fit_bsgl_mcp(d$x, d$u, d$y, df = 8)$blocks
#'
#' @export
wafc_fit_bsgl_mcp <- function(x, u, y, df, ...) {
  if (!requireNamespace("grpreg", quietly = TRUE)) {
    stop("wafc_fit_bsgl_mcp() needs the package 'grpreg'.", call. = FALSE)
  }
  t0 <- proc.time()[["elapsed"]]
  x <- wafc_as_matrix(x, "x")
  u <- wafc_as_matrix(u, "u")
  y <- wafc_check_y(y, nrow(x))
  p <- ncol(x)
  q <- ncol(u)
  xn <- wafc_names(x, p, "x")
  un <- wafc_names(u, q, "u")
  d <- as.integer(df)
  if (length(d) != 1L || d < 3L) stop("'df' must be one value of at least 3.",
                                      call. = FALSE)
  sp <- wafc_bs_spec(u, d, un)
  Z <- wafc_bs_design(x, u, sp)
  grp <- c(rep(0L, p), rep(seq_len(p * q), each = d - 1L))
  fit <- grpreg::grpreg(Z, y, group = grp, penalty = "grMCP", ...)
  sel <- grpreg::select(fit, criterion = "BIC")
  v <- as.numeric(sel[["beta"]])
  out <- wafc_gthr_bsgl_fit(v[1L], v[-1L], sp, d, x, u, xn, un)
  out[["fit"]] <- fit
  out[["method"]] <- "bsgl.mcp"
  out[["extra"]] <- list(df = d, lambda = sel[["lambda"]],
                         nzero = sum(v[-seq_len(1L + p)] != 0))
  out[["time"]] <- proc.time()[["elapsed"]] - t0
  out
}
