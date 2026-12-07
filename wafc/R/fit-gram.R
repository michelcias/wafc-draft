## wafc/R/fit-gram.R -- the block LASSO of decision D44 on the Gram matrix
## (step E11.3b; design in docs/desenho-E11.3.md, approved as D133).
##
## grpreg reads the data only through X_j' r. With G = X'X and c = X'y that
## is c_j - (G b)_j, so the group descent of its C code (gdfit_gaussian,
## grpreg 3.6.0) runs on G alone and the cost of one iteration no longer
## depends on n. The Gram of the training rows of a fold is the Gram of the
## sample minus the Gram of the held-out rows, so the whole cross-validation
## takes one pass over the data. This file reproduces grpreg step by step:
## standardization (divisor n), the order and the orthonormalization of the
## chunks (newXG), the penalty path (setupLambda), the 1e-5 added to its
## first point when there are unpenalized columns, the iteration with its
## strong and rest sets and its stopping rule maxChange <= eps * sd(y) on
## the orthonormalized scale, the way back to the scale of the design, and
## the folds and the losses of cv.grpreg(). The only difference is the basis
## of each chunk, here the eigenvectors of its Gram instead of the SVD of its
## columns: the group update is invariant to a rotation within the chunk, so
## the iterates are the same.
##
## What this file does not do goes back to grpreg, with the reason in the
## object: a design with no unpenalized column left, a chunk without full
## rank, and a Gram above wafc_gram_max_bytes.

## Largest Gram this engine forms, and largest set of fold Grams it keeps
## (above the second, each one is formed again when its fold is fitted).
wafc_gram_max_bytes <- 2e9
wafc_gram_keep_bytes <- 256e6

## Smallest eigenvalue of the Gram of a standardized chunk, relative to the
## largest, below which the chunk is read as rank deficient. The Gram cannot
## resolve the singular values grpreg keeps (above 1e-10), so the test is
## conservative and sends the design to grpreg.
wafc_gram_rank_tol <- 1e-10

## Whether the Gram is the engine of a design: "auto" takes it only for a
## large sample relative to the number of columns (decision D133), so that
## every fit below those sizes is the one of grpreg.
wafc_use_gram <- function(engine, design) {
  engine <- match.arg(engine, c("auto", "grpreg", "gram"))
  if (engine != "auto") return(engine == "gram")
  n <- design[["n"]]
  n >= 5000 && n >= 10 * ncol(design[["Z"]])
}

wafc_gram_fallback <- function(reason) {
  structure(list(reason = reason), class = "wafc_gram_fallback")
}

