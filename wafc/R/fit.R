## wafc/R/fit.R -- the WAFC estimator (step E2.2): the LASSO of decision D3
## and the sparse group LASSO variant, both on the design of wafc_design(),
## and, since step E3.1, the block LASSO of decision D44, which is the
## default: the balanced chunks of Klopp and Pensky with the level terms
## free and the weights of grpreg, the estimator measured in steps E2.5e to
## E2.5j as wafc_fit_klopp(penalize.levels = FALSE, balanced = TRUE).
##
## Two facts about the engines are built into this file, because both cost
## half a day to find (docs/ESTADO.md, E2.1 and E1.5):
##
##  (i)  glmnet drops columns of zero variance from the fit even with
##       standardize = FALSE, so the constant covariate X_1 = 1 gets
##       coefficient zero and its level c_1 is carried by the intercept of
##       the engine. The fit therefore uses intercept = TRUE whenever the
##       design has a constant column, and the level reported for that
##       covariate is the coefficient plus the intercept (divided by the
##       value of the column, which need not be one).
##  (ii) glmnet rescales penalty.factor so that it sums to nvars. With the
##       penalty factors of wafc_design() (zero on the p levels, one on the
##       wavelets) the penalty actually applied to a wavelet coefficient is
##       therefore lambda * nvars / npen and not lambda. The lambda of a
##       "wafc" object is always the effective one, the constant that
##       multiplies the penalty as it is written in the theory (E1.5), and
##       wafc_kkt() verifies it on the stationarity conditions instead of
##       trusting the argument. sparsegl does not rescale its penalty
##       factors, so for the group variant the two scales coincide.
## (iii) grpreg, the engine of the block LASSO, standardizes the columns and
##       orthonormalizes every chunk before it fits, and its penalty is the
##       Euclidean norm of the chunk in those coordinates. Back on the scale
##       of the design that norm is ||Z~_G theta_G|| / sqrt(n), with Z~ the
##       centred design, and not ||theta_G||; the two coincide when the
##       empirical Gram of the chunk is the identity, which the orthonormal
##       basis makes them approach. The lambda of grpreg is therefore the
##       lambda of the objective written with that norm, and wafc_kkt()
##       verifies it on those conditions (step E3.1). grpreg also fits an
##       intercept always and drops the constant column, which is note (i)
##       again, so the carrier of the intercept works for it as it does for
##       glmnet.

