## R/methods.R -- the methods of the study and how each one is read.
##
## Every method is fitted on the training sample of a replicate, with the
## folds of the replicate and the tuning grids of its sample size, and read
## on the test sample and on the grid (R/metrics.R). A method is a fit; two
## of them give two rows each, because two estimators come out of one
## search:
##
##   wafc      cv.wafc() with the block lasso, (J, lambda) chosen by
##             cross-validation over the grid of J, followed by the
##             threshold on the norms of the blocks: row "wafc.cv1se" with
##             the threshold at one standard error (the estimator, the
##             default of cv.wafc()), row "wafc.cv" with the threshold of
##             the smallest cross-validated error. The folds are refitted
##             once for the two thresholds.
##   lasso     the same search with the coordinatewise lasso: row "lasso",
##             the fit at the selected pair, and row "lasso.cv1se", the
##             same threshold as the estimator.
##   gam.reml  mgcv with one smooth s(u_m, by = x_l) per block, the
##   gam.gcv   smoothing parameters and the basis dimension, common to the
##             smooths, chosen from the grid k by REML or by GCV.
##   bsgl      cubic B-splines with a group lasso by block, the dimension
##             2^J chosen by cross-validation over the grid of J.
##   aspline   a spline with knots chosen adaptively per block.
##   klopp     the block lasso of Klopp and Pensky (2015) on the wavelet
##             design: chunks of about log n coefficients, the level terms
##             penalized as blocks of their own.
##   oracle    the block lasso of wafc on the wavelet design restricted to
##             the blocks that are truly active, (J, lambda) chosen by
##             cross-validation over the grid of J, without threshold; a
##             reference, not a competitor: the distance from wafc to it is
##             the price of not knowing the structure.
##   linear    least squares on the linear covariates alone (constant
##             coefficients); the oracle of the null cell.
##   vcbart    Bayesian additive regression trees for varying coefficients
##             (Deshpande et al., 2026), with no additive restriction.
##
## The time of a row is the time of its fit, the search over the grids
## included; a thresholded row adds the fold fits and the threshold.

elapsed <- function() proc.time()[["elapsed"]]

## The levels, one per modulator, a wavelet design asked for level J is
## built at: wafc_design() caps the level of a modulator at
## floor(log2(d)), d its distinct points on the circle after the rescaling
## (at n = 250 with continuous modulators, d = 249 and J = 8 is built at 7).
## Two levels with the same capped design are the same candidate, so "the
## top of the grid" is read on the capped levels.
capped_levels <- function(ctx, J) {
  u <- wafc_rescale(ctx[["train"]][["u"]], eps = 0)[["u"]] %% 1
  d <- apply(u, 2L, function(v) length(unique(v)))
  pmin(as.integer(J), as.integer(floor(log2(pmax(d, 1L)))))
}

at_top <- function(ctx, J, grid) {
  if (is.null(J) || length(J) != 1L || is.na(J)) return(NA)
  all(capped_levels(ctx, J) == capped_levels(ctx, max(grid)))
}

## The reading of a fit that has the interface of wafc_competitor() (every
## competitor, and the thresholded WAFC fits).
read_competitor <- function(ctx, f) {
  list(f_test = as.numeric(predict(f, ctx[["test"]][["x"]],
                                   ctx[["test"]][["u"]])),
       beta_test = f[["beta"]](ctx[["test"]][["u"]]),
       ghat = wafc_grid_components(f, ctx[["grid"]]),
       blocks = f[["blocks"]])
}

## The reading of a "cv.wafc" object without threshold, at lambda.min of
## the selected J. A block is selected when its function is not zero, the
## polynomial term (if any) included.
read_cv <- function(ctx, cv) {
  list(f_test = as.numeric(predict(cv, ctx[["test"]][["x"]],
                                   ctx[["test"]][["u"]])),
       beta_test = predict(cv, newu = ctx[["test"]][["u"]], type = "beta"),
       ghat = wafc_grid_components(cv, ctx[["grid"]]),
       blocks = wafc_blocks(cv)[["norm"]] > 0)
}