## The block LASSO of one design on its Gram. Without 'foldid', the fit in
## the form of grpreg() (beta, lambda, iter, group.multiplier); with it, the
## list of cv.grpreg() that wafc_cv_block() reads (cve, cvse, lambda,
## lambda.min, min, fold, fit and, with returnY, Y). A "wafc_gram_fallback"
## when the design has to go to grpreg.
wafc_fit_gram <- function(design, y, foldid = NULL, lambda = NULL,
                          nlambda = 100L, lambda.min.ratio = NULL,
                          block.size = NULL, thresh = NULL, maxit = NULL,
                          returnY = FALSE) {
  Z <- design[["Z"]]
  n <- nrow(Z)
  P <- ncol(Z)
  if (8 * P^2 > wafc_gram_max_bytes) {
    return(wafc_gram_fallback("Gram too large"))
  }
  group <- wafc_block_groups(design, block.size)[["group"]]
  if (is.null(thresh)) thresh <- eval(formals(grpreg::grpreg)[["eps"]])
  maxit <- if (is.null(maxit)) wafc_grpreg_default("max.iter") else
    as.integer(maxit)

  ## ---- one pass over the data: columns centred at their means, so that
  ## no Gram is the difference of two large numbers
  mu <- as.numeric(Matrix::colMeans(Z))
  ybar <- mean(y)
  yc <- y - ybar
  rows <- if (is.null(foldid)) list(seq_len(n)) else
    split(seq_len(n), factor(foldid, levels = seq_len(max(foldid))))
  centred <- function(i) {
    X <- if (length(i) == n) as.matrix(Z) else
      as.matrix(Z[i, , drop = FALSE])
    X - rep(mu, each = nrow(X))
  }
  part <- function(i) {
    X <- centred(i)
    list(G = crossprod(X), h = drop(crossprod(X, yc[i])), s = colSums(X))
  }
  keep <- !is.null(foldid) &&
    8 * P^2 * length(rows) <= wafc_gram_keep_bytes
  kept <- vector("list", length(rows))
  tot <- list(G = 0, h = 0, s = 0)
  for (k in seq_along(rows)) {
    pk <- part(rows[[k]])
    tot <- list(G = tot[["G"]] + pk[["G"]], h = tot[["h"]] + pk[["h"]],
                s = tot[["s"]] + pk[["s"]])
    if (keep) kept[[k]] <- pk
  }
  rm(pk)

  ## ---- the fit on the whole sample
  xg <- wafc_gram_xg(tot[["G"]], tot[["h"]], tot[["s"]], sum(yc), sum(yc^2),
                     n, group, m = NULL)
  if (inherits(xg, "wafc_gram_fallback")) return(xg)
  if (is.null(lambda)) {
    lambda <- wafc_gram_lambda(xg, nlambda, lambda.min.ratio, Z)
    lam.max <- lambda[1L]
  } else {
    lam.max <- -1
  }
  full <- wafc_gram_path(xg, lambda, lam.max, thresh, maxit, warn = TRUE)
  b <- wafc_gram_back(xg, full[["beta"]], P)
  ## the intercept on the scale of the raw response and columns
  beta <- rbind(ybar + b[["a0"]] - drop(crossprod(mu, b[["beta"]])),
                b[["beta"]])
  lam <- full[["lambda"]]
  names_z <- colnames(Z)
  if (is.null(names_z)) names_z <- paste0("V", seq_len(P))
  dimnames(beta) <- list(c("(Intercept)", names_z), round(lam, digits = 4))
  fit <- structure(list(beta = beta, lambda = lam, iter = full[["iter"]],
                        group.multiplier = xg[["m"]],
                        deviance = full[["loss"]], n = n,
                        penalty = "grLasso", family = "gaussian"),
                   class = "wafc_gram")
  if (is.null(foldid)) return(fit)

  ## ---- the folds, as cv.grpreg() runs them: each one fits the matrix
  ## standardized and orthonormalized on the whole sample, at its path
  nfolds <- max(foldid)
  L <- length(lam)
  E <- matrix(NA_real_, n, L)
  Y <- if (returnY) E else NULL
  for (k in seq_len(nfolds)) {
    out <- rows[[k]]
    pk <- if (keep) kept[[k]] else part(out)
    tr <- wafc_gram_apply(tot[["G"]] - pk[["G"]], tot[["h"]] - pk[["h"]],
                          tot[["s"]] - pk[["s"]], xg)
    yk <- yc[-out]
    fx <- wafc_gram_xg(tr[["G"]], tr[["h"]], tr[["s"]], sum(yk), sum(yk^2),
                       length(yk), xg[["g"]], m = xg[["m"]])
    if (inherits(fx, "wafc_gram_fallback")) return(fx)
    fo <- wafc_gram_path(fx, lam, -1, thresh, maxit, warn = FALSE)
    bf <- wafc_gram_back(fx, fo[["beta"]], length(xg[["g"]]))
    W <- wafc_gram_back(xg, bf[["beta"]], P, intercept = FALSE)[["beta"]]
    nl <- ncol(W)
    nzw <- xg[["nz"]]
    eta <- centred(out)[, nzw, drop = FALSE] %*% W[nzw, , drop = FALSE]
    eta <- eta + rep(bf[["a0"]], each = length(out))
    E[out, seq_len(nl)] <- (yc[out] - eta)^2
    if (returnY) Y[out, seq_len(nl)] <- eta + ybar
  }
  ind <- which(colSums(!is.finite(E)) == 0L)
  E <- E[, ind, drop = FALSE]
  cve <- colMeans(E)
  imin <- which.min(cve)
  val <- list(cve = cve, cvse = apply(E, 2L, stats::sd) / sqrt(n),
              lambda = lam[ind], fit = fit, fold = foldid, min = imin,
              lambda.min = lam[ind][imin])
  if (returnY) val[["Y"]] <- Y[, ind, drop = FALSE]
  val
}

