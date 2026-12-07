## wafc/tests/test-poly.R -- the polynomial term poly = d as an option of
## the package (step E11.1a, decision D124). Run from the root of the
## repository:
##
##     Rscript -e 'testthat::test_dir("wafc/tests")'
##
## The design of the term (its columns, their orthonormality, the exact
## recovery of a polynomial coefficient) is tested in test-design.R and its
## place in the penalty (unpenalized, outside npen and nzero) in
## test-fit.R. These tests follow it through the path of a user: the fit
## and the search with poly = 2, the prediction on new data, the
## components and the plots, and the threshold of the blocks; and they hold
## the default poly = 0 to the fit without the argument.

library(testthat)

local({
  cand <- c("wafc/R/load.R", "../R/load.R", "R/load.R")
  hit <- cand[file.exists(cand)]
  if (length(hit) == 0L) stop("Could not find wafc/R/load.R from ", getwd())
  source(hit[1L])
})

## A trend: beta_1 with a sigmoid in u1 whose two ends differ, beta_2 with
## a linear trend in u2, the other four blocks zero. The modulating
## covariates are not on [0, 1], so the rescaling is exercised.
set.seed(20261207)
pn <- 300L
px <- cbind(1, stats::rnorm(pn), stats::rnorm(pn))
pu <- cbind(2 + 3 * stats::runif(pn), -1 + 2 * stats::runif(pn))
pg11 <- function(v) stats::plogis(6 * (v - 3.5))
pg22 <- function(v) 0.8 * v
py <- px[, 1] * (0.5 + pg11(pu[, 1])) + px[, 2] * (1 + pg22(pu[, 2])) +
  0.3 * stats::rnorm(pn)
## one fit and one search shared by the tests below
pfit <- wafc(px, pu, py, J = 3L, poly = 2L)
pcv <- cv.wafc(px, pu, py, J = 2:4, poly = 2L, nfolds = 5L)

test_that("wafc() and cv.wafc() take poly through to the design", {
  fit <- pfit
  cv <- pcv
  expect_identical(fit[["design"]][["poly"]], 2L)
  expect_identical(length(fit[["design"]][["free"]]), 2L * 3L * 2L)
  expect_identical(cv[["wafc.fit"]][["design"]][["poly"]], 2L)
  expect_true(cv[["J.min"]] %in% 2:4)
  expect_true(is.finite(cv[["lambda.min"]]))
})

test_that("prediction on new data rebuilds the polynomial term on the training scale", {
  fit <- pfit
  s <- fit[["lambda"]][40L]
  ## the training sample passed as new data gives the fitted values
  expect_equal(predict(fit, px, pu, s = s), predict(fit, s = s),
               tolerance = 1e-12)
  ## one row at a time gives the same as the whole sample: the rescaling
  ## and the Legendre columns are those of the training design, not of the
  ## new rows
  i <- c(3L, 77L, 250L)
  one <- vapply(i, function(k) {
    as.numeric(predict(fit, px[k, , drop = FALSE], pu[k, , drop = FALSE],
                       s = s))
  }, 0)
  expect_equal(one, as.numeric(predict(fit, s = s))[i], tolerance = 1e-12)
  ## the same through cv.wafc(), at its selected pair and after its
  ## threshold
  cv <- pcv
  expect_equal(as.numeric(predict(cv, px[i, , drop = FALSE],
                                  pu[i, , drop = FALSE])),
               as.numeric(predict(cv, px, pu))[i], tolerance = 1e-12)
})