## Appends one row (and its components and curves) to a list of outputs.
add_row <- function(out, ctx, method, fit, reading, time, extra = list()) {
  r <- make_row(ctx, method, fit, reading, time, extra)
  out[["rows"]][[length(out[["rows"]]) + 1L]] <- r[["row"]]
  out[["side"]][["components"]] <- rbind(out[["side"]][["components"]],
                                         r[["components"]])
  out[["ghat"]][[method]] <- reading[["ghat"]]
  out
}

add_fail <- function(out, ctx, method, fit, err) {
  r <- fail_row(ctx, method, fit, err)
  out[["rows"]][[length(out[["rows"]]) + 1L]] <- r[["row"]]
  out
}

add_side <- function(out, name, tab) {
  if (!is.null(tab)) out[["side"]][[name]] <- rbind(out[["side"]][[name]],
                                                    tab)
  out
}

## The identification columns of a side table.
side_id <- function(ctx, method) {
  data.frame(cell = ctx[["cell"]][["name"]], n = ctx[["n"]],
             rep = ctx[["rep"]], method = method, stringsAsFactors = FALSE)
}

## The WAFC search and its thresholds, for the block lasso ("wafc") and the
## coordinatewise lasso ("lasso"). `rules` maps a row label to a threshold
## rule, with NA for the fit without threshold.
fit_wavelet <- function(ctx, tuning, options, fit, penalty, rules) {
  out <- list(rows = list(), side = list(), ghat = list())
  t0 <- elapsed()
  cv <- try(do.call(cv.wafc, c(list(ctx[["train"]][["x"]],
                                     ctx[["train"]][["u"]],
                                     ctx[["train"]][["y"]],
                                     J = tuning[["J"]], penalty = penalty,
                                     foldid = ctx[["foldid"]],
                                     wavelet.table = ctx[["table"]],
                                     threshold = "none"), options)),
            silent = TRUE)
  if (inherits(cv, "try-error")) {
    for (lab in names(rules)) out <- add_fail(out, ctx, lab, fit, cv)
    return(out)
  }
  t_search <- elapsed() - t0
  top <- at_top(ctx, cv[["J.min"]], tuning[["J"]])
  conv <- try(wafc_cv_convergence(cv), silent = TRUE)
  if (is.data.frame(conv)) {
    out <- add_side(out, "convergence", cbind(side_id(ctx, fit), conv))
  }
  ff <- NULL
  t_folds <- 0
  if (any(!is.na(rules))) {
    t0 <- elapsed()
    ff <- try(wafc_threshold_folds(cv), silent = TRUE)
    t_folds <- elapsed() - t0
  }
  for (lab in names(rules)) {
    rule <- rules[[lab]]
    if (is.na(rule)) {
      rd <- try(read_cv(ctx, cv), silent = TRUE)
      if (inherits(rd, "try-error")) {
        out <- add_fail(out, ctx, lab, fit, rd)
        next
      }
      out <- add_row(out, ctx, lab, fit, rd, t_search,
                     list(J = cv[["J.min"]], top = top,
                          lambda = cv[["lambda.min"]],
                          nzero = sum(wafc_blocks(cv)[["nonzero"]])))
      next
    }
    th <- if (inherits(ff, "try-error")) ff else
      try(wafc_threshold(cv, rule = rule, fold.fits = ff), silent = TRUE)
    if (inherits(th, "try-error")) {
      out <- add_fail(out, ctx, lab, fit, th)
      next
    }
    ex <- th[["extra"]]
    out <- add_row(out, ctx, lab, fit, read_competitor(ctx, th),
                   t_search + t_folds + th[["time"]],
                   list(J = ex[["J"]], top = top, lambda = ex[["lambda"]],
                        nzero = ex[["nzero"]]))
    out <- add_side(out, "threshold",
                    cbind(side_id(ctx, lab),
                          data.frame(t = ex[["t"]], c = ex[["c"]],
                                     blocks_kept = sum(ex[["kept"]]))))
  }
  out
}

