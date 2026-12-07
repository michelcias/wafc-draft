## wafc/tests/test-threshold-competitors.R -- tests of the generic threshold
## on the blocks of step E9.1a (wafc/R/threshold-competitors.R). Run from
## the root of the repository:
##
##     Rscript -e 'testthat::test_file("wafc/tests/test-threshold-competitors.R")'
##
## Five tests carry the step, the ones its card names: (i) on the WAFC the
## block statistic N_lm is the norm of the coefficients of the block
## (Parseval), to a relative tolerance of 1e-6, for the whole fit and for
## every fold fit, up to J = 8; (ii) the folds of the GAM are refitted at
## the basis dimension k and the smoothing parameters sp of the whole fit;
## (iii) the group MCP on the B-spline sieve gives exact zeros; (iv) every
## new object answers predict(), beta(u), g(grid) and blocks; (v) on the
## WAFC the generic rules "cv1se" and "cv" keep the blocks
## wafc_threshold() keeps with the same rule. Two more check the
## B-spline refit against the fit it reads and the removal of a block as a
## centred component.

library(testthat)

local({
  cand <- c("wafc/R/load.R", "../R/load.R", "R/load.R")
  hit <- cand[file.exists(cand)]
  if (length(hit) == 0L) stop("Could not find wafc/R/load.R from ", getwd())
  source(hit[1L])
})

has <- function(pkg) requireNamespace(pkg, quietly = TRUE)

n <- 250L
p <- 3L
q <- 2L
dgp <- simulate_wafc(n, p = p, q = q, scenario = "smooth", seed = 20261205L,
                     snr = 4)
x0 <- dgp[["x"]]
u0 <- dgp[["u"]]
y0 <- dgp[["y"]]
folds <- rep_len(1:5, n)
grid0 <- cbind(seq(min(u0[, 1L]), max(u0[, 1L]), length.out = 64),
               seq(min(u0[, 2L]), max(u0[, 2L]), length.out = 64))

cv0 <- cv.wafc(x0, u0, y0, J = 2:4, foldid = folds, penalty = "block",
               threshold = "none")
ff0 <- wafc_threshold_folds(cv0)
prep0 <- wafc_gthr_prepare(cv0, x0, u0, y0, folds, fold.fits = ff0)

rel_err <- function(N, cn) {
  i <- cn > 0
  if (!any(i)) return(0)
  max(abs(N - cn)[i] / cn[i])
}

test_that("(i) N_lm is the norm of the wavelet coefficients (Parseval)", {
  cn <- wafc_thr_norms(prep0[["base"]][["b"]], prep0[["base"]][["design"]])
  expect_lt(rel_err(prep0[["N"]], cn), 1e-6)
  expect_true(all(prep0[["N"]][cn == 0] < 1e-12))
  for (k in seq_along(ff0[["fits"]])) {
    ck <- wafc_thr_norms(ff0[["fits"]][[k]][["b"]], prep0[["base"]][["design"]])
    expect_lt(rel_err(prep0[["fold.stats"]][[k]][["N"]], ck), 1e-6)
  }
  expect_lt(max(abs(prep0[["gbar"]])), 1e-10)
  ## the finest levels of the grid of the study, where the midpoint rule
  ## is hardest
  d <- simulate_wafc(500L, p = p, q = q, scenario = "inhomogeneous",
                     seed = 7L, snr = 3)
  for (J in 7:8) {
    cv <- cv.wafc(d$x, d$u, d$y, J = J, foldid = rep_len(1:5, 500L),
                  penalty = "block", threshold = "none")
    b <- wafc_thr_base(cv)
    st <- wafc_gthr_stat(wafc_gthr_wavelet_fit(b$a0, b$b, b$design),
                         wafc_gthr_grid(d$u))
    expect_lt(rel_err(st[["N"]], wafc_thr_norms(b$b, b$design)), 1e-6)
  }
})