test_that("each component sums its polynomial part and its wavelet part", {
  fit <- pfit
  s <- fit[["lambda"]][40L]
  des <- fit[["design"]]
  fn <- wafc_functions(fit, s = s, n_grid = 64L)
  b <- coef.wafc(fit, s = s)[-1L, 1L]
  for (l in seq_len(des[["p"]])) {
    for (m in seq_len(des[["q"]])) {
      idx <- des[["blocks"]][[wafc_block_name(des, l, m)]]
      fr <- idx[seq_len(2L)]
      wv <- idx[-seq_len(2L)]
      expect_identical(fr, intersect(idx, des[["free"]]))
      um <- wafc_rescale(fn[["grid"]][, m, drop = FALSE],
                         eps = des[["eps"]][m],
                         location = des[["location"]][m],
                         scale = des[["scale"]][m], clip = TRUE)[["u"]][, 1L]
      poly_part <- as.numeric(wafc_legendre(um, 2L) %*% b[fr])
      d0 <- wafc_design(matrix(1, length(um), des[["p"]]), fn[["grid"]],
                        spec = des)
      wav_part <- as.numeric(d0[["Z"]][, wv, drop = FALSE] %*% b[wv])
      expect_equal(fn[["g"]][[l, m]], poly_part + wav_part,
                   tolerance = 1e-10)
    }
  }
  ## the functional coefficients are the levels plus the components
  bt <- predict(fit, newu = fn[["grid"]], s = s, type = "beta")
  for (l in seq_len(des[["p"]])) {
    expect_equal(as.numeric(bt[, l]),
                 unname(fn[["cc"]][l]) + fn[["g"]][[l, 1L]] +
                   fn[["g"]][[l, 2L]], tolerance = 1e-10)
  }
  ## the polynomial part carries the trend: the sigmoid of g_11 differs at
  ## the two ends, and so does its estimate
  g11 <- fn[["g"]][[1L, 1L]]
  expect_gt(g11[64L] - g11[1L], 0.5)
})

test_that("the plots draw the components with their polynomial part", {
  cv <- pcv
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_silent(plot(cv, which = "components"))
  expect_silent(plot(cv$wafc.fit, which = "components",
                     s = cv[["lambda.min"]]))
})

test_that("the threshold reads the norm of the whole block, polynomial included", {
  cv <- pcv
  f <- wafc_cv_fit(cv, "lambda.min", FALSE)
  des <- f[["fit"]][["design"]]
  b <- wafc_raw_coef(f[["fit"]], s = f[["s"]])[-1L, 1L]
  nu <- wafc_thr_norms(b, des)
  for (l in seq_len(des[["p"]])) {
    for (m in seq_len(des[["q"]])) {
      idx <- des[["blocks"]][[wafc_block_name(des, l, m)]]
      expect_equal(nu[l, m], sqrt(sum(b[idx]^2)))
    }
  }
  expect_equal(unname(cv[["threshold"]][["norm"]]), unname(nu))
  ## the free columns are never set to zero by the penalty, so without the
  ## threshold every block has a non-zero norm; the threshold sets whole
  ## blocks, polynomial included, to zero
  expect_true(all(wafc_blocks(cv, thresholded = FALSE)[["norm"]] > 0))
  kept <- cv[["threshold"]][["kept"]]
  expect_true(kept[1L, 1L] && kept[2L, 2L])
  expect_false(all(kept))
  cf <- coef(cv)[-1L, 1L]
  fn <- wafc_functions(cv, n_grid = 16L)
  for (l in seq_len(des[["p"]])) {
    for (m in seq_len(des[["q"]])) {
      if (kept[l, m]) next
      idx <- des[["blocks"]][[wafc_block_name(des, l, m)]]
      expect_true(all(cf[idx] == 0))
      expect_true(all(fn[["g"]][[l, m]] == 0))
    }
  }
})

test_that("the default poly = 0 gives the fit without the argument (a replicate of the core)", {
  skip_slow()
  d <- simulate_wafc(500, p = 3, q = 2, scenario = "smooth", seed = 11)
  set.seed(5)
  fid <- sample(rep_len(1:5, 500))
  a <- cv.wafc(d$x, d$u, d$y, J = 3:4, foldid = fid)
  b <- cv.wafc(d$x, d$u, d$y, J = 3:4, foldid = fid, poly = 0L)
  expect_identical(a[["wafc.fit"]][["design"]][["Z"]],
                   b[["wafc.fit"]][["design"]][["Z"]])
  expect_identical(a[["J.min"]], b[["J.min"]])
  expect_identical(a[["lambda.min"]], b[["lambda.min"]])
  expect_identical(coef(a), coef(b))
  expect_identical(a[["threshold"]][["t"]], b[["threshold"]][["t"]])
  expect_identical(predict(a, d$x, d$u), predict(b, d$x, d$u))
  expect_length(a[["wafc.fit"]][["design"]][["free"]], 0L)
})

