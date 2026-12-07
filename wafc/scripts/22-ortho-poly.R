## Probe E11.1e (question 127): the free columns of the polynomial term
## orthogonalized against the wavelets of the block,
##     q_k = Q_J B_k / ||Q_J B_k||,  k = 1..d,
## with B_k the Bernoulli polynomials and Q_J = I - Pi_J (Pi_J the L_2[0,1]
## projection on W_J, the 2^J - 1 periodized wavelets of the block), against
## the shifted Legendre columns of wafc/R/design.R (poly = d). Both span
## P^0_d + W_J; only the free columns change, the penalized ones do not.
## The prototype replaces wafc_wbasis() in the session of a child process
## after the WAFC code is loaded; wafc/R/ is not changed.
##
##   Rscript --vanilla wafc/scripts/22-ortho-poly.R span          (step 1)
##   Rscript --vanilla wafc/scripts/22-ortho-poly.R const         (step 2)
##   Rscript --vanilla wafc/scripts/22-ortho-poly.R fit [workers] [one|d0]
##   Rscript --vanilla wafc/scripts/22-ortho-poly.R sample   (sample Gram)
##   Rscript --vanilla wafc/scripts/22-ortho-poly.R read          (step 3)
##
## From the root of wafc-draft. Writes wafc/cache/e111e/: span.csv,
## const.csv, units/*.rds, status/*.csv, fit.csv, done.
##
## span   one training sample (trend, n = 500, replicate 1): unpenalized
##        least squares on the whole design with each set of free columns,
##        J = 3, 4, 5, d = 1, 2, 3; the fitted values must agree to 1e-8.
##        Also the cosine of q_k with the wavelets on the quadrature grid
##        and in the sample, and the quadrature check of the basis.
## const  the design constant in L_2[0,1], without WaveBased (the
##        coefficient computation of P2 in derivations/check/
##        10-termo-polinomial.R: samples at the centroids of the level
##        Kf = 20, periodized DWT with the Daublet 8 of wavethresh), J = 3..9,
##        d = 1, 2, 3: for each design, lambda_min of the normalized Gram of
##        the free columns, the largest cosine between their span and W_J,
##        and lambda_min of the Gram of the whole block (free + wavelets).
## fit    the rows "wafc.poly" (d = 1) and "wafc.poly2" (d = 2) of the gate
##        G2 (config/gate2.yaml: grid, folds, thresholds, seeds), cells
##        trend and trend.inhom at n = 500 and 1000, replicates 1 to 3, and
##        smooth at n = 1000 with d = 2, each with the Legendre columns and
##        with the q_k. Each unit runs in its own callr child.

root <- normalizePath(".")
if (!file.exists(file.path(root, "wafc", "R", "design.R"))) {
  stop("run from the root of wafc-draft")
}
out <- file.path(root, "wafc", "cache", "e111e")
dir.create(file.path(out, "units"), recursive = TRUE, showWarnings = FALSE)
dir.create(file.path(out, "status"), showWarnings = FALSE)
args <- commandArgs(trailingOnly = TRUE)
mode <- if (length(args)) args[1L] else "span"
renvlib <- Sys.glob(file.path(root, "wafc-studies", "renv", "library",
                              "*", "R-*", "*"))
stopifnot(length(renvlib) == 1L)

## ---------------------------------------------------------------------------
## The prototype: installed in a child, after load_wafc_code()
## ---------------------------------------------------------------------------

## Bernoulli polynomials B_1..B_d on [0, 1] (degree <= 3: d < N = 4).
proto_bernoulli <- function(u, d) {
  B <- cbind(u - 1 / 2, u^2 - u + 1 / 6, u^3 - 3 * u^2 / 2 + u / 2)
  B[, seq_len(d), drop = FALSE]
}

