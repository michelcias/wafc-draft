## wafc/R/design.R -- rescaling of the modulating covariates and the design
## matrix of the WAFC model (step E2.1).
##
## The design is the one of wall() in WaveBased with every block multiplied
## by a linear covariate: wall() is read, not copied, and the functions here
## are written from scratch with their own names (docs/instrucoes.md,
## section 6). The blocks by covariate, the rescaling to [eps, 1 - eps] and
## the discarding of the constant scaling function follow .wall_design(),
## .wall_rescale_pars() and .wall_penalty() of WaveBased/R/wall.R.
##
## Column order is frozen by decision D12 (docs/ESTADO.md): first the p
## unpenalized columns X_1, ..., X_p, then the blocks (l, m) in
## lexicographic order, and inside each block the wavelets by increasing j
## and, within a level, by increasing k. The constant scaling function
## phi_{00} of each block is discarded, which is what imposes the
## identifiability constraint at the level of the basis (Lemma 1 of
## derivations/01-identificabilidade.md).
##
## Since step E3.4 the level of each modulating covariate is capped by the
## number of distinct points at which its basis is evaluated (decision D57,
## lesson 3 of step E6.1b): a block of 2^J - 1 wavelet columns next to the
## level column X_l spans at most as many functions of U_m as U_m has
## distinct points, so with the hour of the day (24 values) any J above 4
## leaves directions of the block that no observation sees, and the norm
## the threshold reads depends on how the engine resolves them.

#' Rescale modulating covariates to the unit interval
#'
#' Maps each column of \code{u} linearly onto \eqn{[\epsilon, 1-\epsilon]},
#' the transformation used before evaluating the wavelet basis. The
#' periodized basis carries an artifact on the boundary strip, and
#' \eqn{\epsilon > 0} keeps the data away from it. The margin has a
#' declared role (decision D23): it periodizes the basis on an interval
#' strictly larger than the support of the data, which is what allows the
#' functional coefficient to be replaced by an extension that emends into
#' \eqn{0 \equiv 1}, so \eqn{\epsilon} is a fixed feature of the target
#' and not a function of the resolution level \eqn{J}. The default of
#' \code{\link{wafc_design}} is nevertheless \eqn{\epsilon = 0} (decision
#' D35): the margin is a finite-sample device that step E2.4 measured as
#' not paying (decision D26 keeps the theory at \eqn{\epsilon = 0}).
#'
#' @param u Matrix (or data frame, or vector) of modulating covariates, with
#'   \eqn{n} rows and \eqn{q} columns.
#' @param eps Numeric in \eqn{[0, 0.5)}, of length 1 or \eqn{q}: the target
#'   image is \eqn{[\epsilon, 1-\epsilon]}.
#' @param location,scale Optional numeric vectors of length \eqn{q} giving
#'   the transformation \eqn{(u_m - location_m)/scale_m} directly. When
#'   \code{NULL} (the default) they are computed from the column ranges of
#'   \code{u}, so that the image is exactly \eqn{[\epsilon, 1-\epsilon]}.
#' @param clip Logical. If \code{TRUE}, the rescaled values are truncated to
#'   \eqn{[\epsilon, 1-\epsilon]}. Used when \code{location} and \code{scale}
#'   come from a previous sample and new observations may fall outside its
#'   range.
#'
#' @return A list with the rescaled matrix \code{u} and the components
#'   \code{location}, \code{scale} and \code{eps} that define the
#'   transformation.
#'
#' @examples
#' r <- wafc_rescale(matrix(rnorm(20), 10, 2), eps = 0.05)
#' range(r$u)
#'
#' @export
wafc_rescale <- function(u, eps = 0, location = NULL, scale = NULL,
                         clip = FALSE) {
  u <- wafc_as_matrix(u, "u")
  q <- ncol(u)
  eps <- wafc_recycle(eps, q, "eps")
  if (any(!is.finite(eps)) || any(eps < 0) || any(eps >= 0.5)) {
    stop("'eps' must belong to [0, 0.5).", call. = FALSE)
  }
  if (is.null(location) || is.null(scale)) {
    location <- numeric(q)
    scale <- numeric(q)
    for (m in seq_len(q)) {
      rg <- range(u[, m])
      if (!all(is.finite(rg))) {
        stop("Column ", m, " of 'u' has non-finite values.", call. = FALSE)
      }
      if (rg[1L] == rg[2L]) {
        stop("Column ", m, " of 'u' is constant and cannot be rescaled.",
             call. = FALSE)
      }
      ## image [eps, 1 - eps]: widen the observed range by a on each side,
      ## with a/(2a + range) = eps.
      a <- eps[m] * diff(rg) / (1 - 2 * eps[m])
      location[m] <- rg[1L] - a
      scale[m] <- 2 * a + diff(rg)
    }
  } else {
    location <- wafc_recycle(location, q, "location")
    scale <- wafc_recycle(scale, q, "scale")
    if (any(!is.finite(scale)) || any(scale <= 0)) {
      stop("'scale' must be positive and finite.", call. = FALSE)
    }
  }
  for (m in seq_len(q)) {
    u[, m] <- (u[, m] - location[m]) / scale[m]
  }
  if (clip) {
    for (m in seq_len(q)) {
      u[, m] <- pmin(pmax(u[, m], eps[m]), 1 - eps[m])
    }
  }
  list(u = u, location = location, scale = scale, eps = eps)
}