#' Fit the WAFC model
#'
#' Penalized least squares on the design of \code{\link{wafc_design}}: the
#' wavelet coefficients of every additive component are penalized and the
#' \eqn{p} level terms \eqn{c_\ell} are not (decision D3). Three penalties
#' are available: the block LASSO of decision D44, the default, whose blocks
#' are chunks of consecutive translates inside each block \eqn{(\ell, m)};
#' the LASSO; and the sparse group LASSO with one group per block
#' \eqn{(\ell, m)}, the unit that decision D12 keeps contiguous in the
#' columns of the design.
#'
#' The objective is
#' \deqn{\frac{1}{2n}\|y - Z\theta\|_2^2 + \lambda P(\theta),}
#' with \eqn{P(\theta) = \sum_{\ell m jk} |\theta_{\ell m, jk}|} for
#' \code{penalty = "lasso"},
#' \deqn{P(\theta) = \alpha \sum_{\ell m jk} |\theta_{\ell m, jk}| +
#'   (1 - \alpha) \sum_{\ell m} \sqrt{N_J}\,\|\theta_{\ell m}\|_2}
#' for \code{penalty = "sglasso"}, where \eqn{\alpha} is \code{asparse},
#' and
#' \deqn{P(\theta) = \sum_{G} w_G\, \|\tilde Z_G \theta_G\|_2 / \sqrt{n}}
#' for \code{penalty = "block"}, where \eqn{G} runs over the chunks,
#' \eqn{\tilde Z_G} is the centred submatrix of the design of chunk
#' \eqn{G} and \eqn{w_G = \sqrt{|G|}}. In the three cases the level terms
#' are outside the penalty, and the block LASSO also has an intercept. The
#' \code{lambda} of the returned object is the \eqn{\lambda} of this
#' objective, which for the LASSO is not the \eqn{\lambda} reported by
#' \pkg{glmnet}; see \code{\link{wafc_kkt}}.
#'
#' The chunks of \code{penalty = "block"} are the balanced ones of step
#' E2.5e: inside each block \eqn{(\ell, m)}, the levels \eqn{j} with
#' \eqn{2^j < b_n} form one chunk, and every finer level is cut into
#' consecutive pieces of \eqn{b_n} translates, the remainder absorbed into
#' the piece before it, so that each piece has between \eqn{b_n} and
#' \eqn{2b_n - 1} columns; \eqn{b_n} is \code{block.size}. The norm of a
#' chunk is the one \pkg{grpreg} penalizes, the Euclidean norm of the chunk
#' after standardizing the columns and orthonormalizing the chunk, which is
#' \eqn{\|\tilde Z_G \theta_G\|_2 / \sqrt{n}} on the scale of the design
#' and is close to \eqn{\|\theta_G\|_2} because the basis is orthonormal;
#' the weight is the default of \pkg{grpreg}. This is
#' \code{\link{wafc_fit_klopp}} with \code{penalize.levels = FALSE} and
#' \code{balanced = TRUE} at one resolution level, the estimator decision
#' D44 made the WAFC; the other forms of the block LASSO stay in
#' \code{\link{wafc_fit_klopp}} (decision D43).
#'
#' @param x Matrix (or data frame, or vector) of linear covariates, with
#'   \eqn{n} rows and \eqn{p} columns; a constant column, the usual
#'   \eqn{X_1 \equiv 1}, gives the additive intercept of the model. Ignored,
#'   and allowed to be missing, when \code{design} is supplied.
#' @param u Matrix (or data frame, or vector) of modulating covariates, with
#'   \eqn{n} rows and \eqn{q} columns. Ignored, and allowed to be missing,
#'   when \code{design} is supplied.
#' @param y Numeric response of length \eqn{n}.
#' @param J Resolution level of the sieve, passed to
#'   \code{\link{wafc_design}}.
#' @param penalty \code{"block"} (the default since step E3.1, decision
#'   D44), the block LASSO by balanced chunks described above, which needs
#'   the package \pkg{grpreg}; \code{"lasso"}, the LASSO of decision D3; or
#'   \code{"sglasso"}, the sparse group LASSO by block \eqn{(\ell, m)},
#'   which needs the package \pkg{sparsegl}.
#' @param lambda Optional decreasing sequence of penalty levels, on the
#'   scale of the objective above. When \code{NULL} (the default) the
#'   engine builds its own path.
#' @param nlambda Length of the path built by the engine.
#' @param lambda.min.ratio Ratio between the smallest and the largest
#'   penalty level of that path. \code{NULL} uses the engine default,
#'   \eqn{0.01} when \eqn{n < } \code{nvars} and \eqn{10^{-4}} otherwise
#'   (\pkg{grpreg}: \eqn{0.05} and \eqn{10^{-4}}).
#' @param asparse Weight of the \eqn{\ell_1} part of the sparse group
#'   LASSO, in \eqn{[0, 1]}; ignored by the other two penalties.
#'   \code{asparse = 0} is the pure group LASSO. \code{asparse = 1} is the
#'   LASSO in principle, but \pkg{sparsegl} does not converge reliably
#'   there and warns: the LASSO is \code{penalty = "lasso"}.
#' @param block.size The chunk size \eqn{b_n} of \code{penalty = "block"};
#'   ignored by the other two. \code{NULL} (the default) is
#'   \code{ceiling(log(n))}, the choice of the norm (3.1) of Klopp and
#'   Pensky (2015) and of every measurement of step E2.5. A fit on a subset
#'   of the rows that has to keep the chunks of the whole sample, as the
#'   folds do, passes it explicitly.
#' @param intercept Logical, or \code{NULL} (the default) for
#'   \code{TRUE} when the design has a constant column and \code{FALSE}
#'   otherwise. It cannot be \code{FALSE} when there is a constant column:
#'   the engines drop that column and its level would be lost. With
#'   \code{penalty = "block"} it is always \code{TRUE}, because
#'   \pkg{grpreg} always fits an intercept; \code{NULL} resolves to that
#'   and \code{FALSE} is an error.
#' @param standardize Passed to the engine. The default \code{FALSE} is the
#'   right one here, as in \code{WaveBased::wall}: the wavelet basis is
#'   orthonormal and standardizing the columns would change the penalty
#'   from level to level. \pkg{grpreg} standardizes and orthonormalizes
#'   every chunk by construction (note (iii) of \file{wafc/R/fit.R}), which
#'   is the penalty written above, so \code{penalty = "block"} accepts only
#'   the default.
#' @param thresh Convergence threshold of the coordinate descent,
#'   \eqn{10^{-9}} by default for the LASSO and the sparse group LASSO and
#'   \eqn{10^{-4}} for the block LASSO. \code{NULL} uses the engine
#'   default, \eqn{10^{-7}} for \pkg{glmnet}, \eqn{10^{-8}} for
#'   \pkg{sparsegl} and \eqn{10^{-4}} for \pkg{grpreg}, whose criterion is
#'   its own (the \code{eps} of \code{\link[grpreg]{grpreg}}). The block
#'   LASSO keeps the default of its engine because that is the estimator
#'   steps E2.5e to E2.5j measured; at it, \code{\link{wafc_kkt}} reads
#'   stationarity residuals of a sizeable fraction of \eqn{\lambda} at the
#'   small end of the path, which \eqn{10^{-8}} removes (step E3.1).
#'   The default is not the engine one because the design is not
#'   standardized (decision D17), so the relative criterion of the engine
#'   is read on a scale the penalty does not share: step E2.4b swept
#'   \eqn{10^{-7}} to \eqn{10^{-10}} over two scenarios, two sample sizes
#'   and three resolution levels, and \code{\link{wafc_kkt}} flagged
#'   between 19 and 73 points of the path in every cell at \eqn{10^{-7}}
#'   and in ten of twelve cells at \eqn{10^{-8}}, against none at
#'   \eqn{10^{-9}} but one cell with three. The selected penalty level is
#'   the same at every tolerance except one cell at \eqn{10^{-7}}, so what
#'   a looser value buys is speed and what it costs is the verification,
#'   not the tuning. Loosening it deliberately, for a simulation that
#'   checks the optimality conditions elsewhere, is a legitimate choice and
#'   is what the argument is for.
#' @param maxit Maximum number of passes; \code{NULL} uses the engine
#'   default.
#' @param design An object returned by \code{\link{wafc_design}}, to be
#'   used instead of building one from \code{x} and \code{u}. This is how
#'   several fits share one design.
#' @param engine What solves the block LASSO (\code{penalty = "block"}; the
#'   other penalties ignore it): \code{"grpreg"}; \code{"gram"}, the same
#'   group descent run on the Gram matrix of the design, with the same
#'   standardization, penalty, path and stopping rule, whose iterations do
#'   not depend on \eqn{n} (step E11.3); or \code{"auto"}, the default
#'   (option \code{wafc.engine}), which takes the Gram only when
#'   \eqn{n \ge 5000} and \eqn{n} is at least ten times the number of
#'   columns (decision D133). A design the Gram engine does not take (no
#'   unpenalized column, a chunk without full rank, a Gram above 2 GB) is
#'   fitted by \pkg{grpreg}. When the Gram was the engine asked,
#'   \code{conv$engine} records what was used. Through \code{...} of
#'   \code{\link{cv.wafc}} it also governs the folds and the threshold.
#' @param ... Further arguments passed to \code{\link{wafc_design}}
#'   (\code{j0}, \code{family}, \code{filter.size}, \code{boundary},
#'   \code{poly}, \code{rescale}, \code{eps}, \code{use.table},
#'   \code{sparse}, ...). The two remedies of the boundary of step E9.2a,
#'   \code{boundary = "interval"} and \code{poly = d}, add free columns to
#'   each block (the rotated scaling functions of the interval basis, the
#'   polynomial term), which are not penalized: the block LASSO puts them
#'   in the unpenalized group 0 of \pkg{grpreg} and the LASSO gives them a
#'   zero penalty factor; the sparse group LASSO, which penalizes each block
#'   as a group, does not take them. They are not counted in \code{npen} nor
#'   in \code{nzero}, and the defaults (\code{"periodic"}, \code{0}) are the
#'   design without them. The polynomial term, \code{poly = 2}, is the
#'   option for components that trend or whose values at the two ends of
#'   the range of the modulating covariate differ, which the periodized
#'   basis reads as a jump; on periodic components it costs up to 6\% of
#'   the error of the default (the gate G2 of the simulation study). Its
#'   rate is in the supplement. See the argument \code{poly} of
#'   \code{\link{wafc_design}}.
#'
#' @return An object of class \code{"wafc"}: a list with the fitted
#'   \code{design}, the response \code{y}, the \code{penalty}, the path
#'   \code{lambda} on the scale of the objective, the raw coefficients
#'   \code{beta} (\code{nvars} by \code{nlambda}, as the engine returns
#'   them, so the coefficient of a constant covariate is zero) and
#'   \code{a0}, the levels \code{cc} (\eqn{p} by \code{nlambda}, with the
#'   intercept already folded into the constant covariate), the number
#'   \code{nzero} of non-zero wavelet coefficients, the fitted engine
#'   object \code{fit}, the factor \code{lambda.factor} between the two
#'   scales of \eqn{\lambda}, the \code{group} structure of the penalty
#'   (for the sparse group LASSO, the groups by block; for the block LASSO,
#'   the chunks \code{group}, with 0 on the level terms, their weights
#'   \code{multiplier} and the \code{block.size}), and \code{conv}, what
#'   the engine returned of the path it was asked for: \code{nlambda}
#'   (asked), \code{nreturned} and its error code \code{jerr} (\eqn{-k}
#'   when the \eqn{k}-th penalty level did not converge and the path stops
#'   before it; step E2.5j). \pkg{grpreg} has no error code, and for the
#'   block LASSO \code{jerr} is \code{NA} and \code{conv} adds the
#'   iterations it spent (\code{iter.total}), its budget
#'   (\code{max.iter}, counted over the whole path) and the number of
#'   penalty levels that reached it (\code{n.maxiter}).
#'
#' @seealso \code{\link{wafc_kkt}} for the verification of the
#'   optimality conditions, \code{\link{wafc_functions}} for the
#'   reconstruction of the components, \code{\link{predict.wafc}}.
#'
#' @references Klopp, O. and Pensky, M. (2015). Sparse high-dimensional
#'   varying coefficient model: nonasymptotic minimax study. \emph{The
#'   Annals of Statistics} 43(3), 1273-1299.
#'
#' @examples
#' d <- simulate_wafc(200, p = 3, q = 2, scenario = "smooth", seed = 1)
#' fit <- wafc(d$x, d$u, d$y, J = 3)
#' print(fit)
#' round(coef(fit, s = fit$lambda[30])[1:5, ], 4)
#' fl <- wafc(d$x, d$u, d$y, J = 3, penalty = "lasso")
#'
#' @export
wafc <- function(x, u, y, J = 4L, penalty = c("block", "lasso", "sglasso"),
                 lambda = NULL, nlambda = 100L, lambda.min.ratio = NULL,
                 asparse = 0.05, block.size = NULL, intercept = NULL,
                 standardize = FALSE,
                 thresh = if (penalty == "block") 1e-4 else 1e-9,
                 maxit = NULL, design = NULL,
                 engine = getOption("wafc.engine", "auto"), ...) {

  this_call <- wafc_compact_call(match.call(), "wafc")
  penalty <- match.arg(penalty)
  engine <- match.arg(engine, c("auto", "grpreg", "gram"))

  if (is.null(design)) {
    if (missing(x) || missing(u)) {
      stop("Supply 'x' and 'u', or a 'design' built by wafc_design().",
           call. = FALSE)
    }
    design <- wafc_design(x, u, J = J, ...)
  } else if (!inherits(design, "wafc_design")) {
    stop("'design' must be an object returned by wafc_design().", call. = FALSE)
  }

  n <- design[["n"]]
  y <- wafc_check_y(y, n)
  nvars <- design[["nvars"]]
  npen <- length(wafc_pen_idx(design))
  if (npen == 0L) {
    stop("The design has no penalized column; there is nothing to fit.",
         call. = FALSE)
  }
  if (penalty == "sglasso" && length(wafc_free(design)) > 0L) {
    stop("penalty = \"sglasso\" penalizes each block as a group and cannot ",
         "leave its free columns (boundary = \"interval\", poly > 0) ",
         "unpenalized. Use penalty = \"block\" or \"lasso\".", call. = FALSE)
  }

  ## The carrier of the intercept: at most one constant linear covariate,
  ## whose level the engine reads into its own intercept (note (i) above).
  carrier <- wafc_carrier(design)
  if (penalty == "block") {
    wafc_block_check(intercept, standardize)
    return(wafc_block_fit(design, y, carrier, this_call,
                          lambda = wafc_check_lambda(lambda),
                          nlambda = nlambda,
                          lambda.min.ratio = lambda.min.ratio,
                          block.size = block.size, thresh = thresh,
                          maxit = maxit, engine = engine))
  }
  if (is.null(intercept)) intercept <- !is.na(carrier[["index"]])
  if (!isTRUE(intercept) && !is.na(carrier[["index"]])) {
    stop("intercept = FALSE with the constant linear covariate '",
         design[["xnames"]][carrier[["index"]]],
         "' in the design: the engine drops that column from the fit and ",
         "its level c would be lost. Use intercept = TRUE, which is the ",
         "default, or remove the column from 'x'.", call. = FALSE)
  }

  ## Scale of lambda. glmnet rescales penalty.factor to sum to nvars, so
  ## what multiplies the L1 norm of the wavelet coefficients is lambda
  ## times nvars/npen; sparsegl does not rescale (note (ii) above).
  lambda.factor <- if (penalty == "lasso") nvars / npen else 1
  lambda <- wafc_check_lambda(lambda)
  group <- wafc_groups(design)

  args <- list(x = design[["Z"]], y = y, intercept = intercept,
               standardize = standardize)
  if (!is.null(lambda)) {
    args[["lambda"]] <- lambda / lambda.factor
  } else {
    args[["nlambda"]] <- as.integer(nlambda)
  }

  if (penalty == "lasso") {
    args[["family"]] <- "gaussian"
    args[["penalty.factor"]] <- design[["penalty.factor"]]
    ctrl <- list()
    if (!is.null(thresh)) ctrl[["thresh"]] <- thresh
    if (!is.null(maxit)) ctrl[["maxit"]] <- maxit
    if (length(ctrl) > 0L) args[["control"]] <- ctrl
    if (!is.null(lambda.min.ratio) && is.null(lambda)) {
      args[["lambda.min.ratio"]] <- lambda.min.ratio
    }
    fit <- do.call(glmnet::glmnet, args)
    fit[["call"]] <- wafc_engine_call(quote(glmnet::glmnet), args)
    a0 <- as.numeric(fit[["a0"]])
    beta <- fit[["beta"]]
    lam <- fit[["lambda"]] * lambda.factor
  } else {
    if (!requireNamespace("sparsegl", quietly = TRUE)) {
      stop("penalty = \"sglasso\" needs the package 'sparsegl' ",
           "(see docs/CONTINUAR.md, section 2).", call. = FALSE)
    }
    if (length(asparse) != 1L || !is.finite(asparse) || asparse < 0 ||
        asparse > 1) {
      stop("'asparse' must be a single value in [0, 1].", call. = FALSE)
    }
    if (asparse == 1) {
      warning("asparse = 1 removes the group term, and sparsegl does not ",
              "converge reliably on that corner: the optimality conditions ",
              "are violated by a few percent of lambda (see wafc_kkt()). ",
              "Use penalty = \"lasso\" for the LASSO.", call. = FALSE)
    }
    args[["group"]] <- group[["group"]]
    args[["pf_group"]] <- group[["pf_group"]]
    args[["pf_sparse"]] <- group[["pf_sparse"]]
    args[["asparse"]] <- asparse
    args[["family"]] <- "gaussian"
    if (!is.null(thresh)) args[["eps"]] <- thresh
    if (!is.null(maxit)) args[["maxit"]] <- maxit
    if (!is.null(lambda.min.ratio) && is.null(lambda)) {
      args[["lambda.factor"]] <- lambda.min.ratio
    }
    fit <- do.call(sparsegl::sparsegl, args)
    fit[["call"]] <- wafc_engine_call(quote(sparsegl::sparsegl), args)
    a0 <- as.numeric(fit[["b0"]])
    beta <- fit[["beta"]]
    lam <- fit[["lambda"]]
  }

  dimnames(beta) <- list(colnames(design[["Z"]]), NULL)
  pen_idx <- wafc_pen_idx(design)
  ## At a penalty level that kills every penalized coefficient the solution
  ## is the least squares fit on the level terms alone. sparsegl leaves the
  ## whole vector at zero at the first point of its own path, a warm start
  ## artifact that the KKT check catches; glmnet already returns the right
  ## values and the correction leaves them alone.
  fixed <- wafc_fix_null_point(beta, a0, design, carrier, y, intercept, pen_idx)
  beta <- fixed[["beta"]]
  a0 <- fixed[["a0"]]
  ## what the engine returned of the path asked (step E2.5j, open question
  ## 41(d) of docs/ESTADO.md): read, not acted upon
  conv <- list(nlambda = if (is.null(lambda)) as.integer(nlambda) else
                 length(lambda),
               nreturned = length(lam),
               jerr = if (is.null(fit[["jerr"]])) NA_integer_ else
                 as.integer(fit[["jerr"]]))
  out <- list(design = design, y = y, penalty = penalty, lambda = lam,
              beta = beta, a0 = a0,
              cc = wafc_levels(beta, a0, design, carrier),
              nzero = as.integer(Matrix::colSums(beta[pen_idx, , drop = FALSE] != 0)),
              intercept = intercept, asparse = if (penalty == "sglasso") asparse else NA_real_,
              lambda.factor = lambda.factor, group = group,
              carrier = carrier, fit = fit, n = n, p = design[["p"]],
              q = design[["q"]], nvars = nvars, npen = npen,
              conv = conv, call = this_call)
  class(out) <- "wafc"
  out
}