## Replaces wafc_wbasis() in the global environment: the d free columns of
## a block become q_k = (B_k - Psi M_k') / ||.||, with M = <B_k, psi_jk>
## computed by the midpoint rule on G points with the same evaluation of
## the basis (the same table) as the design. Returns the original.
proto_install <- function(G = 2^15) {
  orig <- get("wafc_wbasis", envir = globalenv())
  cache <- new.env()
  proj <- function(obj, J, d) {
    key <- paste(J, d, obj[["family"]], obj[["filter.size"]],
                 obj[["prec.wavelet"]], is.null(obj[["wavelet.table"]]))
    if (is.null(cache[[key]])) {
      o <- obj; o[["poly"]] <- 0L; o[["sparse"]] <- FALSE
      ug <- (seq_len(G) - 0.5) / G
      Bg <- orig(ug, o, J)
      Pg <- proto_bernoulli(ug, d)
      M <- crossprod(Pg, Bg) / G
      R <- Pg - Bg %*% t(M)
      cache[[key]] <- list(M = M, nrm = sqrt(colMeans(R^2)),
                           cos = max(abs(crossprod(R, Bg) / G) /
                                       sqrt(colMeans(R^2))),
                           orth = max(abs(crossprod(Bg) / G -
                                            diag(ncol(Bg)))))
    }
    cache[[key]]
  }
  new <- function(u, obj, J) {
    d <- if (is.null(obj[["poly"]])) 0L else obj[["poly"]]
    if (d == 0L) return(orig(u, obj, J))
    o <- obj; o[["poly"]] <- 0L; o[["sparse"]] <- FALSE
    B <- orig(u, o, J)
    pr <- proj(obj, J, d)
    Q <- sweep(proto_bernoulli(u, d) - B %*% t(pr[["M"]]), 2,
               pr[["nrm"]], "/")
    B <- cbind(Q, B)
    if (isTRUE(obj[["sparse"]])) Matrix::Matrix(B, sparse = TRUE) else B
  }
  assign("wafc_wbasis", new, envir = globalenv())
  assign("proto_proj", proj, envir = globalenv())
  invisible(orig)
}

## The session of the compendium in a child (as wafc/scripts/20-s2-gamad.R).
child_session <- function(root) {
  setwd(file.path(root, "wafc-studies"))
  source(file.path("scripts", "00_setup.R"))
  cfg <- study_config(file.path("config", "gate2.yaml"))
  load_wafc_code(cfg)
  cfg
}

in_child <- function(fun, args, timeout = 3600) {
  callr::r(fun, args = args, timeout = timeout,
           libpath = c(renvlib, .Library),
           system_profile = FALSE, user_profile = FALSE,
           env = c(callr::rcmd_safe_env(), OMP_NUM_THREADS = "1",
                   OPENBLAS_NUM_THREADS = "1", MKL_NUM_THREADS = "1"))
}

## ---------------------------------------------------------------------------
## Step 1: the span
## ---------------------------------------------------------------------------