## A competitor through wafc_competitor(), with the arguments every
## competitor receives (the ones a fitter does not take are dropped there).
fit_competitor <- function(ctx, tuning, options, fit, engine, own = list()) {
  out <- list(rows = list(), side = list(), ghat = list())
  restore_stream(ctx)
  f <- try(do.call(wafc_competitor,
                   c(list(method = engine, ctx[["train"]][["x"]],
                          ctx[["train"]][["u"]], ctx[["train"]][["y"]],
                          active = ctx[["active"]],
                          foldid = ctx[["foldid"]],
                          wavelet.table = ctx[["table"]]),
                     own, options)),
           silent = TRUE)
  if (inherits(f, "try-error")) return(add_fail(out, ctx, fit, fit, f))
  ex <- f[["extra"]]
  extra <- list(J = ex[["J"]], lambda = ex[["lambda"]], nzero = ex[["nzero"]])
  if (engine %in% c("klopp", "oracle")) {
    extra[["top"]] <- at_top(ctx, ex[["J"]], tuning[["J"]])
  }
  if (engine == "bsgl" && !is.null(ex[["df"]])) {
    ## the dimensions bsgl keeps: at most the distinct values minus one
    d <- min(apply(ctx[["train"]][["u"]], 2L, function(v) length(unique(v))))
    df <- 2L^tuning[["J"]]
    adm <- df[df <= d - 1L]
    extra[["top"]] <- ex[["df"]] == if (length(adm)) max(adm) else min(df)
  }
  if (engine == "gam") {
    kt <- ex[["k.table"]]
    if (!is.null(kt)) {
      kt[["chosen"]] <- kt[["k.used"]] == paste(ex[["k"]], collapse = ",")
      ## k.top is the largest candidate that was fitted and scored: a
      ## candidate left out by the size rule, or one that did not converge,
      ## does not count as the top of the grid.
      kt[["top"]] <- kt[["chosen"]] & ex[["k.top"]]
      extra[["k"]] <- kt[["k"]][kt[["chosen"]]][1L]
      extra[["top"]] <- ex[["k.top"]]
      out <- add_side(out, "gam_k", cbind(side_id(ctx, fit), kt))
    }
    kc <- try(gam_kcheck(f[["fit"]]), silent = TRUE)
    if (!inherits(kc, "try-error")) {
      extra[["kcheck_min_p"]] <- kc[["kcheck_min_p"]]
      extra[["kcheck_n_low"]] <- kc[["kcheck_n_low"]]
      out <- add_side(out, "kcheck", cbind(side_id(ctx, fit), kc[["table"]]))
    }
  }
  if (is.data.frame(ex[["conv"]])) {
    out <- add_side(out, "convergence", cbind(side_id(ctx, fit), ex[["conv"]]))
  }
  rd <- try(read_competitor(ctx, f), silent = TRUE)
  if (inherits(rd, "try-error")) return(add_fail(out, ctx, fit, fit, rd))
  add_row(out, ctx, fit, fit, rd, f[["time"]], extra)
}