#' Coefficients of a WAFC fit
#'
#' The coefficients in the parametrisation of the model, that is with the
#' intercept of the engine already folded into the level of the constant
#' linear covariate: the row \code{"(Intercept)"} is zero whenever the
#' design has such a covariate, and the linear predictor is always the
#' intercept plus the design times the remaining rows.
#'
#' @param object An object of class \code{"wafc"}.
#' @param s Penalty levels at which the coefficients are wanted, on the
#'   scale of the objective of \code{\link{wafc}}. \code{NULL} returns the
#'   whole path. Values between two points of the path are interpolated
#'   linearly, as in \code{\link[glmnet]{coef.glmnet}}.
#' @param ... Ignored.
#'
#' @return A matrix with \code{1 + nvars} rows, the first one the
#'   intercept, and one column per value of \code{s}.
#'
#' @examples
#' d <- simulate_wafc(200, p = 3, q = 2, scenario = "smooth", seed = 1)
#' fit <- wafc(d$x, d$u, d$y, J = 3)
#' cf <- coef(fit, s = fit$lambda[40])
#' cf[1:4, ]
#'
#' @export
coef.wafc <- function(object, s = NULL, ...) {
  cf <- wafc_raw_coef(object, s)
  a0 <- cf[1L, , drop = TRUE]
  carrier <- object[["carrier"]]
  if (!is.na(carrier[["index"]])) {
    ## the engine left this coefficient at zero and read the level into its
    ## intercept; the column is constant equal to carrier$value, so the
    ## level is the intercept divided by that value
    cf[1L + carrier[["index"]], ] <- cf[1L + carrier[["index"]], ] +
      a0 / carrier[["value"]]
    cf[1L, ] <- 0
  }
  cf
}