#' Design matrix of the WAFC model
#'
#' Builds the matrix \eqn{Z} whose rows are
#' \eqn{(X_{i1}, \ldots, X_{ip}, X_{i\ell}\psi_{jk}(U_{im}))}, that is, the
#' additive wavelet expansion of every functional coefficient multiplied by
#' its linear covariate, together with the penalty factors that leave the
#' \eqn{p} level terms \eqn{c_\ell} unpenalized.
#'
#' The wavelet basis of each modulating covariate is evaluated once by
#' \code{WaveBased::wbasis} and reused by the \eqn{p} blocks that share it.
#' With the default periodized basis and \code{j0 = 0} the single scaling
#' function \eqn{\phi_{00}} is constant equal to one, so its column would
#' repeat the unpenalized column \eqn{X_\ell} in every block and make the
#' Gram matrix singular with nullity \eqn{pq}: it is discarded, which
#' imposes \eqn{\int_0^1 g_{\ell m} = 0} at the level of the basis. See
#' Lemma 1 of \file{derivations/01-identificabilidade.md}.
#'
#' @param x Matrix (or data frame, or vector) of linear covariates, with
#'   \eqn{n} rows and \eqn{p} columns. A constant column (the usual
#'   \eqn{X_1 \equiv 1}) is allowed and is the way to obtain an additive
#'   intercept.
#' @param u Matrix (or data frame, or vector) of modulating covariates, with
#'   \eqn{n} rows and \eqn{q} columns.
#' @param J Resolution level of the sieve: a single integer used for every
#'   modulating covariate, or one entry per covariate. It must satisfy
#'   \code{J > j0}. With \code{cap.J = TRUE} (the default) it is the level
#'   asked for, and the level of each covariate is lowered to what its
#'   distinct values identify.
#' @param j0 Coarsest resolution level of the basis. Default \code{0}, the
#'   case in which the periodized basis discards a single constant column
#'   per block.
#' @param family,filter.size,prec.wavelet,wavelet.filter The wavelet basis,
#'   as in \code{\link[WaveBased]{wbasis}}. The default is the Daublet with
#'   filter size 8 (four vanishing moments), which is the basis used in the
#'   numerical checks of \file{derivations/check/}.
#' @param boundary Boundary treatment of the basis: \code{"periodic"} (the
#'   default, the periodized basis) or \code{"interval"}, the
#'   boundary-corrected basis of Cohen, Daubechies and Vial (1993) of
#'   \code{WaveBased} 2.10-1 (step E9.2a). The interval basis is built at
#'   the coarsest level \eqn{j_0^{\rm int}} that \code{WaveBased::wbasis}
#'   accepts for the filter (found by calling it: 4 for the Daublet of
#'   size 8), so \code{J} must exceed it. Its \eqn{2^{j_0^{\rm int}}}
#'   scaling functions span the constant without having it as a column, and
#'   they are rotated as in equation (bloco) of
#'   \file{derivations/07-rota-intervalo.tex} (section 5 of
#'   \file{01-identificabilidade.md}): with \eqn{\mu} their integrals and
#'   \eqn{Q} an orthonormal basis of \eqn{\mu^\perp}, the block has the
#'   \eqn{2^{j_0^{\rm int}} - 1} columns \eqn{X_\ell \Phi(U_m)^\top Q},
#'   orthonormal in \eqn{L_2[0,1]} and of integral zero, unpenalized, and
#'   the \eqn{2^J - 2^{j_0^{\rm int}}} wavelets, penalized: \eqn{2^J - 1}
#'   columns, as in the periodic case. Only the Daublets and the Symmlets
#'   are supported, and the evaluation is always exact (a wavelet table is
#'   ignored).
#' @param poly Degree \eqn{d \ge 0} of the polynomial term of each block
#'   (step E9.2a). With \eqn{d > 0}, the block \eqn{(\ell, m)} gains the
#'   columns \eqn{X_\ell P_k(U_m)}, \eqn{k = 1, \dots, d}, where \eqn{P_k}
#'   is the shifted Legendre polynomial of degree \eqn{k}, orthonormal in
#'   \eqn{L_2[0,1]} and of integral zero, so that the block spans
#'   \eqn{u, \dots, u^d} modulo the constant and the identifiability
#'   constraint \eqn{\int_0^1 g_{\ell m} = 0} still holds. They are not
#'   penalized; they belong to the block, so the threshold that sets a block
#'   to zero sets them too, and the component \eqn{\hat g_{\ell m}} sums
#'   them. The default \code{0} is the design without them. Only with
#'   \code{boundary = "periodic"}: the interval basis already reproduces the
#'   polynomials of degree below \eqn{L/2}.
#'
#'   When to use it: a periodized wavelet sees \eqn{[0,1]} as a circle, so a
#'   component that trends, or whose values at the two ends of the range of
#'   \eqn{U_m} differ, has a jump where 1 joins 0, and the wavelet
#'   coefficients pay for it at every level. The polynomial term takes the
#'   trend out of the wavelet part, which is then left with a function whose
#'   ends nearly agree (see the supplement). In the gate G2 of the
#'   simulation study (decision D124), the ratio of the error with
#'   \code{poly = 2} to that of \code{mgcv::gam} with REML was 1.09 and
#'   1.14 (\eqn{n = 500} and 1000) in the cell with monotone trends, within
#'   the ratio the WAFC has on smooth periodic components plus 0.05, and
#'   0.95 and 0.94 in the cell with trends added to inhomogeneous
#'   components, while on periodic components the term cost up to 6\% of
#'   the error of the default. The default stays \code{0} for that reason; \code{poly = 2}
#'   is the choice when the components are expected to trend.
#'
#'   With \eqn{d > 0} the penalty never sets a block to zero, since its
#'   polynomial columns are not penalized: the selection of the structure is
#'   then made by the threshold of \code{\link{wafc_threshold}} (the default
#'   of \code{\link{cv.wafc}}), which reads the norm of all the coefficients
#'   of the block, the polynomial ones included, and sets the whole block to
#'   zero.
#' @param rescale Logical. If \code{TRUE} (default), each modulating
#'   covariate is mapped to \eqn{[\epsilon, 1-\epsilon]} by
#'   \code{\link{wafc_rescale}} before the basis is evaluated, and the
#'   transformation is stored in the returned object. If \code{FALSE}, the
#'   modulating covariates are assumed to lie in \eqn{[0,1]}.
#' @param eps Value in \eqn{[0, 0.5)} used by the rescaling, of length 1 or
#'   \eqn{q}. The default does not depend on \eqn{J} (decision D23), and it
#'   is \eqn{0} in both bases (decision D35): with the interval basis there
#'   is no periodization to keep the data away from, and with the periodized
#'   one step E2.4 measured \eqn{\epsilon = 0} beating every margin in the
#'   smooth scenario (\eqn{0.05} cost 12\% to 15\%) and losing at most
#'   2.4\% in the inhomogeneous one, and it is the only value at which
#'   \eqn{\lambda_{\min}(G_\epsilon) = 1}, that is, at which the design
#'   condition of E1.4 holds with the constant the theory uses. A positive
#'   margin is still available by this argument. The rule \eqn{1.9^{-J}}
#'   of \code{WaveBased::wall}, used before step E2.1b, tied the margin to
#'   the finest scale: it made every candidate of \code{\link{cv.wafc}}
#'   estimate a slightly different target, and it is not admissible at
#'   \eqn{J = 1}.
#' @param use.table Whether the basis is evaluated by table lookup, which is
#'   faster than the exact Daubechies-Lagarias algorithm on large samples:
#'   one of \code{"auto"} (default), \code{"always"} or \code{"never"}. See
#'   \code{\link[WaveBased]{wtable}}.
#' @param wavelet.table An optional table built by
#'   \code{\link[WaveBased]{wtable}}, which overrides \code{use.table}.
#' @param sparse Whether the design is stored in the sparse format of the
#'   \pkg{Matrix} package: one of \code{"auto"} (default), \code{"always"}
#'   or \code{"never"}. The unpenalized columns are dense by nature and the
#'   rule looks only at the wavelet part.
#' @param spec An object returned by a previous call, typically the design
#'   of the training sample. When supplied, every argument describing the
#'   basis and the rescaling is taken from it, and the rescaled modulating
#'   covariates are truncated to the interval used there, so that the two
#'   designs have the same columns in the same order. The levels are the
#'   ones of \code{spec}, capped or not, whatever the new data.
#' @param cap.J Logical. If \code{TRUE} (the default, step E3.4), the level
#'   of the modulating covariate \eqn{U_m} is
#'   \eqn{J_m = \min(J, \lfloor\log_2 d_m\rfloor)}, where \eqn{d_m} is the
#'   number of distinct points at which its basis is evaluated. A block has
#'   \eqn{2^{J} - 1} wavelet columns and sits next to the level column
#'   \eqn{X_\ell}, and the \eqn{2^J} functions together can be told apart
#'   on the sample only if \eqn{U_m} has at least \eqn{2^J} distinct points:
#'   above that, the block has directions that no observation sees, the
#'   coefficients along them are fixed by the engine and not by the data,
#'   and the norm \eqn{\hat\nu_{\ell m}} that \code{\link{wafc_threshold}}
#'   reads depends on them. The count is taken on the rescaled covariate
#'   and on the circle, because the periodized basis takes the same values
#'   at 0 and at 1: with \code{eps = 0}, the default, the smallest and the
#'   largest value of \eqn{U_m} are one point, and \eqn{d_m} is the number
#'   of distinct values minus one (the hour of the day, with 24 values,
#'   has \eqn{d_m = 23} and \eqn{J_m = 4}; a covariate with 16 values has
#'   \eqn{d_m = 15} and \eqn{J_m = 3}, where 16 would leave one direction
#'   without data). A continuous covariate has \eqn{d_m = n - 1}, and the
#'   cap changes nothing as long as \eqn{2^J < n}. It is the rule
#'   \code{\link{wafc_k_matched}} applies to the dimension of a spline.
#'   \code{FALSE} builds every block at \eqn{J}, as before step E3.4. The
#'   count is necessary for the block to be identified, not sufficient: the
#'   distinct points still have to be spread over the supports of the
#'   wavelets of level \eqn{J_m - 1}, which equally spaced values are.
#'
#' @return An object of class \code{"wafc_design"}: a list with the design
#'   matrix \code{Z} (dense or sparse, \eqn{n \times (p + pqN_J)}), the
#'   vector \code{penalty.factor} (zero on the \eqn{p} first columns, one on
#'   the wavelet columns), the column indices \code{unpenalized} and
#'   \code{blocks} (one entry per pair \eqn{(\ell, m)}, in the order of
#'   D12), the indices \code{constant} of the linear covariates that do not
#'   vary (whose level is carried by the intercept of \pkg{glmnet}, which
#'   drops constant columns from the fit), the basis and rescaling
#'   specification, and the dimensions
#'   \code{n}, \code{p}, \code{q}, \code{NJ} and \code{nvars}. The levels
#'   are \code{J}, one per modulating covariate, the ones the basis is
#'   built at (\eqn{J_m}, after the cap), \code{J.requested}, the
#'   \code{J} asked for, recycled to one per covariate, \code{ndistinct},
#'   the \eqn{d_m} of \code{cap.J}, and \code{cap.J} itself.
#'
#' @examples
#' n <- 200
#' x <- cbind(1, rnorm(n))
#' u <- matrix(runif(2 * n), n, 2)
#' d <- wafc_design(x, u, J = 3)
#' dim(d$Z)
#' head(colnames(d$Z))
#' ## the hour of the day identifies a block up to J = 4
#' h <- wafc_design(x, cbind(u[, 1], rep(0:23, length.out = n)), J = 6)
#' h$J
#' h$ndistinct
#'
#' @export
wafc_design <- function(x, u, J, j0 = 0L, family = "Daublets",
                        filter.size = 8L, prec.wavelet = 30L,
                        wavelet.filter = NULL,
                        boundary = c("periodic", "interval"), poly = 0L,
                        rescale = TRUE, eps = NULL,
                        use.table = c("auto", "always", "never"),
                        wavelet.table = NULL,
                        sparse = c("auto", "always", "never"),
                        spec = NULL, cap.J = TRUE) {

  this_call <- wafc_compact_call(match.call(), "wafc_design")
  x <- wafc_as_matrix(x, "x")
  u <- wafc_as_matrix(u, "u")
  n <- nrow(x)
  p <- ncol(x)
  q <- ncol(u)
  if (nrow(u) != n) {
    stop("'x' and 'u' must have the same number of rows (", n, " and ",
         nrow(u), ").", call. = FALSE)
  }
  if (n == 0L) stop("'x' and 'u' must have at least one row.", call. = FALSE)

  if (is.null(spec)) {
    boundary <- match.arg(tolower(boundary[1L]), c("periodic", "interval"))
    use.table <- match.arg(use.table)
    sparse <- match.arg(sparse)
    poly <- wafc_check_poly(poly, boundary, family, filter.size,
                            wavelet.filter)
    if (missing(J)) {
      stop("The resolution level 'J' must be provided.", call. = FALSE)
    }
    j0 <- wafc_check_j0(j0)
    J <- wafc_check_J(J, j0, q)
    j0.basis <- j0
    interval.Q <- NULL
    if (boundary == "interval") {
      if (!is.null(wavelet.filter) ||
          !(family %in% c("Daublets", "Symmlets"))) {
        stop("boundary = \"interval\" supports only family = \"Daublets\" ",
             "or \"Symmlets\" (WaveBased::wbasis).", call. = FALSE)
      }
      j0.basis <- wafc_interval_j0(family, filter.size, prec.wavelet)
      wafc_check_J_interval(J, j0.basis, filter.size, "asked for")
      interval.Q <- wafc_interval_Q(family, filter.size, prec.wavelet,
                                    j0.basis)
    }
    eps <- wafc_eps(eps, q, rescale, boundary)
    if (rescale) {
      rs <- wafc_rescale(u, eps = eps, clip = FALSE)
    } else {
      rs <- list(u = u, location = rep_len(0, q), scale = rep_len(1, q),
                 eps = eps)
      if (min(u) < 0 || max(u) > 1) {
        warning("Some modulating covariates lie outside [0,1] and rescale = FALSE. ",
                "The wavelet basis is only defined on the unit interval.",
                call. = FALSE)
      }
    }
    if (!is.logical(cap.J) || length(cap.J) != 1L || is.na(cap.J)) {
      stop("'cap.J' must be TRUE or FALSE.", call. = FALSE)
    }
    ndist <- wafc_ndistinct(rs[["u"]], boundary)
    J.requested <- J
    if (cap.J) J <- wafc_cap_J(J, j0, ndist, wafc_names(u, q, "u"))
    if (boundary == "interval") {
      wafc_check_J_interval(J, j0.basis, filter.size,
                            "left by the cap of the distinct values")
    }
    ## the interval basis is always evaluated exactly (WaveBased::wbasis
    ## ignores a table there, with a warning per call)
    wtab <- if (boundary == "interval") NULL else
      wafc_table(use.table, wavelet.table, workload = n * q,
                 family = family, filter.size = filter.size,
                 prec.wavelet = prec.wavelet,
                 wavelet.filter = wavelet.filter)
    obj <- list(J = J, J.requested = J.requested, ndistinct = ndist,
                cap.J = cap.J, j0 = j0, boundary = boundary, family = family,
                filter.size = filter.size, prec.wavelet = prec.wavelet,
                wavelet.filter = wavelet.filter, wavelet.table = wtab,
                rescale = rescale, location = rs[["location"]],
                scale = rs[["scale"]], eps = rs[["eps"]],
                xnames = wafc_names(x, p, "x"), unames = wafc_names(u, q, "u"))
    ## the free columns of each block (E9.2a): none in the default design
    obj[["poly"]] <- poly
    obj[["j0.basis"]] <- j0.basis
    obj[["interval.Q"]] <- interval.Q
    obj[["sparse"]] <- wafc_sparse(sparse, obj[["J"]], j0,
                                   wafc_filter_length(family, filter.size,
                                                      wavelet.filter), p,
                                   nfree = wafc_nfree(obj), j0w = j0.basis)
    u_eval <- rs[["u"]]
  } else {
    if (!inherits(spec, "wafc_design")) {
      stop("'spec' must be an object returned by wafc_design().", call. = FALSE)
    }
    if (ncol(u) != length(spec[["J"]])) {
      stop("'u' must have ", length(spec[["J"]]),
           " column(s), as the data used to build 'spec'.", call. = FALSE)
    }
    if (p != spec[["p"]]) {
      stop("'x' must have ", spec[["p"]],
           " column(s), as the data used to build 'spec'.", call. = FALSE)
    }
    obj <- spec[c("J", "j0", "boundary", "family", "filter.size",
                  "prec.wavelet", "wavelet.filter", "wavelet.table",
                  "rescale", "location", "scale", "eps", "xnames", "unames",
                  "sparse")]
    ## the free columns of the training design; a spec built before step
    ## E9.2a has none
    obj[["poly"]] <- if (is.null(spec[["poly"]])) 0L else spec[["poly"]]
    obj[["j0.basis"]] <- if (is.null(spec[["j0.basis"]])) spec[["j0"]] else
      spec[["j0.basis"]]
    obj[["interval.Q"]] <- spec[["interval.Q"]]
    ## the levels of the training sample, capped or not, and the counts
    ## that capped them; a spec built before step E3.4 has no cap
    obj[["J.requested"]] <- wafc_J_requested(spec)
    obj[["ndistinct"]] <- if (is.null(spec[["ndistinct"]]))
      rep_len(NA_integer_, length(spec[["J"]])) else spec[["ndistinct"]]
    obj[["cap.J"]] <- isTRUE(spec[["cap.J"]])
    u_eval <- if (obj[["rescale"]]) {
      wafc_rescale(u, eps = obj[["eps"]], location = obj[["location"]],
                   scale = obj[["scale"]], clip = TRUE)[["u"]]
    } else {
      u
    }
  }

  NJ <- as.integer(2^obj[["J"]] - 2^obj[["j0"]])
  ## columns of a block: the 2^J - 1 of the basis, plus the d of the
  ## polynomial term (E9.2a); the free (unpenalized) ones come first
  nfree <- wafc_nfree(obj)
  width <- as.integer(NJ + obj[["poly"]])

  ## One basis evaluation per modulating covariate, shared by the p blocks
  ## that use it. The constant column phi_{00} is dropped by wafc_wbasis().
  basis <- vector("list", q)
  for (m in seq_len(q)) {
    basis[[m]] <- wafc_wbasis(u_eval[, m], obj, obj[["J"]][m])
  }

  ## Columns in the order of D12: the p unpenalized terms, then the blocks
  ## (l, m) lexicographically, each one X_l times the basis of U_m.
  cols <- vector("list", 1L + p * q)
  cols[[1L]] <- if (obj[["sparse"]]) Matrix::Matrix(x, sparse = TRUE) else x
  colnames(cols[[1L]]) <- obj[["xnames"]]
  blocks <- vector("list", p * q)
  block_names <- character(p * q)
  free <- integer(0L)
  pos <- p
  b <- 0L
  for (l in seq_len(p)) {
    for (m in seq_len(q)) {
      b <- b + 1L
      B <- wafc_scale_rows(basis[[m]], x[, l], obj[["sparse"]])
      colnames(B) <- wafc_colnames(obj[["xnames"]][l], obj[["unames"]][m],
                                   obj[["j0"]], obj[["J"]][m], obj)
      cols[[1L + b]] <- B
      blocks[[b]] <- pos + seq_len(width[m])
      free <- c(free, pos + seq_len(nfree[m]))
      block_names[b] <- paste0(obj[["xnames"]][l], ":", obj[["unames"]][m])
      pos <- pos + width[m]
    }
  }
  names(blocks) <- block_names
  Z <- if (obj[["sparse"]]) Reduce(Matrix::cbind2, cols) else do.call(cbind, cols)

  obj[["Z"]] <- Z
  pf <- c(rep.int(0, p), rep.int(1, sum(width) * p))
  pf[free] <- 0
  obj[["penalty.factor"]] <- pf
  obj[["unpenalized"]] <- seq_len(p)
  ## the free columns of the blocks (the rotated scaling functions of the
  ## interval basis, the polynomial term): unpenalized, but part of their
  ## block, unlike the level terms of 'unpenalized'
  obj[["free"]] <- as.integer(free)
  ## Constant linear covariates, typically X_1 = 1. glmnet drops columns
  ## with zero variance from the fit and lets its own intercept carry them,
  ## so the level c_l of a constant covariate is read from the intercept
  ## and not from the coefficient of the column (the same phenomenon that
  ## E1.4 recorded in wall()). Recorded here for the fitting step.
  obj[["constant"]] <- which(vapply(seq_len(p),
                                    function(l) diff(range(x[, l])) == 0,
                                    TRUE))
  obj[["blocks"]] <- blocks
  obj[["n"]] <- n
  obj[["p"]] <- p
  obj[["q"]] <- q
  obj[["NJ"]] <- NJ
  obj[["width"]] <- width
  obj[["nvars"]] <- ncol(Z)
  obj[["call"]] <- this_call
  class(obj) <- "wafc_design"
  obj
}