## The registry: for each method, the row labels it produces and its fit.
## Every fit is function(ctx, tuning, options) and returns a list with
## `rows` (a list of one-row data frames), `side` (named side tables) and
## `ghat` (the components on the grid of each row, for the curves).
study_methods <- list(
  wafc = list(
    rows = c("wafc.cv1se", "wafc.cv"),
    fit = function(ctx, tuning, options) {
      restore_stream(ctx)
      fit_wavelet(ctx, tuning, options, "wafc", "block",
                  c(wafc.cv1se = "cv1se", wafc.cv = "cv"))
    }),
  lasso = list(
    rows = c("lasso", "lasso.cv1se"),
    fit = function(ctx, tuning, options) {
      restore_stream(ctx)
      fit_wavelet(ctx, tuning, options, "lasso", "lasso",
                  c(lasso = NA_character_, lasso.cv1se = "cv1se"))
    }),
  gam.reml = list(
    rows = "gam.reml",
    fit = function(ctx, tuning, options) {
      fit_competitor(ctx, tuning, options, "gam.reml", "gam",
                     list(k = tuning[["k"]]))
    }),
  gam.gcv = list(
    rows = "gam.gcv",
    fit = function(ctx, tuning, options) {
      fit_competitor(ctx, tuning, options, "gam.gcv", "gam",
                     list(k = tuning[["k"]]))
    }),
  bsgl = list(
    rows = "bsgl",
    fit = function(ctx, tuning, options) {
      fit_competitor(ctx, tuning, options, "bsgl", "bsgl",
                     list(df = 2L^tuning[["J"]]))
    }),
  aspline = list(
    rows = "aspline",
    fit = function(ctx, tuning, options) {
      fit_competitor(ctx, tuning, options, "aspline", "aspline")
    }),
  klopp = list(
    rows = "klopp",
    fit = function(ctx, tuning, options) {
      fit_competitor(ctx, tuning, options, "klopp", "klopp",
                     list(J = tuning[["J"]]))
    }),
  oracle = list(
    rows = "oracle",
    fit = function(ctx, tuning, options) {
      fit_competitor(ctx, tuning, options, "oracle", "oracle",
                     list(J = tuning[["J"]]))
    }),
  linear = list(
    rows = "linear",
    fit = function(ctx, tuning, options) {
      fit_competitor(ctx, tuning, options, "linear", "linear")
    }),
  vcbart = list(
    rows = "vcbart",
    fit = function(ctx, tuning, options) {
      fit_competitor(ctx, tuning, options, "vcbart", "vcbart")
    })
)

## Every row label of the study, in the order of the tables.
row_labels <- function(methods = names(study_methods)) {
  unlist(lapply(methods, function(m) study_methods[[m]][["rows"]]),
         use.names = FALSE)
}

## ---------------------------------------------------------------------------
## The gate G1: the structure with the threshold matched
## ---------------------------------------------------------------------------
##
## The gate asks whether the advantage of structure of the WAFC survives
## when the competitors receive the same threshold by block. Every method
## below is new and has row labels of its own; none of the methods above
## changes. The threshold is the generic one of
## wafc/R/threshold-competitors.R: the statistic of a block is the root
## mean square of its centred component on a fine grid of the modulator in
## the scale of the WAFC design, the folds of the replicate are refitted at
## the tuning the whole sample chose, and the rules "cv1se" and "cv" choose
## t as for the WAFC. The time of a thresholded row is the time of the fit,
## its search included, plus the fold refits, the scoring and the rule.
##
##   wafc.g1       cv.wafc() with the block lasso, as for "wafc": row
##                 "wafc.raw" (lambda.min of the selected J, no threshold),
##                 and the generic rules on it, "wafc.g1.cv1se" and
##                 "wafc.g1.cv", which reproduce "wafc.cv1se" and "wafc.cv"
##                 (the statistic is the norm of the coefficients there).
##   gam.reml.thr  the fit of "gam.reml" and the generic rules on it,
##                 "gam.reml.cv1se" and "gam.reml.cv"; the fit already has
##                 select = TRUE (the default of wafc_fit_gam()), and the
##                 effective degrees of freedom of every smooth go to the
##                 side table "gam_edf".
##   bsgl.thr      the fit of "bsgl" and the generic rules on it,
##                 "bsgl.cv1se" and "bsgl.cv".
##   klopp.thr     the fit of "klopp" and the generic rules on it,
##                 "klopp.cv1se" and "klopp.cv".
##   bsgl.mcp      the group MCP on the B-spline sieve at the df "bsgl"
##                 chooses, lambda by BIC, structure without threshold; its
##                 time includes the search of "bsgl" that chose the df.
##
## The tuning of a sample size may carry a `cells` entry, the tuning of one
## cell merged over it, so that cells taken from different designs keep the
## grids they were run with (the cell "scale" stops the grid of J at 7).

## The tuning of the cell of a replicate.
gate_tuning <- function(ctx, tuning) {
  own <- tuning[["cells"]][[ctx[["cell"]][["name"]]]]
  tuning[["cells"]] <- NULL
  if (!is.null(own)) {
    tuning <- utils::modifyList(tuning, own)
    tuning[["J"]] <- as.integer(unlist(tuning[["J"]]))
    tuning[["k"]] <- as.integer(unlist(tuning[["k"]]))
  }
  tuning
}