test_that("(v) on the WAFC the generic rules keep the blocks of wafc_threshold()", {
  for (rule in c("cv1se", "cv")) {
    th <- wafc_threshold(cv0, rule = rule, fold.fits = ff0)
    gt <- wafc_threshold_generic(prep0, rule)
    expect_identical(unname(gt[["blocks"]]), unname(th[["blocks"]]))
    ## the same interval: the thresholds differ only by the quadrature of N
    expect_equal(gt[["extra"]][["t"]], th[["extra"]][["t"]], tolerance = 1e-6)
    expect_equal(predict(gt, x0, u0), predict(th, x0, u0), tolerance = 1e-8)
  }
  ## the candidate errors are the ones of wafc_thr_cv(), interval by interval
  cand <- wafc_thr_cv(wafc_thr_base(cv0), ff0, "none")
  g <- prep0[["candidates"]]
  expect_equal(nrow(g), nrow(cand))
  expect_equal(g[["error"]], cand[["error"]], tolerance = 1e-8)
  expect_equal(g[["se"]], cand[["se"]], tolerance = 1e-6)
})

test_that("removing a block keeps its grid mean in the level", {
  f <- wafc_competitor("linear", x0, u0, y0)
  ## a fit with a known component of nonzero mean on the grid
  fake <- list(cc = c(1, 2, 3), intercept = 0, p = p, q = q,
               g = function(newu) {
                 g <- vector("list", p * q)
                 dim(g) <- c(p, q)
                 for (i in seq_along(g)) g[[i]] <- numeric(nrow(newu))
                 g[[2L, 1L]] <- 5 + newu[, 1L]
                 g
               })
  class(fake) <- "wafc_competitor"
  ug <- wafc_gthr_grid(u0)
  st <- wafc_gthr_stat(fake, ug)
  kept <- matrix(FALSE, p, q)
  o <- wafc_gthr_object(fake, kept, st[["gbar"]], x0, u0)
  expect_equal(o[["cc"]][2L], 2 + 5 + mean(ug[, 1L]))
  expect_true(all(o[["beta"]](u0)[, 2L] == o[["cc"]][2L]))
  expect_false(any(o[["blocks"]]))
  rm(f)
})

if (has("mgcv")) {
  gam0 <- wafc_competitor("gam", x0, u0, y0, k = 10L, engine = "bam")
  prep_gam <- wafc_gthr_prepare(gam0, x0, u0, y0, folds)

  test_that("(ii) the folds of the GAM use the k and the sp of the whole fit", {
    whole <- gam0[["fit"]]
    expect_true(prep_gam[["base"]][["select"]])
    kw <- vapply(whole[["smooth"]], function(s) s[["bs.dim"]], 0)
    for (f in prep_gam[["fits"]]) {
      fi <- f[["fit"]]
      ## with every smoothing parameter given, mgcv estimates none and
      ## reports the ones it used in full.sp
      expect_length(fi[["sp"]], 0L)
      expect_equal(unname(fi[["full.sp"]]), unname(whole[["sp"]]))
      expect_equal(vapply(fi[["smooth"]], function(s) s[["bs.dim"]], 0), kw)
      expect_identical(fi[["formula"]], whole[["formula"]])
    }
    expect_equal(length(prep_gam[["fits"]]), max(folds))
  })

  test_that("the folds of a cyclic GAM take the knots of the whole fit", {
    kn <- stats::setNames(rep(list(c(0, 1)), q), gam0[["unames"]])
    cc0 <- wafc_competitor("gam", x0, u0, y0, k = 8L, engine = "bam",
                           bs = "cc", knots = kn)
    prep <- wafc_gthr_prepare(cc0, x0, u0, y0, folds)
    for (v in seq_len(max(folds))) {
      rows <- which(folds != v)
      d <- wafc_frame(x0, u0, cc0[["xnames"]], cc0[["unames"]])
      d[["y"]] <- y0
      ref <- mgcv::bam(stats::formula(cc0[["fit"]]), data = d[rows, ],
                       method = "fREML", discrete = TRUE,
                       select = prep[["base"]][["select"]],
                       sp = cc0[["fit"]][["sp"]], knots = kn)
      fi <- prep[["fits"]][[v]][["fit"]]
      for (i in seq_along(fi[["smooth"]])) {
        xp <- fi[["smooth"]][[i]][["xp"]]
        expect_identical(range(xp), c(0, 1))
        expect_equal(xp, ref[["smooth"]][[i]][["xp"]])
      }
      expect_equal(stats::coef(fi), stats::coef(ref))
    }
  })
}