## ---------------------------------------------------------------------------
## Internals
## ---------------------------------------------------------------------------

## A call recorded by match.call() in a function reached through do.call()
## holds every argument already evaluated, the data included: cv.wafc()
## builds its designs and fits that way, so a stored call carried a copy of
## x, u, y or the whole design, which doubled the size of a saved object and
## made printing the call deparse the matrices. Arguments that are neither a
## symbol, nor an expression, nor a short constant are replaced by a
## placeholder naming their class, and the function itself, which do.call()
## puts in the call as a closure when it is given one, by its name 'fun'.
## Nothing in wafc/ evaluates a stored call.
wafc_compact_call <- function(cl, fun, max_length = 10L) {
  if (!is.symbol(cl[[1L]]) && !is.call(cl[[1L]])) cl[[1L]] <- as.symbol(fun)
  for (i in seq_along(cl)[-1L]) {
    a <- cl[[i]]
    keep <- is.null(a) || is.symbol(a) || is.call(a) ||
      (is.atomic(a) && length(a) <= max_length)
    if (!keep) cl[[i]] <- as.symbol(paste0("<", class(a)[1L], ">"))
  }
  cl
}

## Coerces to a numeric matrix, keeping the column names when there are any.
wafc_as_matrix <- function(z, what) {
  if (is.data.frame(z)) z <- as.matrix(z)
  if (is.vector(z) && !is.list(z)) z <- matrix(z, ncol = 1L)
  if (!is.matrix(z) || !is.numeric(z)) {
    stop("'", what, "' must be a numeric matrix, data frame or vector.",
         call. = FALSE)
  }
  if (anyNA(z)) stop("'", what, "' must not contain NA.", call. = FALSE)
  z
}