## A competitor fitted as fit_competitor() fits it, returned as the object.
gate_competitor <- function(ctx, options, engine, own) {
  restore_stream(ctx)
  try(do.call(wafc_competitor,
              c(list(engine, ctx[["train"]][["x"]], ctx[["train"]][["u"]],
                     ctx[["train"]][["y"]], active = ctx[["active"]],
                     foldid = ctx[["foldid"]],
                     wavelet.table = ctx[["table"]]),
                own, options)),
      silent = TRUE)
}

## The rows of the generic rules on one prepared fit. `rules` maps a row
## label to a rule; `t_fit` is the time of the fit; `extra` the columns of
## the fit the rows share.
gate_rows <- function(out, ctx, fit, prep, rules, t_fit, extra) {
  for (lab in names(rules)) {
    th <- if (inherits(prep, "try-error")) prep else
      try(wafc_threshold_generic(prep, rules[[lab]]), silent = TRUE)
    if (inherits(th, "try-error")) {
      out <- add_fail(out, ctx, lab, fit, th)
      next
    }
    rd <- try(read_competitor(ctx, th), silent = TRUE)
    if (inherits(rd, "try-error")) {
      out <- add_fail(out, ctx, lab, fit, rd)
      next
    }
    ex <- th[["extra"]]
    out <- add_row(out, ctx, lab, fit, rd,
                   t_fit + prep[["time"]] + th[["time"]], extra)
    out <- add_side(out, "threshold",
                    cbind(side_id(ctx, lab),
                          data.frame(t = ex[["t"]], c = NA_real_,
                                     blocks_kept = sum(ex[["kept"]]))))
    nr <- ex[["norm"]]
    out <- add_side(out, "gate_norm",
                    cbind(side_id(ctx, lab),
                          data.frame(l = as.vector(row(nr)),
                                     m = as.vector(col(nr)),
                                     N = as.vector(nr),
                                     gbar = as.vector(ex[["gbar"]]),
                                     kept = as.vector(ex[["kept"]]))))
  }
  out
}

## The data of a replicate, as wafc_gthr_prepare() takes it.
gate_prepare <- function(ctx, object, fold.fits = NULL) {
  tr <- ctx[["train"]]
  try(wafc_gthr_prepare(object, tr[["x"]], tr[["u"]], tr[["y"]],
                        ctx[["foldid"]], fold.fits = fold.fits),
      silent = TRUE)
}

## The columns J and top of a bsgl fit, as fit_competitor() reads them.
gate_bsgl_extra <- function(ctx, tuning, ex) {
  d <- min(apply(ctx[["train"]][["u"]], 2L, function(v) length(unique(v))))
  df <- 2L^tuning[["J"]]
  adm <- df[df <= d - 1L]
  list(J = ex[["J"]], lambda = ex[["lambda"]],
       top = ex[["df"]] == if (length(adm)) max(adm) else min(df))
}

gate_wafc <- function(ctx, tuning, options) {
  out <- list(rows = list(), side = list(), ghat = list())
  restore_stream(ctx)
  labs <- c("wafc.raw", "wafc.g1.cv1se", "wafc.g1.cv")
  t0 <- elapsed()
  cv <- try(do.call(cv.wafc, c(list(ctx[["train"]][["x"]],
                                     ctx[["train"]][["u"]],
                                     ctx[["train"]][["y"]],
                                     J = tuning[["J"]], penalty = "block",
                                     foldid = ctx[["foldid"]],
                                     wavelet.table = ctx[["table"]],
                                     threshold = "none"), options)),
            silent = TRUE)
  if (inherits(cv, "try-error")) {
    for (lab in labs) out <- add_fail(out, ctx, lab, "wafc.g1", cv)
    return(out)
  }
  t_search <- elapsed() - t0
  top <- at_top(ctx, cv[["J.min"]], tuning[["J"]])
  rd <- try(read_cv(ctx, cv), silent = TRUE)
  out <- if (inherits(rd, "try-error")) {
    add_fail(out, ctx, "wafc.raw", "wafc.g1", rd)
  } else {
    add_row(out, ctx, "wafc.raw", "wafc.g1", rd, t_search,
            list(J = cv[["J.min"]], top = top, lambda = cv[["lambda.min"]],
                 nzero = sum(wafc_blocks(cv)[["nonzero"]])))
  }
  t0 <- elapsed()
  ff <- try(wafc_threshold_folds(cv), silent = TRUE)
  t_folds <- elapsed() - t0
  prep <- if (inherits(ff, "try-error")) ff else gate_prepare(ctx, cv, ff)
  gate_rows(out, ctx, "wafc.g1", prep,
            c(wafc.g1.cv1se = "cv1se", wafc.g1.cv = "cv"),
            t_search + t_folds,
            list(J = cv[["J.min"]], top = top, lambda = cv[["lambda.min"]]))
}

