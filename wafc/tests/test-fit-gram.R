## wafc/tests/test-fit-gram.R -- tests of the block LASSO on the Gram matrix
## of step E11.3b (docs/desenho-E11.3.md, decision D133). Run from the root
## of the repository:
##
##     Rscript -e 'testthat::test_dir("wafc/tests")'
##
## The engine is only a faster way to the fit of grpreg, so every test that
## carries the step holds one against the other: coefficients and iterations
## along the path, the folds, the pair selected and the threshold. The rest
## are the rule of "auto", the designs sent back to grpreg, and the identity
## of the default with the objects of the commit before the step.

library(testthat)

local({
  cand <- c("wafc/R/load.R", "../R/load.R", "R/load.R")
  hit <- cand[file.exists(cand)]
  if (length(hit) == 0L) stop("Could not find wafc/R/load.R from ", getwd())
  source(hit[1L])
})

gram_data <- function(scenario, n, seed = 20261207L) {
  d <- simulate_wafc(n, p = 3, q = 2, scenario = scenario, snr = 3,
                     seed = seed)
  d[["foldid"]] <- rep_len(seq_len(5L), n)
  d
}

## The two wafc() fits of one case, which have to be the same fit.
expect_same_path <- function(d, ...) {
  a <- wafc(d[["x"]], d[["u"]], d[["y"]], engine = "grpreg", ...)
  b <- wafc(d[["x"]], d[["u"]], d[["y"]], engine = "gram", ...)
  expect_identical(b[["conv"]][["engine"]], "gram")
  expect_equal(b[["lambda"]], a[["lambda"]], tolerance = 1e-10)
  expect_lt(max(abs(as.matrix(b[["beta"]]) - as.matrix(a[["beta"]]))), 1e-6)
  expect_lt(max(abs(b[["a0"]] - a[["a0"]])), 1e-6)
  expect_identical(b[["fit"]][["iter"]], as.integer(a[["fit"]][["iter"]]))
  expect_equal(b[["group"]], a[["group"]])
  expect_identical(b[["nzero"]], a[["nzero"]])
}

## The two cv.wafc() of one case: the folds, the pair and the threshold.
expect_same_cv <- function(d, ...) {
  run <- function(engine) {
    cv.wafc(d[["x"]], d[["u"]], d[["y"]], foldid = d[["foldid"]],
            engine = engine, ...)
  }
  a <- run("grpreg")
  b <- run("gram")
  for (i in seq_along(a[["cv"]])) {
    expect_identical(b[["cv"]][[i]][["engine"]], "gram")
    expect_equal(b[["cv"]][[i]][["lambda"]], a[["cv"]][[i]][["lambda"]],
                 tolerance = 1e-10)
    expect_equal(b[["cv"]][[i]][["cvm"]], a[["cv"]][[i]][["cvm"]],
                 tolerance = 1e-8)
    expect_equal(b[["cv"]][[i]][["cvsd"]], a[["cv"]][[i]][["cvsd"]],
                 tolerance = 1e-8)
    expect_equal(b[["cv"]][[i]][["conv"]], a[["cv"]][[i]][["conv"]])
  }
  expect_identical(b[["J.min"]], a[["J.min"]])
  expect_equal(b[["lambda.min"]], a[["lambda.min"]], tolerance = 1e-10)
  expect_equal(b[["lambda.1se"]], a[["lambda.1se"]], tolerance = 1e-10)
  expect_lt(max(abs(coef(b) - coef(a))), 1e-6)
  expect_equal(b[["threshold"]][["t"]], a[["threshold"]][["t"]],
               tolerance = 1e-6)
  expect_identical(b[["threshold"]][["kept"]], a[["threshold"]][["kept"]])
}

## ---------------------------------------------------------------------------
## The same fit as grpreg
## ---------------------------------------------------------------------------

test_that("the path on the Gram is the path of grpreg", {
  d <- gram_data("inhomogeneous", 300L)
  expect_same_path(d, J = 4)
  expect_same_path(d, J = 3, lambda = c(0.3, 0.1, 0.03))
  expect_same_path(gram_data("smooth", 300L), J = 4, poly = 2)
})

test_that("a path cut by the budget of iterations is cut at the same point", {
  d <- gram_data("inhomogeneous", 300L)
  suppressWarnings(expect_same_path(d, J = 4, maxit = 60L))
  a <- suppressWarnings(wafc(d$x, d$u, d$y, J = 4, maxit = 60L,
                             engine = "gram"))
  expect_lt(length(a[["lambda"]]), 100L)
})

test_that("cv.wafc() on the Gram chooses what cv.wafc() on grpreg chooses", {
  expect_same_cv(gram_data("inhomogeneous", 300L), J = 3:4)
  expect_same_cv(gram_data("smooth", 300L), J = 3:4, poly = 2)
})

test_that("the held-out predictions give the same absolute error", {
  expect_same_cv(gram_data("uneven", 300L), J = 4, type.measure = "mae")
})