wafc_recycle <- function(v, len, what) {
  if (!is.numeric(v) || length(v) == 0L ||
      (length(v) != 1L && length(v) != len)) {
    stop("'", what, "' must be numeric of length 1 or ", len, ".",
         call. = FALSE)
  }
  rep_len(v, len)
}

wafc_names <- function(z, k, prefix) {
  nm <- colnames(z)
  if (is.null(nm) || any(!nzchar(nm)) || anyDuplicated(nm)) {
    nm <- paste0(prefix, seq_len(k))
  }
  nm
}

wafc_check_j0 <- function(j0) {
  if (length(j0) != 1L || !is.finite(j0) || j0 < 0 || j0 != round(j0)) {
    stop("'j0' must be a single non-negative integer.", call. = FALSE)
  }
  if (j0 != 0L) {
    stop("Only j0 = 0 is implemented in wafc_design(): with the periodized ",
         "basis it is the case in which a single constant scaling function ",
         "is discarded per block (decision D2, Lemma 1 of ",
         "derivations/01-identificabilidade.md).", call. = FALSE)
  }
  as.integer(j0)
}

## Validates the resolution level(s) and recycles them to one per
## modulating covariate.
wafc_check_J <- function(J, j0, q) {
  if (!is.numeric(J) || any(!is.finite(J)) || any(J != round(J))) {
    stop("'J' must contain only integer values.", call. = FALSE)
  }
  if (length(J) != 1L && length(J) != q) {
    stop("'J' must have length 1 or one entry per modulating covariate (",
         q, ").", call. = FALSE)
  }
  if (any(J <= j0)) {
    stop("'J' must be larger than 'j0' (= ", j0, ").", call. = FALSE)
  }
  rep_len(as.integer(J), q)
}