gate_gam <- function(ctx, tuning, options) {
  out <- list(rows = list(), side = list(), ghat = list())
  rules <- c(gam.reml.cv1se = "cv1se", gam.reml.cv = "cv")
  f <- gate_competitor(ctx, options, "gam", list(k = tuning[["k"]]))
  if (inherits(f, "try-error")) {
    for (lab in names(rules)) out <- add_fail(out, ctx, lab, "gam.reml.thr", f)
    return(out)
  }
  ex <- f[["extra"]]
  extra <- list()
  kt <- ex[["k.table"]]
  if (!is.null(kt)) {
    kt[["chosen"]] <- kt[["k.used"]] == paste(ex[["k"]], collapse = ",")
    kt[["top"]] <- kt[["chosen"]] & ex[["k.top"]]
    extra[["k"]] <- kt[["k"]][kt[["chosen"]]][1L]
    extra[["top"]] <- ex[["k.top"]]
    out <- add_side(out, "gam_k", cbind(side_id(ctx, "gam.reml.thr"), kt))
  }
  edf <- ex[["edf"]]
  out <- add_side(out, "gam_edf",
                  cbind(side_id(ctx, "gam.reml.thr"),
                        data.frame(l = as.vector(row(edf)),
                                   m = as.vector(col(edf)),
                                   edf = as.vector(edf))))
  gate_rows(out, ctx, "gam.reml.thr", gate_prepare(ctx, f), rules,
            f[["time"]], extra)
}

gate_bsgl <- function(ctx, tuning, options) {
  out <- list(rows = list(), side = list(), ghat = list())
  rules <- c(bsgl.cv1se = "cv1se", bsgl.cv = "cv")
  f <- gate_competitor(ctx, options, "bsgl", list(df = 2L^tuning[["J"]]))
  if (inherits(f, "try-error")) {
    for (lab in names(rules)) out <- add_fail(out, ctx, lab, "bsgl.thr", f)
    return(out)
  }
  gate_rows(out, ctx, "bsgl.thr", gate_prepare(ctx, f), rules, f[["time"]],
            gate_bsgl_extra(ctx, tuning, f[["extra"]]))
}

gate_klopp <- function(ctx, tuning, options) {
  out <- list(rows = list(), side = list(), ghat = list())
  rules <- c(klopp.cv1se = "cv1se", klopp.cv = "cv")
  f <- gate_competitor(ctx, options, "klopp", list(J = tuning[["J"]]))
  if (inherits(f, "try-error")) {
    for (lab in names(rules)) out <- add_fail(out, ctx, lab, "klopp.thr", f)
    return(out)
  }
  ex <- f[["extra"]]
  if (is.data.frame(ex[["conv"]])) {
    out <- add_side(out, "convergence",
                    cbind(side_id(ctx, "klopp.thr"), ex[["conv"]]))
  }
  gate_rows(out, ctx, "klopp.thr", gate_prepare(ctx, f), rules, f[["time"]],
            list(J = ex[["J"]], lambda = ex[["lambda"]],
                 top = at_top(ctx, ex[["J"]], tuning[["J"]])))
}