test_that("cv.wafc() agrees over the scenarios, a grid of J and both bases", {
  skip_slow()
  for (s in c("smooth", "uneven", "inhomogeneous", "null", "trend",
              "trend.inhom")) {
    expect_same_cv(gram_data(s, 500L), J = 3:5)
    expect_same_cv(gram_data(s, 500L), J = 3:5, poly = 2)
  }
  expect_same_cv(gram_data("smooth", 600L), J = 5:6, boundary = "interval")
  expect_same_cv(gram_data("inhomogeneous", 300L), J = 7, sparse = "always")
})

## ---------------------------------------------------------------------------
## The choice of the engine
## ---------------------------------------------------------------------------

test_that("\"auto\" takes the Gram only for a large n against the columns", {
  des <- function(n, P) list(n = n, Z = matrix(0, 1L, P))
  expect_false(wafc_use_gram("auto", des(4999, 10)))
  expect_true(wafc_use_gram("auto", des(5000, 500)))
  expect_false(wafc_use_gram("auto", des(5000, 501)))
  expect_true(wafc_use_gram("gram", des(10, 5)))
  expect_false(wafc_use_gram("grpreg", des(1e6, 5)))
  expect_error(wafc_use_gram("glmnet", des(10, 5)))
})

test_that("the option wafc.engine is the default of 'engine'", {
  d <- gram_data("smooth", 200L)
  old <- options(wafc.engine = "gram")
  on.exit(options(old))
  expect_identical(wafc(d$x, d$u, d$y, J = 3)[["conv"]][["engine"]], "gram")
  cv <- cv.wafc(d$x, d$u, d$y, J = 3, foldid = d$foldid, threshold = "none")
  expect_identical(cv[["cv"]][[1L]][["engine"]], "gram")
})

test_that("a fit on grpreg records no engine", {
  d <- gram_data("smooth", 200L)
  expect_null(wafc(d$x, d$u, d$y, J = 3)[["conv"]][["engine"]])
  cv <- cv.wafc(d$x, d$u, d$y, J = 3, foldid = d$foldid, threshold = "none")
  expect_null(cv[["cv"]][[1L]][["engine"]])
})

test_that("a design with no unpenalized column goes to grpreg", {
  set.seed(1)
  u <- matrix(runif(400), 200)
  y <- sin(2 * pi * u[, 1L]) + rnorm(200)
  x <- matrix(1, 200, 1)
  a <- wafc(x, u, y, J = 3, engine = "gram")
  b <- wafc(x, u, y, J = 3, engine = "grpreg")
  expect_identical(a[["conv"]][["engine"]], "grpreg (no unpenalized column)")
  expect_identical(a[["beta"]], b[["beta"]])
})

test_that("a chunk without full rank goes to grpreg", {
  set.seed(2)
  u <- cbind(sample(seq(0.05, 0.95, length.out = 6), 300, TRUE), runif(300))
  x <- cbind(1, rnorm(300))
  y <- rnorm(300)
  a <- wafc(x, u, y, J = 5, engine = "gram", cap.J = FALSE)
  expect_identical(a[["conv"]][["engine"]], "grpreg (rank-deficient chunk)")
})

test_that("a Gram above the ceiling goes to grpreg", {
  d <- gram_data("smooth", 200L)
  old <- wafc_gram_max_bytes
  on.exit(assign("wafc_gram_max_bytes", old, envir = globalenv()))
  assign("wafc_gram_max_bytes", 8, envir = globalenv())
  expect_identical(wafc(d$x, d$u, d$y, J = 3,
                        engine = "gram")[["conv"]][["engine"]],
                   "grpreg (Gram too large)")
})

test_that("the fold Grams formed again give the cross-validation kept", {
  d <- gram_data("inhomogeneous", 300L)
  des <- wafc_design(d$x, d$u, J = 4)
  a <- wafc_fit_gram(des, d$y, foldid = d$foldid)
  old <- wafc_gram_keep_bytes
  on.exit(assign("wafc_gram_keep_bytes", old, envir = globalenv()))
  assign("wafc_gram_keep_bytes", 0, envir = globalenv())
  b <- wafc_fit_gram(des, d$y, foldid = d$foldid)
  expect_identical(a[["cve"]], b[["cve"]])
})

## ---------------------------------------------------------------------------
## The default below the sizes of "auto" is the fit of before the step
## ---------------------------------------------------------------------------

test_that("cv.wafc() at n = 500 is identical to the one before E11.3b", {
  skip_slow()
  ## written by wafc/cache/e113b/ref.R on commit 131a0a7 (not versioned)
  cand <- c("wafc/cache/e113b/ref-before.rds", "../cache/e113b/ref-before.rds",
            "cache/e113b/ref-before.rds")
  hit <- cand[file.exists(cand)]
  skip_if(length(hit) == 0L, "reference objects not on this machine")
  ref <- readRDS(hit[1L])
  strip <- function(cv) {
    cv[["threshold"]][["time"]] <- NULL
    cv
  }
  for (r in ref) {
    a <- r[["args"]]
    d <- simulate_wafc(500, p = 3, q = 2, scenario = a$scenario, snr = 3,
                       seed = a$seed)
    set.seed(a$seed)
    cv <- do.call(cv.wafc, c(list(d$x, d$u, d$y), a$extra))
    ## the call is the one thing do.call() writes differently
    cv[["call"]] <- r[["cv"]][["call"]]
    expect_identical(strip(cv), strip(r[["cv"]]))
  }
})