## Number of distinct points at which the basis of each (rescaled)
## modulating covariate is evaluated. The periodized basis is 1-periodic, so
## a point and its translate by one are the same point: with eps = 0 the
## smallest and the largest observation are mapped to 0 and to 1, and the
## basis takes the same row at both (checked on WaveBased::wbasis, exact and
## by table, in step E3.4). The interval basis, when it exists, will not
## identify them.
wafc_ndistinct <- function(u, boundary = "periodic") {
  vapply(seq_len(ncol(u)), function(m) {
    v <- u[, m]
    if (boundary == "periodic") v <- v %% 1
    length(unique(v))
  }, 0L)
}

## The level of each modulating covariate capped by what its distinct
## points identify (step E3.4): a block of 2^J - 1 wavelet columns plus the
## level column X_l asks for 2^J functions of U_m, which d distinct points
## tell apart only when 2^J <= d, so J_m = min(J, floor(log2(d))). The
## level cannot go below j0 + 1, the coarsest block there is; a covariate
## with a single point on the circle (a constant one, which rescale = FALSE
## lets through, or two values with eps = 0) identifies no wavelet column at
## all, and is reported rather than silently kept.
wafc_cap_J <- function(J, j0, ndist, unames) {
  cap <- as.integer(floor(log2(pmax(ndist, 1L))))
  low <- which(cap < j0 + 1L)
  if (length(low) > 0L) {
    warning("The modulating covariate(s) ", paste(unames[low], collapse = ", "),
            " take a single point of the periodized basis (a constant, or ",
            "two values, which eps = 0 maps to 0 and 1, the same point), ",
            "so their blocks are not identified at any level; they are kept ",
            "at J = ", j0 + 1L, ". A positive 'eps' separates two values.",
            call. = FALSE)
    cap[low] <- j0 + 1L
  }
  as.integer(pmin(J, cap))
}