gate_mcp <- function(ctx, tuning, options) {
  out <- list(rows = list(), side = list(), ghat = list())
  f <- gate_competitor(ctx, list(), "bsgl", list(df = 2L^tuning[["J"]]))
  if (inherits(f, "try-error")) {
    return(add_fail(out, ctx, "bsgl.mcp", "bsgl.mcp", f))
  }
  tr <- ctx[["train"]]
  g <- try(do.call(wafc_fit_bsgl_mcp,
                   c(list(tr[["x"]], tr[["u"]], tr[["y"]],
                          df = f[["extra"]][["df"]]), options)),
           silent = TRUE)
  if (inherits(g, "try-error")) {
    return(add_fail(out, ctx, "bsgl.mcp", "bsgl.mcp", g))
  }
  rd <- try(read_competitor(ctx, g), silent = TRUE)
  if (inherits(rd, "try-error")) {
    return(add_fail(out, ctx, "bsgl.mcp", "bsgl.mcp", rd))
  }
  extra <- gate_bsgl_extra(ctx, tuning, f[["extra"]])
  extra[["lambda"]] <- g[["extra"]][["lambda"]]
  extra[["nzero"]] <- g[["extra"]][["nzero"]]
  add_row(out, ctx, "bsgl.mcp", "bsgl.mcp", rd, f[["time"]] + g[["time"]],
          extra)
}

gate_methods <- list(
  wafc.g1 = list(rows = c("wafc.raw", "wafc.g1.cv1se", "wafc.g1.cv"),
                 fit = function(ctx, tuning, options) {
                   gate_wafc(ctx, gate_tuning(ctx, tuning), options)
                 }),
  gam.reml.thr = list(rows = c("gam.reml.cv1se", "gam.reml.cv"),
                      fit = function(ctx, tuning, options) {
                        gate_gam(ctx, gate_tuning(ctx, tuning), options)
                      }),
  bsgl.thr = list(rows = c("bsgl.cv1se", "bsgl.cv"),
                  fit = function(ctx, tuning, options) {
                    gate_bsgl(ctx, gate_tuning(ctx, tuning), options)
                  }),
  klopp.thr = list(rows = c("klopp.cv1se", "klopp.cv"),
                   fit = function(ctx, tuning, options) {
                     gate_klopp(ctx, gate_tuning(ctx, tuning), options)
                   }),
  bsgl.mcp = list(rows = "bsgl.mcp",
                  fit = function(ctx, tuning, options) {
                    gate_mcp(ctx, gate_tuning(ctx, tuning), options)
                  })
)
study_methods <- c(study_methods, gate_methods)

## ---------------------------------------------------------------------------
## Sensitivity of the WAFC to the basis and to the chunk size
## ---------------------------------------------------------------------------
##
## The WAFC of the production, with one choice changed at a time: the
## wavelet family and filter, or the chunk size b_n of the penalty (the
## default is ceiling(log n), 7 at n = 1000). Every variant is a method of
## its own, with row labels that name it, "<method>.cv1se" and
## "<method>.cv"; the search, the folds, the grids of J and the thresholds
## are those of "wafc", so a variant is paired with the production rows of
## the same replicate. The variant is declared in `method_options`:
##
##   basis       {family, filter_size, prec_wavelet}, the table the fit
##               uses in place of the one of the sample size;
##   block.size  the chunk size b_n, passed to cv.wafc().
##
## None of the methods above changes.

sens_tables <- new.env(parent = emptyenv())

## The wavelet table of a variant, built once per process.
sens_table <- function(b) {
  key <- basis_key(b)
  if (is.null(sens_tables[[key]])) {
    sens_tables[[key]] <- suppressWarnings(WaveBased::wtable(
      family = b[["family"]], filter.size = as.integer(b[["filter_size"]]),
      prec.wavelet = as.integer(b[["prec_wavelet"]]), check = FALSE))
  }
  sens_tables[[key]]
}