#' Predictions and derived quantities of a WAFC fit
#'
#' @param object An object of class \code{"wafc"}.
#' @param newx,newu New linear and modulating covariates, with the same
#'   numbers of columns as the data the model was fitted on. The design is
#'   rebuilt with the \code{spec} of the fitted one, so the basis and the
#'   rescaling are the ones of the training sample and modulating
#'   covariates outside its range are truncated to it. Needed by
#'   \code{type = "response"}; \code{type = "beta"} needs only \code{newu}.
#'   When both are missing the training sample is used.
#' @param s Penalty levels, on the scale of the objective of
#'   \code{\link{wafc}}. \code{NULL} means the whole path, except for
#'   \code{type = "beta"}, which needs a single value.
#' @param type \code{"response"} (or \code{"link"}, the same thing in the
#'   Gaussian case) for the fitted values, \code{"beta"} for the matrix of
#'   functional coefficients \eqn{\hat\beta_\ell(U_i)}, \code{"coefficients"}
#'   for \code{\link{coef.wafc}}, \code{"nonzero"} for the indices of the
#'   non-zero wavelet coefficients.
#' @param ... Ignored.
#'
#' @return A matrix of fitted values (\eqn{n} by the number of penalty
#'   levels), a matrix of functional coefficients (\eqn{n} by \eqn{p}), a
#'   matrix of coefficients, or a list of index vectors.
#'
#' @examples
#' d <- simulate_wafc(200, p = 3, q = 2, scenario = "smooth", seed = 1)
#' fit <- wafc(d$x, d$u, d$y, J = 3)
#' yhat <- predict(fit, d$x, d$u, s = fit$lambda[40])
#' b <- predict(fit, newu = d$u, s = fit$lambda[40], type = "beta")
#' head(round(b, 3))
#'
#' @export
predict.wafc <- function(object, newx, newu, s = NULL,
                         type = c("response", "link", "coefficients",
                                  "beta", "nonzero"), ...) {
  type <- match.arg(type)
  if (type == "coefficients") return(coef.wafc(object, s = s))
  if (type == "nonzero") {
    cf <- wafc_raw_coef(object, s)[-1L, , drop = FALSE]
    pen <- wafc_pen_idx(object[["design"]])
    return(lapply(seq_len(ncol(cf)), function(k) pen[cf[pen, k] != 0]))
  }
  if (type == "beta") {
    if (missing(newu)) newu <- NULL
    return(wafc_beta_hat(object, newu, s))
  }
  design <- object[["design"]]
  if (missing(newx) && missing(newu)) {
    Z <- design[["Z"]]
  } else {
    if (missing(newx) || missing(newu)) {
      stop("Supply both 'newx' and 'newu', or neither.", call. = FALSE)
    }
    Z <- wafc_design(newx, newu, spec = design)[["Z"]]
  }
  ## raw coefficients: the engine intercept plus the design, which is
  ## correct whatever the value of a constant covariate in the new data
  cf <- wafc_raw_coef(object, s)
  eta <- as.matrix(Z %*% cf[-1L, , drop = FALSE])
  eta <- sweep(eta, 2L, cf[1L, ], "+")
  dimnames(eta) <- list(rownames(Z), colnames(cf))
  eta
}

#' Print a WAFC fit
#'
#' @param x An object of class \code{"wafc"}.
#' @param digits Number of significant digits printed.
#' @param ... Ignored.
#'
#' @return \code{x}, invisibly.
#'
#' @examples
#' d <- simulate_wafc(200, p = 3, q = 2, scenario = "smooth", seed = 1)
#' print(wafc(d$x, d$u, d$y, J = 3))
#'
#' @export
print.wafc <- function(x, digits = max(3L, getOption("digits") - 3L), ...) {
  d <- x[["design"]]
  cat("WAFC fit:", switch(x[["penalty"]], lasso = "LASSO",
                          sglasso = sprintf("sparse group LASSO (asparse = %s)",
                                            format(x[["asparse"]], digits = digits)),
                          block = sprintf("block LASSO (%d balanced chunks, b_n = %d)",
                                          length(x[["group"]][["multiplier"]]),
                                          x[["group"]][["block.size"]])),
      "\n")
  cat(sprintf("  n = %d, p = %d, q = %d, J = %s, %d columns (%d penalized, %d level term(s))\n",
              x[["n"]], x[["p"]], x[["q"]],
              paste(wafc_J_requested(d), collapse = ", "),
              x[["nvars"]], x[["npen"]], length(d[["unpenalized"]])))
  cap <- wafc_J_cap(d)
  if (!is.null(cap)) {
    cat(sprintf("  levels capped by the distinct values of the modulators: %s\n",
                cap))
  }
  cat(sprintf("  %d penalty level(s), lambda from %s down to %s\n",
              length(x[["lambda"]]), format(max(x[["lambda"]]), digits = digits),
              format(min(x[["lambda"]]), digits = digits)))
  cat(sprintf("  non-zero wavelet coefficients: %d to %d of %d\n",
              min(x[["nzero"]]), max(x[["nzero"]]), x[["npen"]]))
  if (!is.na(x[["carrier"]][["index"]])) {
    cat(sprintf("  the level of '%s' is carried by the intercept of the engine\n",
                d[["xnames"]][x[["carrier"]][["index"]]]))
  }
  invisible(x)
}