## The level asked for, one per modulating covariate, of a design built
## before step E3.4 too, which has only the levels it was built at.
wafc_J_requested <- function(design) {
  if (is.null(design[["J.requested"]])) design[["J"]] else
    design[["J.requested"]]
}

## Which modulating covariates the cap lowered, to what level and with how
## many distinct points, as text ("u2 at 4 (23 points)"); NULL when it
## lowered none.
wafc_J_cap <- function(design) {
  low <- which(design[["J"]] < wafc_J_requested(design))
  if (length(low) == 0L) return(NULL)
  paste(sprintf("%s at %d (%d points)", design[["unames"]][low],
                design[["J"]][low], design[["ndistinct"]][low]),
        collapse = ", ")
}

## The levels of a design as text, for the titles of the plots: the levels
## asked for, as before step E3.4, and the cap when it lowered some.
wafc_J_text <- function(design, unique = FALSE) {
  Jr <- wafc_J_requested(design)
  out <- paste(if (unique) base::unique(Jr) else Jr, collapse = ", ")
  cap <- wafc_J_cap(design)
  if (is.null(cap)) out else sprintf("%s (capped: %s)", out, cap)
}

## Default margin of the periodized case: zero, by decision D35 (proposal P2
## of step E2.4, ratified on 2026-09-28). The provisional value was 0.05,
## the smallest fixed margin the check of E1.3b measured as buying the full
## approximation rate on the support; but the same margin degenerates the
## restricted Gram matrix (lambda_min(G_eps) down to 10^(-12) at J = 6),
## and the arbitration step E2.4 ran over eps in {0, 2^(-(J+1)), 1.9^(-J),
## 0.02, 0.05, 0.10} and the family a (L - 1) 2^(-J) went to zero: it beat
## every margin in the smooth scenario, where 0.05 cost 12% to 15% and lost
## in 95% to 100% of the replicates, lost at most 2.4% in the inhomogeneous
## one, and is the only value with lambda_min(G_eps) = 1, which is where
## the theory of the manuscript is stated (decision D26). With eps = 0 the
## smallest and the largest observation of each covariate are mapped to 0
## and to 1, the same point of the periodized basis; that is the setting
## E2.4 measured.
wafc_eps_periodic <- 0

## Margin of the rescaling, one entry per modulating covariate. The value
## does not depend on J (decision D23): the margin is what buys the
## extension of g_{lm} to [0,1] that emends into 0 = 1 (E1.3b), a
## populational device, and not a numerical convenience of the finest
## scale. The rule 1.9^(-J) of WaveBased::wall, inherited by E2.1, made
## every candidate of cv.wafc() estimate a slightly different target,
## because the rescaled support moves with J; put the margin at the order
## of one cell of the finest scale, 2^(-J), which is exactly where the
## boundary wavelets of that level lose observations; and was not even
## admissible at J = 1, where it gives 0.526, outside the [0, 0.5) that
## wafc_rescale() requires. The default is zero in both bases (D35); the
## branch on 'boundary' stays so that the two defaults can part again
## without touching the callers.
wafc_eps <- function(eps, q, rescale, boundary = "periodic") {
  if (!rescale) return(rep_len(0, q))
  if (is.null(eps)) {
    return(rep_len(if (boundary == "interval") 0 else wafc_eps_periodic, q))
  }
  eps <- wafc_recycle(eps, q, "eps")
  if (any(!is.finite(eps)) || any(eps < 0) || any(eps >= 0.5)) {
    stop("'eps' must belong to [0, 0.5).", call. = FALSE)
  }
  eps
}

wafc_filter_length <- function(family, filter.size, wavelet.filter) {
  if (is.null(wavelet.filter)) as.integer(filter.size)
  else length(wavelet.filter)
}