span_child <- function(root, out, child_session, proto_install,
                       proto_bernoulli) {
  cfg <- child_session(root)
  assign("proto_bernoulli", proto_bernoulli, envir = globalenv())
  n <- 500L; cell <- "trend"; rep <- 1L
  cl <- cfg[["cells"]][[cell]]
  st <- unit_settings(cfg, cl, n, "wafc.poly2", rep)
  tn <- size_tuning(cfg, n)
  tab <- basis_tables(cfg, n)[[1L]]
  ctx <- replicate_context(cfg, cl, n, rep, st[["seeds"]], tn, tab)
  x <- ctx[["train"]][["x"]]; u <- ctx[["train"]][["u"]]
  y <- ctx[["train"]][["y"]]
  orig <- get("wafc_wbasis", envir = globalenv())
  res <- NULL
  for (d in 1:3) for (J in 3:5) {
    assign("wafc_wbasis", orig, envir = globalenv())
    dl <- wafc_design(x, u, J = J, poly = d, wavelet.table = tab,
                      sparse = "never")
    proto_install()
    dq <- wafc_design(x, u, J = J, poly = d, wavelet.table = tab,
                      sparse = "never")
    pr <- proto_proj(dq, J, d)
    stopifnot(identical(dl[["free"]], dq[["free"]]),
              identical(dl[["blocks"]], dq[["blocks"]]))
    fl <- lm.fit(cbind(1, as.matrix(dl[["Z"]])), y)
    fq <- lm.fit(cbind(1, as.matrix(dq[["Z"]])), y)
    ## the cosine of each q column with the wavelets of its block, in the
    ## sample (uncentred, as the columns enter the design)
    Zq <- as.matrix(dq[["Z"]])
    cs <- 0
    for (b in dq[["blocks"]]) {
      fr <- intersect(b, dq[["free"]]); wv <- setdiff(b, fr)
      A <- Zq[, fr, drop = FALSE]; W <- Zq[, wv, drop = FALSE]
      C <- crossprod(A, W) / outer(sqrt(colSums(A^2)), sqrt(colSums(W^2)))
      cs <- max(cs, abs(C))
    }
    res <- rbind(res, data.frame(
      d = d, J = J, ncol = ncol(Zq) + 1L, rank_leg = fl[["rank"]],
      rank_q = fq[["rank"]],
      dfit = max(abs(fl[["fitted.values"]] - fq[["fitted.values"]])),
      cos_grid = pr[["cos"]], cos_sample = cs, quad_orth = pr[["orth"]]))
  }
  res
}

## ---------------------------------------------------------------------------
## Step 2: the design constant (coefficients, without WaveBased)
## ---------------------------------------------------------------------------

const_run <- function(root) {
  local({
    ex <- parse(file.path(root, "wafc", "R", "design.R"))
    hit <- Filter(function(e) is.call(e) &&
                    identical(e[[1L]], as.name("<-")) &&
                    identical(e[[2L]], as.name("wafc_legendre")), as.list(ex))
    eval(hit[[1L]], envir = globalenv())
  })
  h <- wavethresh::filter.select(4, family = "DaubExPhase")$H
  L <- length(h)
  g <- (-1)^(0:(L - 1)) * rev(h)
  dwt_per <- function(x) {
    det <- list(); a <- x
    while (length(a) > 1L) {
      n <- length(a); m <- n / 2; base <- 2 * (0:(m - 1))
      aa <- numeric(m); dd <- numeric(m)
      for (k in 0:(L - 1)) {
        v <- a[(base + k) %% n + 1]
        aa <- aa + h[k + 1] * v; dd <- dd + g[k + 1] * v
      }
      det[[as.character(log2(m))]] <- dd
      a <- aa
    }
    det
  }
  mu1 <- sum((0:(L - 1)) * h) / sqrt(2)
  Kf <- 20
  x <- (((0:(2^Kf - 1)) + mu1) / 2^Kf) %% 1
  ## coefficients of every level, for P_1..P_3 (Legendre) and B_1..B_3
  basis <- list(leg = wafc_legendre(x, 3), ber = proto_bernoulli(x, 3))
  co <- lapply(basis, function(P) lapply(1:3, function(k)
    dwt_per(2^(-Kf / 2) * P[, k])))
  gram <- function(cl, lev) {
    d <- length(cl)
    V <- sapply(cl, function(c) unlist(c[lev]))
    if (d == 1L) V <- matrix(V, ncol = 1L)
    crossprod(V)
  }
  lmin <- function(A) min(eigen(A, symmetric = TRUE, only.values = TRUE)$values)
  res <- NULL
  for (d in 1:3) for (J in 3:9) {
    lo <- as.character(0:(J - 1)); hi <- as.character(J:(Kf - 1))
    ## Legendre (wafc today): free columns P_k, orthonormal. With
    ## Tq = Gram of Q_J P_k = I - M M', the block Gram [[I, M], [M', I]]
    ## has lambda_min = 1 - sqrt(1 - mu_J), mu_J = lambda_min(Tq), and the
    ## largest cosine between span{P_k} and W_J is sqrt(1 - mu_J).
    Tq <- gram(co$leg[1:d], hi)
    mu <- lmin(Tq)
    res <- rbind(res, data.frame(
      design = "legendre", d = d, J = J, lmin_free = 1,
      cos_max = sqrt(1 - mu), lmin_block = mu / (1 + sqrt(1 - mu))))
    ## q_k: free columns Q_J B_k / ||Q_J B_k||, orthogonal to W_J; the
    ## block Gram is diag(Gbar, I); "q.leg" is the same with Q_J P_k
    for (b in c("ber", "leg")) {
      T2 <- gram(co[[b]][1:d], hi)
      Gb <- T2 / sqrt(outer(diag(T2), diag(T2)))
      lb <- lmin(Gb)
      res <- rbind(res, data.frame(
        design = if (b == "ber") "q" else "q.leg", d = d, J = J,
        lmin_free = lb, cos_max = 0, lmin_block = min(lb, 1)))
    }
  }
  res
}