## newXG() on a Gram: from the cross products of p columns (G, their sums s,
## their products h with the response, whose sum and sum of squares are sy
## and yty) to the Gram of the standardized columns, the unpenalized group
## first and each chunk orthonormalized. 'group' labels the columns (0 the
## unpenalized ones); 'm' is NULL for the weights sqrt(size) of grpreg, or
## the weights of the chunks 1, 2, ... of 'group', as the folds receive them.
wafc_gram_xg <- function(G, h, s, sy, yty, n, group, m) {
  mu <- s / n
  ybar <- sy / n
  G <- G - n * tcrossprod(mu)
  h <- h - n * mu * ybar
  sc <- sqrt(pmax(diag(G), 0) / n)
  nz <- which(sc > 1e-6)
  nz <- nz[order(group[nz])]
  g <- group[nz]
  if (length(g) == 0L || g[1L] != 0L) {
    return(wafc_gram_fallback("no unpenalized column"))
  }
  labels <- unique(g[g > 0L])
  if (length(labels) == 0L) {
    return(wafc_gram_fallback("no penalized column"))
  }
  g <- match(g, labels, nomatch = 0L)
  G <- G[nz, nz, drop = FALSE] / tcrossprod(sc[nz])
  h <- h[nz] / sc[nz]
  chunks <- lapply(seq_along(labels), function(j) which(g == j))
  Tm <- vector("list", length(chunks))
  for (j in seq_along(chunks)) {
    ind <- chunks[[j]]
    ev <- eigen(G[ind, ind, drop = FALSE], symmetric = TRUE)
    d2 <- ev[["values"]]
    if (min(d2) <= wafc_gram_rank_tol * max(d2)) {
      return(wafc_gram_fallback("rank-deficient chunk"))
    }
    Tm[[j]] <- ev[["vectors"]] * rep(sqrt(n / d2), each = length(ind))
    ## the columns here, the rows after: never the dense product T' G T
    G[, ind] <- G[, ind, drop = FALSE] %*% Tm[[j]]
  }
  for (j in seq_along(chunks)) {
    ind <- chunks[[j]]
    G[ind, ] <- crossprod(Tm[[j]], G[ind, , drop = FALSE])
    h[ind] <- crossprod(Tm[[j]], h[ind])
  }
  m <- if (is.null(m)) sqrt(lengths(chunks)) else as.numeric(m)[labels]
  list(G = G, c = h, yty = yty - n * ybar^2, n = n, g = g,
       K0 = sum(g == 0L), chunks = chunks, T = Tm, m = m, nz = nz,
       scale = sc, center = mu, ybar = ybar)
}

## The cross products of the matrix X A, A the standardization and the
## orthonormalization of 'xg' (without its centring, which the next
## wafc_gram_xg() redoes), from those of X.
wafc_gram_apply <- function(G, h, s, xg) {
  nz <- xg[["nz"]]
  sc <- xg[["scale"]][nz]
  G <- G[nz, nz, drop = FALSE] / tcrossprod(sc)
  h <- h[nz] / sc
  s <- s[nz] / sc
  chunks <- xg[["chunks"]]
  Tm <- xg[["T"]]
  for (j in seq_along(chunks)) {
    ind <- chunks[[j]]
    G[, ind] <- G[, ind, drop = FALSE] %*% Tm[[j]]
  }
  for (j in seq_along(chunks)) {
    ind <- chunks[[j]]
    G[ind, ] <- crossprod(Tm[[j]], G[ind, , drop = FALSE])
    h[ind] <- crossprod(Tm[[j]], h[ind])
    s[ind] <- crossprod(Tm[[j]], s[ind])
  }
  list(G = G, h = h, s = s)
}

## Coefficients on the orthonormalized scale of 'xg' back to its p columns
## (unorthogonalize(), the order and unstandardize() of grpreg), with the
## intercept relative to the response and the columns 'xg' was given.
wafc_gram_back <- function(xg, B, p, intercept = TRUE) {
  chunks <- xg[["chunks"]]
  for (j in seq_along(chunks)) {
    ind <- chunks[[j]]
    B[ind, ] <- xg[["T"]][[j]] %*% B[ind, , drop = FALSE]
  }
  nz <- xg[["nz"]]
  beta <- matrix(0, p, ncol(B))
  beta[nz, ] <- B / xg[["scale"]][nz]
  a0 <- if (intercept) {
    xg[["ybar"]] - drop(crossprod(xg[["center"]], beta))
  } else {
    NULL
  }
  list(beta = beta, a0 = a0)
}

## setupLambda() on the Gram: the residual of the least squares fit on the
## unpenalized columns, and the largest weighted norm of the gradient of a
## chunk there. 'Z' is the design, read only for its dimensions by the
## default lambda.min of grpreg.
wafc_gram_lambda <- function(xg, nlambda, lambda.min.ratio, Z) {
  if (nlambda < 2) stop("nlambda must be at least 2", call. = FALSE)
  i0 <- seq_len(xg[["K0"]])
  b0 <- qr.coef(qr(xg[["G"]][i0, i0, drop = FALSE]), xg[["c"]][i0])
  b0[is.na(b0)] <- 0
  grad <- xg[["c"]] - drop(xg[["G"]][, i0, drop = FALSE] %*% b0)
  zmax <- vapply(seq_along(xg[["chunks"]]), function(j) {
    sqrt(sum(grad[xg[["chunks"]][[j]]]^2)) / xg[["m"]][j]
  }, 0)
  lmax <- max(zmax) / xg[["n"]]
  lmin <- if (is.null(lambda.min.ratio)) {
    eval(formals(grpreg::grpreg)[["lambda.min"]], list(X = Z))
  } else {
    lambda.min.ratio
  }
  if (lmin == 0) {
    c(exp(seq(log(lmax), log(0.001 * lmax), length.out = nlambda - 1)), 0)
  } else {
    exp(seq(log(lmax), log(lmin * lmax), length.out = nlambda))
  }
}