if (has("grpreg")) {
  bsgl0 <- wafc_competitor("bsgl", x0, u0, y0, df = 8L, foldid = folds)
  prep_bsgl <- wafc_gthr_prepare(bsgl0, x0, u0, y0, folds)
  klopp0 <- wafc_competitor("klopp", x0, u0, y0, J = 3:4, foldid = folds)
  prep_klopp <- wafc_gthr_prepare(klopp0, x0, u0, y0, folds)
  mcp0 <- wafc_fit_bsgl_mcp(x0, u0, y0, df = 8L)

  test_that("the B-spline refit reads the sieve of the fit it refits", {
    ## the whole sample through the fold refit, at the lambda of the fit
    w <- prep_bsgl[["base"]][["fold_fit"]](seq_len(n))
    expect_equal(predict(w, x0, u0), predict(bsgl0, x0, u0), tolerance = 1e-6)
  })

  test_that("(iii) the group MCP on the B-spline sieve gives exact zeros", {
    b <- mcp0[["coef"]][-1L]
    d <- mcp0[["extra"]][["df"]]
    expect_true(any(!mcp0[["blocks"]]))
    for (l in seq_len(p)) {
      for (m in seq_len(q)) {
        idx <- p + (d - 1L) * ((l - 1L) * q + m - 1L) + seq_len(d - 1L)
        expect_identical(mcp0[["blocks"]][l, m], any(b[idx] != 0))
        if (!mcp0[["blocks"]][l, m]) {
          expect_true(all(b[idx] == 0))
          expect_true(all(mcp0[["g"]](grid0)[[l, m]] == 0))
        }
      }
    }
    expect_equal(mcp0[["extra"]][["nzero"]], sum(b[-seq_len(p)] != 0))
  })
}

test_that("(iv) every new object answers predict(), beta(u), g(grid) and blocks", {
  objs <- list(wafc = wafc_threshold_generic(prep0, "cv1se"),
               wafc.cv = wafc_threshold_generic(prep0, "cv"))
  if (has("mgcv")) {
    objs[["gam"]] <- wafc_threshold_generic(prep_gam, "cv1se")
    objs[["gam.cv"]] <- wafc_threshold_generic(prep_gam, "cv")
  }
  if (has("grpreg")) {
    objs[["bsgl"]] <- wafc_threshold_generic(prep_bsgl, "cv1se")
    objs[["bsgl.cv"]] <- wafc_threshold_generic(prep_bsgl, "cv")
    objs[["klopp"]] <- wafc_threshold_generic(prep_klopp, "cv1se")
    objs[["klopp.cv"]] <- wafc_threshold_generic(prep_klopp, "cv")
    objs[["bsgl.mcp"]] <- mcp0
  }
  for (nm in names(objs)) {
    o <- objs[[nm]]
    expect_s3_class(o, "wafc_competitor")
    pr <- predict(o, x0, u0)
    expect_length(pr, n)
    expect_true(all(is.finite(pr)))
    expect_equal(as.numeric(predict(o)), pr, tolerance = 1e-8, info = nm)
    be <- o[["beta"]](u0)
    expect_equal(dim(be), c(n, p))
    g <- o[["g"]](grid0)
    expect_equal(dim(g), c(p, q))
    expect_length(g[[1L, 1L]], nrow(grid0))
    expect_true(is.logical(o[["blocks"]]))
    expect_equal(dim(o[["blocks"]]), c(p, q))
    expect_false(is.null(wafc_grid_components(o, grid0)))
    if (inherits(o, "wafc_gthreshold")) {
      ## a block removed contributes nothing; a block kept is the one of the fit
      for (l in seq_len(p)) {
        for (m in seq_len(q)) {
          if (!o[["blocks"]][l, m]) expect_true(all(g[[l, m]] == 0))
        }
      }
      expect_identical(o[["blocks"]],
                       o[["extra"]][["norm"]] > o[["extra"]][["t"]])
    }
  }
})