## ---------------------------------------------------------------------------
## Step 3: the fits
## ---------------------------------------------------------------------------

fit_child <- function(root, out, cell, n, d, design, rep, child_session,
                      proto_install, proto_bernoulli) {
  cfg <- child_session(root)
  assign("proto_bernoulli", proto_bernoulli, envir = globalenv())
  if (design == "q") proto_install()
  method <- c("wafc", "wafc.poly", "wafc.poly2")[d + 1L]
  res <- run_unit(cfg, cell, n, method, rep, basis_tables(cfg, n),
                  code_provenance(cfg))
  res[["rows"]][["design"]] <- design
  res[["rows"]][["d"]] <- d
  saveRDS(res[["rows"]], file.path(out, "units",
          sprintf("%s_n%d_d%d_%s_rep%d.rds", cell, n, d, design, rep)))
  res[["elapsed"]]
}

## The sample counterpart of step 2 (added after the failed unit of step 3):
## the training samples of trend, replicate 1, n = 500 and 1000, J = 2..8;
## for the blocks of the constant covariate X_1 = 1, lambda_min of the
## normalized sample Gram of the free columns, and of the whole block.
sample_child <- function(root, child_session, proto_install,
                         proto_bernoulli) {
  cfg <- child_session(root)
  assign("proto_bernoulli", proto_bernoulli, envir = globalenv())
  orig <- get("wafc_wbasis", envir = globalenv())
  lmin <- function(A) {
    A <- A / rep(sqrt(colSums(A^2)), each = nrow(A))
    min(eigen(crossprod(A), symmetric = TRUE, only.values = TRUE)$values)
  }
  res <- NULL
  for (n in c(500L, 1000L)) {
    cl <- cfg[["cells"]][["trend"]]
    st <- unit_settings(cfg, cl, n, "wafc.poly2", 1L)
    tab <- basis_tables(cfg, n)[[1L]]
    ctx <- replicate_context(cfg, cl, n, 1L, st[["seeds"]],
                             size_tuning(cfg, n), tab)
    x <- ctx[["train"]][["x"]]; u <- ctx[["train"]][["u"]]
    for (d in 1:2) for (J in 2:8) for (des in c("legendre", "q")) {
      assign("wafc_wbasis", orig, envir = globalenv())
      if (des == "q") proto_install()
      ds <- wafc_design(x, u, J = J, poly = d, wavelet.table = tab,
                        sparse = "never")
      Z <- as.matrix(ds[["Z"]])
      bl <- ds[["blocks"]][seq_len(ncol(u))]        # X_1 = 1
      lf <- min(sapply(bl, function(b) lmin(Z[, intersect(b, ds[["free"]]),
                                               drop = FALSE])))
      lb <- min(sapply(bl, function(b) lmin(Z[, b, drop = FALSE])))
      res <- rbind(res, data.frame(n = n, d = d, J = J, design = des,
                                   lmin_free = lf, lmin_block = lb))
    }
  }
  res
}