#' Verify the optimality conditions of a WAFC fit
#'
#' Checks the Karush-Kuhn-Tucker conditions of the objective of
#' \code{\link{wafc}} at one or more points of the path. This is how the
#' scale of \eqn{\lambda} is established rather than assumed: \pkg{glmnet}
#' rescales \code{penalty.factor} so that it sums to \code{nvars}, so the
#' penalty it applies to a wavelet coefficient is its own \eqn{\lambda}
#' times \code{nvars/npen}, and it is the stationarity conditions that say
#' so.
#'
#' For the LASSO, writing \eqn{r} for the residual and
#' \eqn{g = Z' r / n}, the conditions are \eqn{|g_a| = \lambda} on the
#' non-zero wavelet coefficients, \eqn{|g_a| \le \lambda} on the zero ones
#' and \eqn{g_a = 0} on the level terms. For the sparse group LASSO they
#' are the usual ones of the block-separable subdifferential: on a block
#' that is entirely zero,
#' \eqn{\|S(g_{\ell m}, \lambda\alpha)\|_2 \le \lambda(1-\alpha)\sqrt{N_J}}
#' with \eqn{S} the soft threshold, and on an active block the
#' stationarity equation holds coordinate by coordinate.
#'
#' For the block LASSO the norm of a chunk is
#' \eqn{\|\tilde Z_G\theta_G\|_2/\sqrt{n} = (\theta_G' M_G \theta_G)^{1/2}}
#' with \eqn{M_G = \tilde Z_G'\tilde Z_G/n} (note (iii) of
#' \file{wafc/R/fit.R}), so, with \eqn{g_G = \tilde Z_G' r/n}, the
#' conditions are
#' \eqn{g_G = \lambda w_G M_G\theta_G / (\theta_G' M_G\theta_G)^{1/2}}
#' on a chunk with a non-zero coefficient and
#' \eqn{\|M_G^{-1/2} g_G\|_2 \le \lambda w_G} on a chunk that is zero.
#' Those are the conditions \pkg{grpreg} satisfies, and checking them is
#' what shows that its \eqn{\lambda} is the one of the objective of
#' \code{\link{wafc}}, with no factor (step E3.1).
#'
#' @param object An object of class \code{"wafc"}.
#' @param s Penalty levels to check. \code{NULL} checks the whole path.
#' @param tol Tolerance, relative to \eqn{\lambda}, for the stationarity
#'   residual and for the excess of a subgradient over its bound.
#' @param tol.abs Absolute tolerance for the same two residuals and for the
#'   gradient on the unpenalized terms. A penalty level passes when each
#'   residual is below \code{tol.abs} or below \code{tol} times
#'   \eqn{\lambda}.
#'
#' @return A data frame with one row per penalty level: \code{lambda}, the
#'   engine's \code{lambda.engine}, the number \code{nzero} of non-zero
#'   wavelet coefficients, the largest stationarity residual
#'   \code{stationarity} and the same residual \code{stationarity.rel}
#'   relative to \eqn{\lambda}, the largest subgradient ratio
#'   \code{subgradient} (at most one at a solution) and the largest
#'   absolute excess \code{subgradient.abs} over the corresponding bound,
#'   the largest gradient \code{unpenalized} on the level terms, the
#'   gradient \code{intercept} of the intercept, and \code{ok}.
#'
#' @examples
#' d <- simulate_wafc(200, p = 3, q = 2, scenario = "smooth", seed = 1)
#' fit <- wafc(d$x, d$u, d$y, J = 3)
#' wafc_kkt(fit, s = fit$lambda[c(20, 40, 60)])
#'
#' @export
wafc_kkt <- function(object, s = NULL, tol = 1e-2, tol.abs = 1e-4) {
  if (!inherits(object, "wafc")) {
    stop("'object' must be an object returned by wafc().", call. = FALSE)
  }
  design <- object[["design"]]
  Z <- design[["Z"]]
  y <- object[["y"]]
  n <- object[["n"]]
  ## the free columns of the blocks (E9.2a) are unpenalized too
  unp <- c(design[["unpenalized"]], wafc_free(design))
  carrier <- object[["carrier"]]
  ## the constant covariate is out: its gradient is the one of the
  ## intercept, which is the equation sum(r) = 0
  unp_free <- setdiff(unp, carrier[["index"]])
  cf <- wafc_raw_coef(object, s)
  lam <- if (is.null(s)) object[["lambda"]] else as.numeric(s)
  soft <- function(z, t) sign(z) * pmax(abs(z) - t, 0)
  if (object[["penalty"]] == "block") {
    ## the Gram of each chunk of the centred design, and its inverse square
    ## root, computed once for the whole path
    grp <- object[["group"]][["group"]]
    blk_Zc <- scale(as.matrix(Z), center = TRUE, scale = FALSE)
    blk_idx <- lapply(seq_len(max(grp)), function(gg) which(grp == gg))
    blk_M <- lapply(blk_idx, function(idx) {
      crossprod(blk_Zc[, idx, drop = FALSE]) / n
    })
    blk_Mih <- lapply(blk_M, function(M) {
      e <- eigen(M, symmetric = TRUE)
      e[["vectors"]] %*% (t(e[["vectors"]]) / sqrt(pmax(e[["values"]],
                                                        .Machine[["double.eps"]])))
    })
  }
  out <- data.frame(lambda = lam, lambda.engine = lam / object[["lambda.factor"]],
                    nzero = NA_integer_, stationarity = NA_real_,
                    stationarity.rel = NA_real_, subgradient = NA_real_,
                    subgradient.abs = NA_real_, unpenalized = NA_real_,
                    intercept = NA_real_)
  for (k in seq_along(lam)) {
    b <- cf[-1L, k]
    r <- as.numeric(y - cf[1L, k] - Z %*% b)
    g <- as.numeric(Matrix::crossprod(Z, r)) / n
    le <- lam[k]
    stat <- 0
    sub <- 0
    sub_abs <- 0
    if (object[["penalty"]] == "lasso") {
      pen <- seq_along(b)[-unp]
      act <- pen[b[pen] != 0]
      inact <- pen[b[pen] == 0]
      if (length(act)) stat <- max(abs(abs(g[act]) - le))
      if (length(inact)) {
        sub <- max(abs(g[inact])) / le
        sub_abs <- max(0, max(abs(g[inact])) - le)
      }
    } else if (object[["penalty"]] == "block") {
      ## the gradient with the centred design: the intercept condition
      ## sum(r) = 0 makes it equal to Z' r / n at a solution, and the
      ## centred form is the one the norm of a chunk is written with
      gc <- as.numeric(crossprod(blk_Zc, r)) / n
      for (gg in seq_along(blk_M)) {
        idx <- blk_idx[[gg]]
        w <- object[["group"]][["multiplier"]][gg]
        M <- blk_M[[gg]]
        bg <- b[idx]
        if (all(bg == 0)) {
          nrm <- sqrt(sum((blk_Mih[[gg]] %*% gc[idx])^2))
          sub <- max(sub, nrm / (le * w))
          sub_abs <- max(sub_abs, nrm - le * w)
        } else {
          Mb <- as.numeric(M %*% bg)
          v <- gc[idx] - le * w * Mb / sqrt(sum(bg * Mb))
          stat <- max(stat, max(abs(v)))
        }
      }
    } else {
      grp <- object[["group"]]
      a <- object[["asparse"]]
      for (gg in grp[["penalized"]]) {
        idx <- which(grp[["group"]] == gg)
        pg <- grp[["pf_group"]][gg]
        ps <- grp[["pf_sparse"]][idx]
        bg <- b[idx]
        if (all(bg == 0)) {
          nrm <- sqrt(sum(soft(g[idx], le * a * ps)^2))
          bound <- le * (1 - a) * pg
          if (bound > 0) {
            sub <- max(sub, nrm / bound)
            sub_abs <- max(sub_abs, nrm - bound)
          } else {
            ## asparse = 1: no group term, so the condition is the one of
            ## the LASSO coordinate by coordinate
            sub <- max(sub, max(abs(g[idx]) / (le * a * ps)))
            sub_abs <- max(sub_abs, max(abs(g[idx]) - le * a * ps))
          }
        } else {
          nz <- bg != 0
          v <- g[idx][nz] - le * a * ps[nz] * sign(bg[nz]) -
            le * (1 - a) * pg * bg[nz] / sqrt(sum(bg^2))
          stat <- max(stat, max(abs(v)))
          if (any(!nz)) {
            bound <- le * a * ps[!nz]
            sub <- max(sub, max(abs(g[idx][!nz]) / bound))
            sub_abs <- max(sub_abs, max(abs(g[idx][!nz]) - bound))
          }
        }
      }
    }
    out[k, "nzero"] <- sum(b[-unp] != 0)
    out[k, "stationarity"] <- stat
    out[k, "stationarity.rel"] <- if (le > 0) stat / le else NA_real_
    out[k, "subgradient"] <- sub
    out[k, "subgradient.abs"] <- max(0, sub_abs)
    out[k, "unpenalized"] <- if (length(unp_free)) max(abs(g[unp_free])) else 0
    out[k, "intercept"] <- if (object[["intercept"]]) abs(sum(r)) / n else 0
  }
  ## A residual passes when it is below the absolute tolerance or below
  ## 'tol' times lambda: the coordinate descent stops on the objective, so
  ## its gradient error has a fixed size and a purely relative rule would
  ## fail at the small end of the path by construction.
  slack <- pmax(tol.abs, tol * out[["lambda"]])
  out[["ok"]] <- out[["stationarity"]] <= slack &
    out[["subgradient.abs"]] <= slack &
    out[["unpenalized"]] <= tol.abs &
    out[["intercept"]] <= tol.abs
  out
}