## Lookup-table policy, with the rule of .wall_table(): the workload here is
## n * q, because the basis is evaluated once per modulating covariate and
## reused by the p blocks that share it.
wafc_table <- function(use.table, wavelet.table, workload, family,
                       filter.size, prec.wavelet, wavelet.filter) {
  if (!is.null(wavelet.table)) return(wavelet.table)
  L <- wafc_filter_length(family, filter.size, wavelet.filter)
  build <- switch(use.table,
                  always = TRUE,
                  never = FALSE,
                  auto = workload >= 2000 * L)
  if (!build) return(NULL)
  if (is.null(wavelet.filter)) {
    WaveBased::wtable(family = family, filter.size = filter.size,
                      prec.wavelet = prec.wavelet, check = FALSE)
  } else {
    WaveBased::wtable(family = "Own", prec.wavelet = prec.wavelet,
                      wavelet.filter = wavelet.filter, check = FALSE)
  }
}

## Sparse storage of the design. At level j at most min(2^j, L - 1)
## translates are non-zero at a given point, which bounds the density of the
## wavelet part; the p unpenalized columns are dense and are counted as
## such.
## The free columns of a block (E9.2a), dense by nature, are counted as
## such: 'nfree' per modulating covariate, with the wavelet levels starting
## at 'j0w' (the coarsest level of the interval basis); the default counts
## what was counted before them.
wafc_sparse <- function(sparse, J, j0, L, p, nfree = 0L, j0w = j0) {
  if (sparse == "always") return(TRUE)
  if (sparse == "never") return(FALSE)
  nfree <- rep_len(nfree, length(J))
  ncol_w <- 0
  nnz_w <- 0
  for (m in seq_along(J)) {
    Jm <- J[m]
    ncol_w <- ncol_w + 2^Jm - 2^j0 + (nfree[m] - (2^j0w - 2^j0))
    nnz_w <- nnz_w + sum(pmin(2^(j0w:(Jm - 1L)), L - 1)) + nfree[m]
  }
  ncols <- p + p * ncol_w
  nnz <- p + p * nnz_w
  ncols >= 128 && nnz / ncols < 0.4
}

## Evaluates the wavelet basis of one (already rescaled) modulating
## covariate and drops the constant: the scaling function phi_{00} of the
## periodized basis, or, in the interval basis, the direction mu of the
## 2^j0 scaling functions, which are rotated by Q (wafc_interval_Q()). The
## polynomial term, when there is one, comes first, then the rotated
## scaling functions, then the wavelets.
wafc_wbasis <- function(u, obj, J) {
  interval <- identical(obj[["boundary"]], "interval")
  j0b <- if (interval) obj[["j0.basis"]] else obj[["j0"]]
  B <- if (is.null(obj[["wavelet.filter"]])) {
    WaveBased::wbasis(u, j0 = j0b, J = J, family = obj[["family"]],
                      filter.size = obj[["filter.size"]],
                      prec.wavelet = obj[["prec.wavelet"]],
                      boundary = obj[["boundary"]],
                      wavelet.table = obj[["wavelet.table"]])
  } else {
    WaveBased::wbasis(u, j0 = j0b, J = J, family = "Own",
                      filter.size = obj[["filter.size"]],
                      prec.wavelet = obj[["prec.wavelet"]],
                      wavelet.filter = obj[["wavelet.filter"]],
                      boundary = obj[["boundary"]],
                      wavelet.table = obj[["wavelet.table"]])
  }
  if (interval) {
    ns <- 2L^j0b
    B <- cbind(B[, seq_len(ns), drop = FALSE] %*% obj[["interval.Q"]],
               B[, -seq_len(ns), drop = FALSE])
  } else {
    B <- B[, -1L, drop = FALSE]
  }
  d <- if (is.null(obj[["poly"]])) 0L else obj[["poly"]]
  if (d > 0L) B <- cbind(wafc_legendre(u, d), B)
  if (obj[["sparse"]]) Matrix::Matrix(B, sparse = TRUE) else B
}

## ---------------------------------------------------------------------------
## The free columns of a block (step E9.2a)
## ---------------------------------------------------------------------------

## The degree of the polynomial term: a single non-negative integer; 0 with
## the interval basis, whose V_{j0} already holds the polynomials of degree
## below L/2 (the columns would be collinear with the block); and below the
## number N of vanishing moments of the wavelet, since the degrees from N on
## only add columns (derivations/10-termo-polinomial.tex). N is L/2 for the
## Daublets and Symmlets, L/3 for the Coiflets, and for a filter of the user
## the number of its leading discrete moments that vanish.
wafc_check_poly <- function(poly, boundary, family = "Daublets",
                            filter.size = 8L, wavelet.filter = NULL) {
  if (length(poly) != 1L || !is.numeric(poly) || !is.finite(poly) ||
      poly < 0 || poly != round(poly)) {
    stop("'poly' must be a single non-negative integer.", call. = FALSE)
  }
  if (poly > 0 && boundary == "interval") {
    stop("'poly' > 0 needs boundary = \"periodic\": the interval basis ",
         "reproduces the polynomials of degree below L/2, so the ",
         "polynomial columns would be collinear with its block.",
         call. = FALSE)
  }
  if (poly > 0) {
    if (is.null(wavelet.filter)) {
      per <- if (identical(tolower(substr(family, 1L, 1L)), "c")) 3 else 2
      N <- filter.size / per
    } else {
      k <- seq_along(wavelet.filter) - 1L
      m <- (k - mean(k)) / max(1, mean(k))
      moment <- vapply(k, function(r) sum((-1)^k * m^r * wavelet.filter), 0)
      vanishes <- abs(moment) <= 1e-6 * sum(abs(wavelet.filter))
      N <- sum(cumprod(vanishes))
    }
    if (poly >= N) {
      stop("'poly' must be below ", N, ", the number of vanishing moments ",
           "of the wavelet: the polynomial columns of degree ", N,
           " or higher only add cost.", call. = FALSE)
    }
  }
  as.integer(poly)
}