if (mode == "sample") {
  r <- in_child(sample_child, list(root, child_session, proto_install,
                                   proto_bernoulli))
  write.csv(r, file.path(out, "sample.csv"), row.names = FALSE)
  w <- reshape(r, idvar = c("n", "d", "J"), timevar = "design",
               direction = "wide")
  num <- vapply(w, is.double, TRUE)
  w[num] <- lapply(w[num], signif, 3)
  print(w, row.names = FALSE)
} else if (mode == "span") {
  t0 <- proc.time()[["elapsed"]]
  r <- in_child(span_child, list(root, out, child_session, proto_install,
                                 proto_bernoulli))
  write.csv(r, file.path(out, "span.csv"), row.names = FALSE)
  print(transform(r, dfit = signif(dfit, 3), cos_grid = signif(cos_grid, 3),
                  cos_sample = signif(cos_sample, 3),
                  quad_orth = signif(quad_orth, 3)), row.names = FALSE)
  ok <- all(r$dfit < 1e-8 & r$rank_leg == r$rank_q)
  cat(sprintf("span: %s (%.0f s)\n", if (ok) "OK" else "DIVERGE",
              proc.time()[["elapsed"]] - t0))
} else if (mode == "const") {
  r <- const_run(root)
  write.csv(r, file.path(out, "const.csv"), row.names = FALSE)
  w <- reshape(r[, c("design", "d", "J", "lmin_block")], idvar = c("d", "J"),
               timevar = "design", direction = "wide")
  names(w) <- sub("lmin_block.", "", names(w))
  w$cos_leg <- r$cos_max[r$design == "legendre"]
  print(transform(w, legendre = signif(legendre, 3), q = round(q, 4),
                  q.leg = signif(q.leg, 3), cos_leg = round(cos_leg, 6)),
        row.names = FALSE)
  for (d in 1:3) {
    s <- w[w$d == d & w$J >= 4, ]
    cat(sprintf("d = %d: slope log2 lmin(Legendre) = %.3f (expected %d); ",
                d, coef(lm(log2(legendre) ~ J, s))[2], -(2 * d - 1)),
        sprintf("q: %.4f to %.4f\n", min(s$q), max(s$q)))
  }
} else if (mode == "fit") {
  workers <- if (length(args) > 1L) as.integer(args[2L]) else 6L
  units <- rbind(
    expand.grid(cell = c("trend", "trend.inhom"), n = c(500L, 1000L),
                d = 1:2, stringsAsFactors = FALSE),
    data.frame(cell = "smooth", n = 1000L, d = 2L))
  units <- merge(units, expand.grid(design = c("legendre", "q"), rep = 1:3,
                                    stringsAsFactors = FALSE), by = NULL)
  ## d0: the periodic WAFC of the production (no polynomial term), as the
  ## reference for the mechanism (added after the first reading)
  if (length(args) > 2L && args[3L] == "d0") units <- merge(
    expand.grid(cell = c("trend", "trend.inhom"), n = c(500L, 1000L), d = 0L,
                stringsAsFactors = FALSE),
    expand.grid(design = "legendre", rep = 1:3, stringsAsFactors = FALSE),
    by = NULL)
  if (length(args) > 2L && args[3L] == "one") units <- units[
    units$cell == "trend" & units$n == 1000L & units$d == 2L &
      units$rep == 1L, ]
  units <- units[order(-units$n, units$rep), ]
  done <- file.exists(file.path(out, "units", with(units, sprintf(
    "%s_n%d_d%d_%s_rep%d.rds", cell, n, d, design, rep))))
  units <- units[!done, ]
  unlink(file.path(out, "done"))
  one <- function(i) {
    u <- units[i, ]
    id <- sprintf("%s_n%d_d%d_%s_rep%d", u$cell, u$n, u$d, u$design, u$rep)
    t0 <- proc.time()[["elapsed"]]
    r <- try(in_child(fit_child, list(root, out, u$cell, u$n, u$d, u$design,
                                      u$rep, child_session, proto_install,
                                      proto_bernoulli), timeout = 1800),
             silent = TRUE)
    wall <- proc.time()[["elapsed"]] - t0
    st <- if (inherits(r, "try-error")) "error" else "done"
    msg <- if (st == "error") substr(gsub("\\s+", " ", r[1L]), 1, 300) else ""
    s <- cbind(u, status = st, wall = round(wall, 1), msg = msg)
    write.csv(s, file.path(out, "status", paste0(id, ".csv")),
              row.names = FALSE)
    message(sprintf("[e111e] %s: %s %.1f s", id, st, wall))
    s
  }
  parallel::mclapply(seq_len(nrow(units)), one, mc.cores = workers,
                     mc.preschedule = FALSE)
  writeLines(format(Sys.time()), file.path(out, "done"))
} else if (mode == "read") {
  f <- list.files(file.path(out, "units"), full.names = TRUE)
  rows <- do.call(rbind, lapply(f, function(p) {
    r <- readRDS(p)
    r[, intersect(c("cell", "n", "rep", "method", "design", "d", "rmse_f",
                    "ise", "n_true", "n_false", "J", "time"), names(r))]
  }))
  rows$rule <- sub(".*\\.", "", rows$method)
  write.csv(rows, file.path(out, "fit.csv"), row.names = FALSE)
  key <- c("cell", "n", "d", "rule", "rep")
  L <- rows[rows$design == "legendre", ]; Q <- rows[rows$design == "q", ]
  m <- merge(L, Q, by = key, suffixes = c(".l", ".q"))
  m$ratio <- (m$rmse_f.q / m$rmse_f.l)^2
  m <- m[order(m$cell, m$n, m$d, m$rule, m$rep), ]
  write.csv(m, file.path(out, "paired.csv"), row.names = FALSE)
  agg <- aggregate(cbind(ratio, mse.l = rmse_f.l^2, mse.q = rmse_f.q^2,
                         J.l, J.q, tp.l = n_true.l, tp.q = n_true.q,
                         fp.l = n_false.l, fp.q = n_false.q,
                         t.l = time.l, t.q = time.q) ~ cell + n + d + rule,
                   data = m, FUN = mean)
  agg$rmin <- aggregate(ratio ~ cell + n + d + rule, m, min)$ratio
  agg$rmax <- aggregate(ratio ~ cell + n + d + rule, m, max)$ratio
  num <- vapply(agg, is.numeric, TRUE)
  agg[num] <- lapply(agg[num], function(v) signif(v, 3))
  print(agg, row.names = FALSE)
} else {
  stop("mode: span, const, fit or read")
}