## One path of grpreg() on a Gram: the 1e-5 on the first level, the descent,
## the points never reached dropped, and the messages of grpreg().
wafc_gram_path <- function(xg, lambda, lam.max, eps, maxit, warn) {
  lambda[1L] <- lambda[1L] + 1e-5
  fit <- wafc_gd_gram(xg[["G"]], xg[["c"]], xg[["yty"]], xg[["n"]],
                      xg[["K0"]], xg[["chunks"]], lambda, lam.max, eps,
                      maxit, xg[["m"]])
  ind <- !is.na(fit[["iter"]])
  it <- fit[["iter"]][ind]
  if (it[1L] == maxit) {
    stop("Algorithm failed to converge for any values of lambda.",
         call. = FALSE)
  }
  if (warn && any(it == maxit)) {
    warning("Algorithm failed to converge for all values of lambda",
            call. = FALSE)
  }
  list(beta = fit[["beta"]][, ind, drop = FALSE], iter = it,
       lambda = lambda[ind], loss = fit[["loss"]][ind])
}

## The group descent of gdfit_gaussian() (grpreg 3.6.0, penalty grLasso,
## alpha = 1, a given path), with every X_j' r replaced by c_j - (G b)_j,
## q = G b being kept current. The first K0 columns are unpenalized and
## 'idx' lists the columns of each chunk. Same arguments of the stopping
## rule: maxChange <= eps * sd(y), the scans of the strong and rest sets
## with tolerance 1e-8, and 'maxit' counted over the whole path.
wafc_gd_gram <- function(G, c, yty, n, K0, idx, lam, lam_max, eps, maxit,
                         m) {
  p <- ncol(G)
  L <- length(lam)
  J <- length(idx)
  B <- matrix(0, p, L)
  loss <- numeric(L)
  iter <- integer(L)
  a <- numeric(p)
  q <- numeric(p)
  xTr <- numeric(J)
  e <- logical(J)
  Gi <- lapply(idx, function(ii) G[, ii, drop = FALSE])
  tol <- 1e-8
  sdy <- sqrt(yty / n)
  tot <- 0L
  scan <- function(g) {
    ii <- idx[[g]]
    sqrt(sum(((c[ii] - q[ii]) / n)^2))
  }
  for (l in seq_len(L)) {
    if (l > 1L) {
      a <- B[, l - 1L]
      if (tot == maxit) {
        iter[l:L] <- NA_integer_
        break
      }
    }
    b <- numeric(p)
    ## the sequential strong rule (ssr_glasso)
    cutoff <- if (l > 1L) {
      m * (2 * lam[l] - lam[l - 1L])
    } else if (lam_max > 0) {
      m * (2 * lam[l] - lam_max)
    } else {
      numeric(J)
    }
    e2 <- xTr + tol > cutoff
    repeat {
      repeat {
        repeat {
          iter[l] <- iter[l] + 1L
          tot <- tot + 1L
          mc <- 0
          for (j in seq_len(K0)) {
            sh <- (c[j] - q[j]) / n
            if (abs(sh) > mc) mc <- abs(sh)
            b[j] <- sh + a[j]
            q <- q + G[, j] * sh
          }
          for (g in which(e)) {
            ii <- idx[[g]]
            z <- (c[ii] - q[ii]) / n + a[ii]
            zn <- sqrt(sum(z^2))
            l1 <- lam[l] * m[g]
            len <- if (zn > l1) zn - l1 else 0
            if (len != 0 || a[ii[1L]] != 0) {
              b[ii] <- if (len != 0) len * z / zn else 0
              sh <- b[ii] - a[ii]
              mc <- max(mc, abs(sh))
              q <- q + drop(Gi[[g]] %*% sh)
            }
          }
          a <- b
          if (mc <= eps * sdy || tot >= maxit) break
        }
        v <- 0L
        for (g in which(!e & e2)) {
          xTr[g] <- scan(g)
          if (xTr[g] > lam[l] * m[g]) {
            e[g] <- TRUE
            v <- v + 1L
          }
        }
        if (v == 0L || tot >= maxit) break
      }
      v <- 0L
      for (g in which(!e2)) {
        xTr[g] <- scan(g)
        if (xTr[g] + tol > lam[l] * m[g]) {
          e[g] <- e2[g] <- TRUE
          v <- v + 1L
        }
      }
      if (v == 0L) {
        loss[l] <- yty - 2 * sum(b * c) + sum(b * q)
        break
      }
      if (tot >= maxit) break
    }
    B[, l] <- b
  }
  list(beta = B, loss = loss, iter = iter)
}