## Free (unpenalized) columns of the block of each modulating covariate:
## the d columns of the polynomial term, or the 2^j0 - 1 rotated scaling
## functions of the interval basis.
wafc_nfree <- function(obj) {
  q <- length(obj[["J"]])
  d <- if (is.null(obj[["poly"]])) 0L else obj[["poly"]]
  ns <- if (identical(obj[["boundary"]], "interval"))
    2L^obj[["j0.basis"]] - 1L else 0L
  rep_len(as.integer(d + ns), q)
}

## The shifted Legendre polynomials P_1, ..., P_d on [0, 1], orthonormal in
## L_2[0, 1] and of integral zero: P_k(u) = sqrt(2k + 1) L_k(2u - 1), with
## the recurrence (k + 1) L_{k+1} = (2k + 1) t L_k - k L_{k-1}.
wafc_legendre <- function(u, d) {
  t <- 2 * u - 1
  out <- matrix(0, length(u), d)
  Lm1 <- rep(1, length(u))
  L0 <- t
  for (k in seq_len(d)) {
    out[, k] <- sqrt(2 * k + 1) * L0
    Lp1 <- ((2 * k + 1) * t * L0 - k * Lm1) / (k + 1)
    Lm1 <- L0
    L0 <- Lp1
  }
  out
}

## The coarsest level the interval basis of WaveBased::wbasis accepts for a
## filter, found by calling it (the function reports the minimum when the
## level is too small: 3 for the Daublet of size 4, 4 for sizes 6 and 8, 5
## for size 10, with WaveBased 2.10-1). Kept per process.
wafc_interval_env <- new.env(parent = emptyenv())

wafc_interval_j0 <- function(family, filter.size, prec.wavelet) {
  if (!("interval" %in% eval(formals(WaveBased::wbasis)[["boundary"]]))) {
    stop("boundary = \"interval\" needs WaveBased 2.10-1 or later; the ",
         "loaded version is ", as.character(utils::packageVersion("WaveBased")),
         ".", call. = FALSE)
  }
  key <- paste("j0", family, filter.size, prec.wavelet, sep = ":")
  if (!is.null(wafc_interval_env[[key]])) return(wafc_interval_env[[key]])
  for (j in 0:12) {
    ok <- tryCatch({
      WaveBased::wbasis(0.5, j0 = j, J = j + 1L, family = family,
                        filter.size = filter.size,
                        prec.wavelet = prec.wavelet, boundary = "interval")
      TRUE
    }, error = function(e) FALSE)
    if (ok) {
      wafc_interval_env[[key]] <- as.integer(j)
      return(as.integer(j))
    }
  }
  stop("WaveBased::wbasis accepts no coarsest level up to 12 for the ",
       "interval basis of ", family, " ", filter.size, ".", call. = FALSE)
}

wafc_check_J_interval <- function(J, j0b, filter.size, what) {
  if (any(J <= j0b)) {
    stop("boundary = \"interval\" with filter size ", filter.size,
         " builds the basis from the coarsest level ", j0b,
         ", so the level J must be at least ", j0b + 1L, "; the level ",
         what, " is ", paste(J, collapse = ", "), ".", call. = FALSE)
  }
  invisible(TRUE)
}

## The rotation of the 2^j0 scaling functions of the interval basis
## (equation (bloco) of derivations/07-rota-intervalo.tex): mu, the vector of
## their integrals, is the coefficient vector of the constant, which V_{j0}
## reproduces, and is computed as the least squares solution of
## Phi mu = 1 on a midpoint grid (exact up to the precision of the basis;
## |mu| = 1 by orthonormality); Q is the orthonormal complement of mu given
## by the QR decomposition of mu. The columns Phi Q are orthonormal in
## L_2[0, 1] and have integral zero. Kept per process.
wafc_interval_Q <- function(family, filter.size, prec.wavelet, j0b) {
  key <- paste("Q", family, filter.size, prec.wavelet, j0b, sep = ":")
  if (!is.null(wafc_interval_env[[key]])) return(wafc_interval_env[[key]])
  ns <- 2L^j0b
  g <- (seq_len(2^12) - 0.5) / 2^12
  Phi <- WaveBased::wbasis(g, j0 = j0b, J = j0b + 1L, family = family,
                           filter.size = filter.size,
                           prec.wavelet = prec.wavelet,
                           boundary = "interval")[, seq_len(ns), drop = FALSE]
  mu <- qr.coef(qr(Phi), rep(1, length(g)))
  res <- max(abs(Phi %*% mu - 1))
  if (!is.finite(res) || res > 1e-6 || abs(sqrt(sum(mu^2)) - 1) > 1e-6) {
    stop("the scaling functions of the interval basis do not reproduce the ",
         "constant (residual ", format(res, digits = 3), ").", call. = FALSE)
  }
  Q <- qr.Q(qr(matrix(mu, ncol = 1L)), complete = TRUE)[, -1L, drop = FALSE]
  wafc_interval_env[[key]] <- Q
  Q
}

## Multiplies every row of the basis block by the corresponding entry of the
## linear covariate.
wafc_scale_rows <- function(B, v, sparse) {
  if (sparse) Matrix::Diagonal(x = v) %*% B else B * v
}

## Labels of the columns of one block, e.g. "x2:u1:psi3.5" for
## X_2 psi_{3,5}(U_1).
## The free columns come first: "x2:u1:poly1", ..., and the rotated scaling
## functions of the interval basis, "x2:u1:phi4.r1", ...
wafc_colnames <- function(xname, uname, j0, J, obj = NULL) {
  nm <- character(0L)
  d <- if (is.null(obj[["poly"]])) 0L else obj[["poly"]]
  if (d > 0L) nm <- paste0(xname, ":", uname, ":poly", seq_len(d))
  if (identical(obj[["boundary"]], "interval")) {
    j0 <- obj[["j0.basis"]]
    nm <- c(nm, paste0(xname, ":", uname, ":phi", j0, ".r",
                       seq_len(2^j0 - 1L)))
  }
  for (j in j0:(J - 1L)) {
    nm <- c(nm, paste0(xname, ":", uname, ":psi", j, ".", seq_len(2^j) - 1L))
  }
  nm
}