## ---------------------------------------------------------------------------
## Internals
## ---------------------------------------------------------------------------

## The chunks of the block LASSO of decision D44 on one design: the balanced
## form of wafc_kp_groups() (levels free, coarse levels of each block in one
## chunk, every finer chunk between b_n and 2 b_n - 1 columns), which is the
## grouping wafc_fit_klopp(penalize.levels = FALSE, balanced = TRUE) builds,
## with the same default b_n = ceiling(log n).
wafc_block_groups <- function(design, block.size = NULL) {
  if (is.null(block.size)) {
    block.size <- max(1L, as.integer(ceiling(log(design[["n"]]))))
  }
  if (!is.numeric(block.size) || length(block.size) != 1L ||
      !is.finite(block.size) || block.size < 1 ||
      block.size != round(block.size)) {
    stop("'block.size' must be a single positive integer.", call. = FALSE)
  }
  block.size <- as.integer(block.size)
  grp <- if (length(wafc_free(design)) == 0L) {
    wafc_kp_groups(design, block.size, penalize.levels = FALSE,
                   merge.coarse = TRUE, balanced = TRUE,
                   free.coarse = FALSE)
  } else {
    wafc_free_groups(design, block.size)
  }
  list(group = grp, block.size = block.size,
       sizes = as.integer(tabulate(grp[grp > 0L], nbins = max(grp))))
}

## The chunks of a design with free columns in its blocks (step E9.2a), by
## the rule of wafc_kp_groups(merge.coarse = TRUE, balanced = TRUE): in
## each block, the wavelet levels with fewer than b_n coefficients form one
## chunk, and every finer level is cut in chunks of b_n to 2 b_n - 1
## columns; the free columns, which come first in the block, are in the
## unpenalized group 0, with the level terms. The wavelet levels of a block
## of U_m go from j0.basis (the coarsest level of the interval basis, or
## j0 = 0 of the periodized one) to J_m - 1. With no free column this is
## wafc_kp_groups() itself, which a test checks; the default design keeps
## calling that function.
wafc_free_groups <- function(design, block.size) {
  grp <- integer(design[["nvars"]])
  g <- 0L
  q <- design[["q"]]
  nfree <- wafc_nfree(design)
  j0w <- if (is.null(design[["j0.basis"]])) design[["j0"]] else
    design[["j0.basis"]]
  if (!identical(design[["boundary"]], "interval")) j0w <- design[["j0"]]
  b <- 0L
  for (nm in names(design[["blocks"]])) {
    b <- b + 1L
    m <- (b - 1L) %% q + 1L
    idx <- design[["blocks"]][[nm]]
    if (nfree[m] > 0L) idx <- idx[-seq_len(nfree[m])]
    levs <- j0w:(design[["J"]][m] - 1L)
    pos <- 0L
    coarse <- levs[2^levs < block.size]
    if (length(coarse) > 0L) {
      pos <- as.integer(sum(2^coarse))
      g <- g + 1L
      grp[idx[seq_len(pos)]] <- g
      levs <- setdiff(levs, coarse)
    }
    for (j in levs) {
      nj <- 2^j
      lev <- idx[pos + seq_len(nj)]
      pos <- pos + nj
      starts <- seq(1L, nj, by = block.size)
      if (length(starts) > 1L && nj %% block.size != 0) {
        starts <- starts[-length(starts)]
      }
      ends <- c(starts[-1L] - 1L, nj)
      for (i in seq_along(starts)) {
        g <- g + 1L
        grp[lev[starts[i]:ends[i]]] <- g
      }
    }
  }
  grp
}