## The reading against the periodic WAFC (d = 0): mean MSE of f over the
## replicates, rule cv1se, and the ratio of each arm to d = 0. Runs after
## "read" (it uses fit.csv).
if (mode == "read" && file.exists(file.path(out, "fit.csv"))) {
  rows <- read.csv(file.path(out, "fit.csv"))
  rows <- rows[rows$rule == "cv1se" & !is.na(rows$rmse_f), ]
  rows$arm <- ifelse(rows$d == 0, "d0", paste0(substr(rows$design, 1, 1),
                                               rows$d))
  ok <- ave(rows$rep, rows$cell, rows$n, rows$rep, FUN = length) ==
    max(ave(rows$rep, rows$cell, rows$n, rows$rep, FUN = length))
  rows$mse <- rows$rmse_f^2
  a <- aggregate(mse ~ cell + n + arm, rows[ok, ], mean)
  w <- reshape(a, idvar = c("cell", "n"), timevar = "arm", direction = "wide")
  names(w) <- sub("mse.", "", names(w))
  for (v in setdiff(names(w), c("cell", "n", "d0"))) {
    w[[paste0(v, "/d0")]] <- round(w[[v]] / w[["d0"]], 3)
  }
  w <- w[w$cell != "smooth", ]
  num <- vapply(w, is.double, TRUE)
  w[num] <- lapply(w[num], signif, 3)
  cat("\nmean MSE(f), cv1se, replicates complete in every arm; ratio to d = 0\n")
  print(w, row.names = FALSE)
}