test_that("nonzero counts the penalized coefficients only (E11.1d)", {
  fit <- pfit
  ## the largest penalty of the path: every wavelet coefficient is zero,
  ## the polynomial ones are not
  s <- max(fit[["lambda"]])
  b <- wafc_blocks(fit, s = s)
  expect_true(all(b[["nonzero"]] == 0L))
  expect_true(all(b[["norm"]] > 0))
  ## along the path the counts add up to nzero, free columns left out
  k <- c(20L, 40L)
  ba <- wafc_blocks(fit, s = fit[["lambda"]][k])
  expect_equal(unname(apply(ba[["nonzero"]], 3L, sum)),
               unname(fit[["nzero"]][k]))
  ## a block carried by its polynomial alone is not shaded as zero
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  out <- plot(fit, which = "components", s = s)
  expect_false(any(out[["components"]][["zero"]]))
})

test_that("with poly = 0, periodic, wafc_blocks() is that of commit fc16106", {
  cand <- file.path(c("wafc/cache", "../cache", "cache"),
                    "e111d/blocks-fc16106.rds")
  hit <- cand[file.exists(cand)]
  skip_if_not(length(hit) > 0L, "no reference file in wafc/cache/e111d/")
  ref <- readRDS(hit[1L])
  d <- simulate_wafc(300, p = 3, q = 2, scenario = "smooth", seed = 1)
  fit <- wafc(d$x, d$u, d$y, J = 4)
  set.seed(5)
  fid <- sample(rep_len(1:5, 300))
  cv <- cv.wafc(d$x, d$u, d$y, J = 3:4, foldid = fid)
  expect_identical(wafc_blocks(fit, s = fit$lambda[40]), ref[["one"]])
  expect_identical(wafc_blocks(fit, s = fit$lambda[c(1, 20, 40)]),
                   ref[["path"]])
  expect_identical(wafc_blocks(cv), ref[["cv"]])
  expect_identical(wafc_blocks(cv, thresholded = FALSE), ref[["raw"]])
})

test_that("poly must be below the number of vanishing moments (D136)", {
  d <- function(...) wafc_design(px, pu, J = 3L, ...)
  ## the default Daublet of size 8 has four vanishing moments
  expect_identical(d(poly = 3L)[["poly"]], 3L)
  expect_error(d(poly = 4L), "below 4, the number of vanishing moments")
  expect_error(d(poly = 5L), "vanishing moments")
  expect_error(wafc(px, pu, py, J = 3L, poly = 4L), "vanishing moments")
  expect_error(cv.wafc(px, pu, py, J = 3L, poly = 4L), "vanishing moments")
  ## the count follows the family: L/2 for the Symmlets, L/3 for the
  ## Coiflets, and the moments of a filter of the user
  expect_error(d(family = "Symmlets", filter.size = 12L, poly = 6L),
               "below 6,")
  expect_identical(wafc_check_poly(3L, "periodic", "Coiflets", 12L), 3L)
  expect_error(wafc_check_poly(4L, "periodic", "Coiflets", 12L), "below 4,")
  db2 <- c(1 + sqrt(3), 3 + sqrt(3), 3 - sqrt(3), 1 - sqrt(3)) / (4 * sqrt(2))
  own <- function(k) wafc_check_poly(k, "periodic", "Own", 4L, db2)
  expect_identical(own(1L), 1L)
  expect_error(own(2L), "below 2,")
  ## without the term there is nothing to check
  expect_identical(wafc_check_poly(0L, "periodic", "Daublets", 2L), 0L)
})