## The free columns of the blocks (E9.2a), and the penalized columns: every
## column but the level terms and the free ones.
wafc_free <- function(design) {
  f <- design[["free"]]
  if (is.null(f)) integer(0L) else f
}

wafc_pen_idx <- function(design) {
  setdiff(seq_len(design[["nvars"]]),
          c(design[["unpenalized"]], wafc_free(design)))
}

## The two arguments of wafc() that the block LASSO cannot honour.
wafc_block_check <- function(intercept, standardize) {
  if (!is.null(intercept) && !isTRUE(intercept)) {
    stop("penalty = \"block\" always has an intercept: grpreg fits one ",
         "whatever it is asked. Leave 'intercept' at NULL or TRUE.",
         call. = FALSE)
  }
  if (!identical(standardize, FALSE)) {
    stop("penalty = \"block\" accepts only standardize = FALSE: grpreg ",
         "standardizes and orthonormalizes every chunk by construction, ",
         "and its penalty is written on that scale (see ?wafc).",
         call. = FALSE)
  }
  invisible(TRUE)
}

## The arguments of grpreg for the block LASSO of one design, with the
## controls of wafc() under the names of grpreg. Nothing the caller left at
## NULL is passed, so a default of grpreg stays its own; the call is then
## the one of wafc_fit_klopp(), whose fits steps E2.5e to E2.5j measured.
wafc_block_args <- function(design, y, lambda, nlambda, lambda.min.ratio,
                            block.size, thresh, maxit) {
  blk <- wafc_block_groups(design, block.size)
  args <- list(X = as.matrix(design[["Z"]]), y = y, group = blk[["group"]],
               penalty = "grLasso")
  if (!is.null(lambda)) {
    args[["lambda"]] <- lambda
  } else {
    args[["nlambda"]] <- as.integer(nlambda)
    if (!is.null(lambda.min.ratio)) args[["lambda.min"]] <- lambda.min.ratio
  }
  if (!is.null(thresh)) args[["eps"]] <- thresh
  if (!is.null(maxit)) args[["max.iter"]] <- as.integer(maxit)
  list(args = args, blk = blk)
}

## The block LASSO of wafc(): one grpreg path on the design, run by grpreg
## or on the Gram (wafc/R/fit-gram.R). conv$engine is written only when the
## Gram was the engine asked, so that the fits of grpreg are as before.
wafc_block_fit <- function(design, y, carrier, call, lambda, nlambda,
                           lambda.min.ratio, block.size, thresh, maxit,
                           engine = "auto") {
  if (!requireNamespace("grpreg", quietly = TRUE)) {
    stop("penalty = \"block\" needs the package 'grpreg' ",
         "(see docs/CONTINUAR.md, section 2).", call. = FALSE)
  }
  nl <- if (is.null(lambda)) as.integer(nlambda) else length(lambda)
  mi <- if (is.null(maxit)) wafc_grpreg_default("max.iter") else
    as.integer(maxit)
  used <- NULL
  fit <- NULL
  if (wafc_use_gram(engine, design)) {
    fit <- wafc_fit_gram(design, y, lambda = lambda, nlambda = nlambda,
                         lambda.min.ratio = lambda.min.ratio,
                         block.size = block.size, thresh = thresh,
                         maxit = maxit)
    used <- "gram"
    if (inherits(fit, "wafc_gram_fallback")) {
      used <- paste0("grpreg (", fit[["reason"]], ")")
      fit <- NULL
    }
  }
  if (is.null(fit)) {
    a <- wafc_block_args(design, y, lambda, nlambda, lambda.min.ratio,
                         block.size, thresh, maxit)
    fit <- do.call(grpreg::grpreg, a[["args"]])
    blk <- a[["blk"]]
  } else {
    blk <- wafc_block_groups(design, block.size)
  }
  out <- wafc_block_new(design, y, fit, blk, carrier, call, nlambda = nl,
                        max.iter = mi)
  if (!is.null(used)) out[["conv"]][["engine"]] <- used
  out
}

## A "wafc" object from a grpreg fit of the block LASSO, the full fit of
## wafc() or the one cv.grpreg() returns inside cv.wafc(), so that the two
## are the same object. The values of the engine are kept as they are,
## also at the points of the path where every chunk is zero: grpreg solves
## the level terms there itself (its intercept checks to 1e-16), and
## replacing them by the least squares of wafc_fix_null_point(), which is
## there for sparsegl, would move the fit away from the one of
## wafc_fit_klopp() by the tolerance of the engine.
wafc_block_new <- function(design, y, fit, blk, carrier, call, nlambda,
                           max.iter) {
  b <- fit[["beta"]]
  a0 <- as.numeric(b[1L, ])
  beta <- Matrix::Matrix(b[-1L, , drop = FALSE], sparse = TRUE)
  beta <- methods::as(beta, "CsparseMatrix")
  dimnames(beta) <- list(colnames(design[["Z"]]), NULL)
  nvars <- design[["nvars"]]
  pen_idx <- wafc_pen_idx(design)
  it <- fit[["iter"]]
  conv <- list(nlambda = as.integer(nlambda),
               nreturned = length(fit[["lambda"]]), jerr = NA_integer_,
               iter.total = as.integer(sum(it)), max.iter = as.integer(max.iter),
               n.maxiter = as.integer(sum(it >= max.iter)))
  group <- c(blk, list(multiplier = as.numeric(fit[["group.multiplier"]]),
                       penalized = seq_len(max(blk[["group"]]))))
  out <- list(design = design, y = y, penalty = "block",
              lambda = as.numeric(fit[["lambda"]]), beta = beta, a0 = a0,
              cc = wafc_levels(beta, a0, design, carrier),
              nzero = as.integer(Matrix::colSums(beta[pen_idx, , drop = FALSE] != 0)),
              intercept = TRUE, asparse = NA_real_, lambda.factor = 1,
              group = group, carrier = carrier, fit = fit, n = design[["n"]],
              p = design[["p"]], q = design[["q"]], nvars = nvars,
              npen = length(pen_idx), conv = conv, call = call)
  class(out) <- "wafc"
  out
}

## A default of grpreg::grpreg(), read from its formals rather than copied.
wafc_grpreg_default <- function(name) {
  as.integer(eval(formals(grpreg::grpreg)[[name]]))
}

wafc_check_y <- function(y, n) {
  if (is.matrix(y) && ncol(y) == 1L) y <- as.numeric(y)
  if (!is.numeric(y) || length(y) != n) {
    stop("'y' must be numeric of length ", n, ".", call. = FALSE)
  }
  if (anyNA(y) || any(!is.finite(y))) {
    stop("'y' must not contain NA or non-finite values.", call. = FALSE)
  }
  as.numeric(y)
}

wafc_check_lambda <- function(lambda) {
  if (is.null(lambda)) return(NULL)
  if (!is.numeric(lambda) || length(lambda) == 0L || any(!is.finite(lambda)) ||
      any(lambda < 0)) {
    stop("'lambda' must be a vector of non-negative finite values.",
         call. = FALSE)
  }
  sort(as.numeric(lambda), decreasing = TRUE)
}