sens_method <- function(name) {
  list(rows = paste0(name, c(".cv1se", ".cv")),
       fit = function(ctx, tuning, options) {
         restore_stream(ctx)
         if (!is.null(options[["basis"]])) {
           b <- options[["basis"]]
           ctx[["table"]] <- sens_table(b)
           options[["family"]] <- b[["family"]]
           options[["filter.size"]] <- as.integer(b[["filter_size"]])
           options[["prec.wavelet"]] <- as.integer(b[["prec_wavelet"]])
           options[["basis"]] <- NULL
         }
         rules <- c("cv1se", "cv")
         names(rules) <- paste0(name, c(".cv1se", ".cv"))
         fit_wavelet(ctx, tuning, options, name, "block", rules)
       })
}

sens_names <- c("wafc.db4", "wafc.db6", "wafc.db10", "wafc.sym8",
                "wafc.b4", "wafc.b14")
study_methods <- c(study_methods,
                   stats::setNames(lapply(sens_names, sens_method),
                                   sens_names))

## ---------------------------------------------------------------------------
## The gate G2: components that are not periodic
## ---------------------------------------------------------------------------
##
## The two remedies of the boundary of step E9.2a, each a variant of "wafc"
## built as the variants of the sensitivity block above (rows
## "<method>.cv1se" and "<method>.cv", the search, the folds, the grids of J
## and the thresholds of "wafc", so a variant is paired with the production
## rows of the same replicate). The variant is declared in `method_options`
## of config/gate2.yaml and passed through cv.wafc() to wafc_design():
##
##   wafc.int    {boundary: interval}, the interval basis of Cohen,
##               Daubechies and Vial; its grid of J starts above the
##               coarsest level of that basis (4 with the Daublet of size 8);
##   wafc.poly   {poly: 1}, the unpenalized polynomial term of degree 1 in
##               each block, with the periodized basis;
##   wafc.poly2  {poly: 2}, the same with degree 2.
##
## None of the methods above changes.

g2_names <- c("wafc.int", "wafc.poly", "wafc.poly2")
study_methods <- c(study_methods,
                   stats::setNames(lapply(g2_names, sens_method), g2_names))

## ---------------------------------------------------------------------------
## The gate G4: a locally adaptive competitor
## ---------------------------------------------------------------------------
##
## The gate asks whether the WAFC stays competitive with a competitor whose
## smoothness varies along the covariate. The competitor is "gam.reml" with
## the adaptive smooth of mgcv (bs = "ad"): every block (l, m) is
## s(u_m, k, bs = "ad", m = 5, by = x_l), whose penalty is a weighted sum of
## 5 penalties, so each smooth has 5 smoothing parameters (and the one of
## select = TRUE), and the weights of the penalty vary along u_m. The fit,
## the search of k by the REML score, the engine (bam, fREML, discrete) and
## the grid of k are those of "gam.reml" of the production at each sample
## size, so the rows are paired with it and with "wafc.cv1se" of the same
## replicate. A value of k below the basis the penalty needs (5 with
## m = 5) is left out of the search by mgcv, with its reason in gam_k.csv.
## Its options, `bs` and `m`, are declared in `method_options`.
##
##   gam.ad   row "gam.ad"
##
## None of the methods above changes.

## The argument `m` of wafc_fit_gam() is partially matched by `method` of
## wafc_competitor(), which takes the engine positionally: with `m` in the
## list, the engine would be matched to `x`. fit_competitor() is therefore run
## with a wafc_competitor() that names `method` before the call.
## Since E9.4m (D122) fit_competitor() names `method`, so this wrapper is
## redundant; it stays because E9.4b ran with it.
gate4_competitor <- function(...) {
  a <- list(...)
  nm <- names(a)
  if (is.null(nm)) nm <- rep("", length(a))
  i <- which(!nzchar(nm))[1L]
  if (!("method" %in% nm)) names(a)[i] <- "method"
  do.call(wafc_competitor, a)
}
gate4_fit_competitor <- fit_competitor
environment(gate4_fit_competitor) <- list2env(
  list(wafc_competitor = gate4_competitor), parent = environment(fit_competitor))

study_methods <- c(study_methods, list(
  gam.ad = list(
    rows = "gam.ad",
    fit = function(ctx, tuning, options) {
      gate4_fit_competitor(ctx, tuning, options, "gam.ad", "gam",
                           list(k = tuning[["k"]]))
    })))