## The linear covariate whose level the engine reads into its intercept:
## the single constant column of the design, if there is one. More than one
## makes the level terms collinear and is refused here rather than silently
## fitted.
wafc_carrier <- function(design) {
  idx <- design[["constant"]]
  if (length(idx) == 0L) return(list(index = NA_integer_, value = NA_real_))
  if (length(idx) > 1L) {
    stop("The design has ", length(idx),
         " constant linear covariates (", paste(design[["xnames"]][idx],
                                                collapse = ", "),
         "): their level terms are not identified. Keep one of them.",
         call. = FALSE)
  }
  value <- as.numeric(design[["Z"]][1L, idx])
  if (value == 0) {
    stop("The linear covariate '", design[["xnames"]][idx],
         "' is identically zero; remove it from 'x'.", call. = FALSE)
  }
  list(index = as.integer(idx), value = value)
}

## Groups of the sparse group LASSO: one group per block (l, m), which D12
## keeps contiguous, plus the group of the level terms, which is left
## unpenalized by zero penalty factors (sparsegl does not rescale them).
wafc_groups <- function(design) {
  nvars <- design[["nvars"]]
  grp <- integer(nvars)
  grp[design[["unpenalized"]]] <- 1L
  blocks <- design[["blocks"]]
  for (b in seq_along(blocks)) grp[blocks[[b]]] <- 1L + b
  sizes <- as.integer(tabulate(grp, nbins = 1L + length(blocks)))
  pf_group <- sqrt(sizes)
  pf_group[1L] <- 0
  pf_sparse <- rep_len(1, nvars)
  pf_sparse[design[["unpenalized"]]] <- 0
  list(group = grp, pf_group = pf_group, pf_sparse = pf_sparse,
       sizes = sizes, penalized = 1L + seq_along(blocks),
       names = c("(levels)", names(blocks)))
}

## Level terms c_l of the model along the path, with the intercept of the
## engine folded into the constant covariate.
wafc_levels <- function(beta, a0, design, carrier) {
  unp <- design[["unpenalized"]]
  cc <- as.matrix(beta[unp, , drop = FALSE])
  if (!is.na(carrier[["index"]])) {
    row <- match(carrier[["index"]], unp)
    cc[row, ] <- cc[row, ] + a0 / carrier[["value"]]
  }
  rownames(cc) <- design[["xnames"]]
  cc
}

## The call the engine records. Reached through do.call(), glmnet and
## sparsegl store their call with every argument evaluated, so the engine
## object carried a second copy of the design (half of each saved fit of
## wafc/scripts/05-sondagem-aplicacao.R) and printing it deparsed the whole
## matrix. Nothing reads the call back: the path is interpolated by
## wafc_raw_coef() and never by the engine with exact = TRUE. The data become
## the symbols Z and y, and every other argument keeps its name, with its
## value when it is short.
wafc_engine_call <- function(fun, args) {
  a <- args
  a[["x"]] <- quote(Z)
  a[["y"]] <- quote(y)
  for (nm in setdiff(names(a), c("x", "y"))) {
    v <- a[[nm]]
    if (!(is.list(v) || (is.atomic(v) && length(v) <= 10L))) {
      a[[nm]] <- as.symbol(nm)
    }
  }
  as.call(c(list(fun), a))
}

## Least squares on the level terms alone, written into the path points at
## which every penalized coefficient is zero. The constant covariate stays
## at zero and the intercept carries its level, which is the convention of
## both engines (note (i) at the top of the file).
wafc_fix_null_point <- function(beta, a0, design, carrier, y, intercept,
                                pen_idx) {
  null_pt <- which(Matrix::colSums(beta[pen_idx, , drop = FALSE] != 0) == 0)
  if (length(null_pt) == 0L) return(list(beta = beta, a0 = a0))
  ## the free columns of the blocks (E9.2a) are unpenalized too
  unp <- c(design[["unpenalized"]], wafc_free(design))
  free <- setdiff(unp, carrier[["index"]])
  W <- as.matrix(design[["Z"]][, free, drop = FALSE])
  if (intercept) W <- cbind(`(Intercept)` = 1, W)
  cf <- if (ncol(W) == 0L) numeric(0) else {
    qrW <- qr(W)
    v <- qr.coef(qrW, y)
    v[is.na(v)] <- 0
    v
  }
  a0_new <- if (intercept) cf[[1L]] else 0
  b_new <- if (intercept) cf[-1L] else cf
  for (k in null_pt) {
    beta[unp, k] <- 0
    if (length(free)) beta[free, k] <- b_new
    a0[k] <- a0_new
  }
  list(beta = beta, a0 = a0)
}

## Coefficients in the parametrisation of the engines: first row the
## intercept, then the nvars columns of the design. The path is the
## corrected one stored in the object, so the interpolation cannot be
## delegated to the engine; the rule is the linear interpolation in lambda
## of glmnet's internal lambda.interp, read and rewritten here (the same
## rule this project applies to wall(), docs/instrucoes.md section 6).
wafc_raw_coef <- function(object, s = NULL) {
  if (!inherits(object, "wafc")) {
    stop("'object' must be an object returned by wafc().", call. = FALSE)
  }
  cf <- rbind(object[["a0"]], as.matrix(object[["beta"]]))
  rownames(cf) <- c("(Intercept)", colnames(object[["design"]][["Z"]]))
  if (is.null(s)) {
    colnames(cf) <- paste0("s", seq_along(object[["lambda"]]) - 1L)
    return(cf)
  }
  if (!is.numeric(s) || length(s) == 0L || any(!is.finite(s)) || any(s < 0)) {
    stop("'s' must be a vector of non-negative finite values.", call. = FALSE)
  }
  ip <- wafc_lambda_interp(object[["lambda"]], as.numeric(s))
  out <- cf[, ip[["left"]], drop = FALSE] * rep(ip[["frac"]], each = nrow(cf)) +
    cf[, ip[["right"]], drop = FALSE] * rep(1 - ip[["frac"]], each = nrow(cf))
  dimnames(out) <- list(rownames(cf), paste0("s", seq_along(s) - 1L))
  out
}

## Neighbours and weights of the linear interpolation of the path at the
## penalty levels 's', which are truncated to the range of the path.
wafc_lambda_interp <- function(lambda, s) {
  k <- length(lambda)
  if (k == 1L) {
    return(list(left = rep(1L, length(s)), right = rep(1L, length(s)),
                frac = rep(1, length(s))))
  }
  s <- pmin(pmax(s, min(lambda)), max(lambda))
  ## both mapped to [0, 1] with the path decreasing, as in lambda.interp
  span <- lambda[1L] - lambda[k]
  sfrac <- (lambda[1L] - s) / span
  lfrac <- (lambda[1L] - lambda) / span
  coord <- stats::approx(lfrac, seq_along(lfrac), sfrac)[["y"]]
  left <- as.integer(floor(coord))
  right <- as.integer(ceiling(coord))
  frac <- (sfrac - lfrac[right]) / (lfrac[left] - lfrac[right])
  frac[left == right] <- 1
  frac[abs(lfrac[left] - lfrac[right]) < .Machine[["double.eps"]]] <- 1
  list(left = left, right = right, frac = frac)
}
