## wafc/scripts/19-s1-gam-thr.R -- S1 (decision D143, RV1 R2): the threshold of
## the gate G1 ("gam.reml.thr") on the "gam.reml" of the periodic Marylebone
## application, as the compendium fits it (wafc-studies/, base
## "marylebone.periodic").
##
## From the root of the repository:
##
##   OPENBLAS_NUM_THREADS=1 Rscript wafc/scripts/19-s1-gam-thr.R fit <from> <to>
##       [--workers W]
##   Rscript wafc/scripts/19-s1-gam-thr.R report
##
## Split 0 is the whole sample. The compendium is only read. Each split is
## saved in wafc/cache/s1/, where a unit already there is not fitted again;
## 'fit' writes its process id in 'pid' and, at the end, the file 'done'.
##
## The statistic, the folds' score and the rules are those of
## wafc/R/threshold-competitors.R. One thing differs: the fold refits of
## wafc_gthr_base_gam() do not pass the knots of the cyclic splines (the
## simulation has none), so here they are given the knots of the application.

args <- commandArgs(trailingOnly = TRUE)
if (!file.exists(file.path("wafc", "R", "load.R"))) {
  stop("run from the root of the repository.", call. = FALSE)
}
root <- getwd()
i <- match("--workers", args)
workers <- 1L
if (!is.na(i)) {
  workers <- as.integer(args[i + 1L])
  args <- args[-c(i, i + 1L)]
}
if (length(args) < 1L || !(args[1L] %in% c("fit", "report"))) {
  stop("usage: 19-s1-gam-thr.R fit <from> <to> [--workers W] | report",
       call. = FALSE)
}
s1_dir <- file.path(root, "wafc", "cache", "s1")
dir.create(s1_dir, recursive = TRUE, showWarnings = FALSE)
BASE <- "marylebone.periodic"
RULES <- c("cv1se", "cv")
s1_path <- function(split) file.path(s1_dir, sprintf("split%02d.rds", split))
app_unit <- function(method, split) {
  readRDS(file.path(root, "wafc-studies", "results", "application", "units",
                    BASE, method, sprintf("split%02d.rds", split)))
}

if (args[1L] == "fit") {
  splits <- seq(as.integer(args[2L]), as.integer(args[3L]))
  stopifnot(all(splits %in% 0:20))
  unlink(file.path(s1_dir, "done"))
  writeLines(as.character(Sys.getpid()), file.path(s1_dir, "pid"))
  setwd(file.path(root, "wafc-studies"))
  for (f in sort(list.files("R", pattern = "\\.[Rr]$", full.names = TRUE))) {
    source(f)
  }
  cfg <- application_config(file.path("config", "application.yaml"),
                            file.path("config", "study.yaml"))
  load_wafc_code(cfg)
  data <- application_data(cfg, BASE)
  cfg <- application_for(cfg, BASE)
  b <- cfg[["tuning"]][["basis"]]
  table <- WaveBased::wtable(family = b[["family"]],
                             filter.size = as.integer(b[["filter_size"]]),
                             prec.wavelet = as.integer(b[["prec_wavelet"]]),
                             check = FALSE)
  opts <- cfg[["method_options"]][["gam.reml"]]
  knots <- lapply(opts[["knots"]], as.numeric)
  opts[["knots"]] <- knots

  ## the fold refits of the package, with the knots of the cyclic splines
  env <- environment(wafc_gthr_prepare)
  base_gam <- get("wafc_gthr_base_gam", envir = env)
  assign("wafc_gthr_base_gam", function(object, x, u, y) {
    out <- base_gam(object, x, u, y)
    xn <- object[["xnames"]]
    un <- object[["unames"]]
    dat <- wafc_frame(x, u, xn, un)
    dat[["y"]] <- y
    fit <- object[["fit"]]
    stopifnot(object[["extra"]][["engine"]] == "bam",
              object[["extra"]][["smooth.method"]] == "REML")
    out[["fold_fit"]] <- function(rows) {
      fi <- mgcv::bam(stats::formula(fit), data = dat[rows, , drop = FALSE],
                      method = "fREML", discrete = TRUE,
                      select = out[["select"]], sp = fit[["sp"]],
                      knots = knots)
      ## the knots reached the cyclic bases
      stopifnot(all(vapply(fi[["smooth"]],
                           function(s) identical(range(s[["xp"]]), c(0, 1)),
                           TRUE)))
      wafc_gthr_gam_fit(fi, xn, un, length(rows))
    }
    out
  }, envir = env)

  one <- function(s) {
    t0 <- elapsed()
    ctx <- application_context(cfg, data, s, table)
    restore_stream(ctx)
    tr <- ctx[["train"]]
    te <- ctx[["test"]]
    f <- do.call(wafc_competitor,
                 c(list(method = "gam", tr[["x"]], tr[["u"]], tr[["y"]],
                        active = NULL, foldid = ctx[["foldid"]],
                        wavelet.table = table),
                   list(k = cfg[["tuning"]][["k"]]), opts))
    prep <- wafc_gthr_prepare(f, tr[["x"]], tr[["u"]], tr[["y"]],
                              ctx[["foldid"]])
    rmse <- function(obj) {
      if (is.null(te)) return(NA_real_)
      application_rmse(te[["y"]], predict(obj, te[["x"]], te[["u"]]))
    }
    th <- lapply(stats::setNames(nm = RULES), function(r) {
      o <- wafc_threshold_generic(prep, r)
      list(kept = o[["extra"]][["kept"]], t = o[["extra"]][["t"]],
           rmse = rmse(o))
    })
    res <- list(split = s, n = nrow(tr[["x"]]), k = f[["extra"]][["k"]],
                edf = f[["extra"]][["edf"]], norm = prep[["N"]],
                rmse = rmse(f), rules = th, candidates = prep[["candidates"]],
                time.fit = f[["time"]], elapsed = elapsed() - t0)
    save_unit(res, s1_path(s))
    message(sprintf("split %d: %.1f s (fit %.1f s, n = %d)", s,
                    res[["elapsed"]], res[["time.fit"]], res[["n"]]))
    TRUE
  }
  todo <- splits[!file.exists(s1_path(splits))]
  if (length(todo) > 0L) {
    parallel::mclapply(todo, one, mc.cores = workers, mc.preschedule = FALSE)
  }
  missing <- !file.exists(s1_path(splits))
  if (any(missing)) stop(sum(missing), " unit(s) failed.", call. = FALSE)
  file.create(file.path(s1_dir, "done"))
} else {
  splits <- 0:20
  stopifnot(all(file.exists(s1_path(splits))))
  g <- lapply(splits, function(s) readRDS(s1_path(s)))
  w <- lapply(splits, function(s) app_unit("wafc", s))
  a <- lapply(splits, function(s) app_unit("gam.reml", s))
  part <- 2:21
  nm <- dimnames(g[[1L]]$norm)
  blocks <- as.vector(t(outer(nm[[1L]], nm[[2L]], paste, sep = ":")))
  cell <- function(m) as.vector(t(m[nm[[1L]], nm[[2L]]]))
  kept_g <- function(r) vapply(g, function(z) cell(z$rules[[r]]$kept),
                               logical(length(blocks)))
  kept_w <- function(r) vapply(w, function(z) cell(z$rows[[paste0("wafc.", r)]]$blocks),
                               logical(length(blocks)))
  tab <- data.frame(block = blocks)
  for (r in RULES) {
    kg <- kept_g(r)
    kw <- kept_w(r)
    tab[[paste0("gam.", r)]] <- rowMeans(kg[, part])
    tab[[paste0("wafc.", r)]] <- rowMeans(kw[, part])
    tab[[paste0("agree.", r)]] <- rowSums(kg[, part] == kw[, part])
    tab[[paste0("whole.gam.", r)]] <- kg[, 1L]
    tab[[paste0("whole.wafc.", r)]] <- kw[, 1L]
  }
  cat("blocks kept: frequency in the 20 partitions, agreements (of 20),",
      "whole sample\n")
  for (r in RULES) {
    cat("\nrule", r, "\n")
    print(tab[, c("block", paste0(c("gam.", "wafc.", "agree.", "whole.gam.",
                                    "whole.wafc."), r))], row.names = FALSE)
    kg <- kept_g(r)
    kw <- kept_w(r)
    cat(sprintf("same structure: %d of 20 partitions; whole sample: %s\n",
                sum(colSums(kg[, part] != kw[, part]) == 0),
                all(kg[, 1L] == kw[, 1L])))
  }
  mat <- function(f) vapply(part, f, 0)
  rm <- cbind(gam = mat(function(j) g[[j]]$rmse),
              gam.cv1se = mat(function(j) g[[j]]$rules$cv1se$rmse),
              gam.cv = mat(function(j) g[[j]]$rules$cv$rmse),
              wafc.cv1se = mat(function(j) w[[j]]$rows$wafc.cv1se$rmse),
              wafc.cv = mat(function(j) w[[j]]$rows$wafc.cv$rmse))
  cat("\ntest RMSE, mean over the 20 partitions\n")
  print(round(colMeans(rm), 4))
  cat(sprintf("max |rmse of the refit / stored gam.reml - 1|: %.1e\n",
              max(abs(rm[, "gam"] /
                        mat(function(j) a[[j]]$rows$gam.reml$rmse) - 1))))
  cat("\nnorm of each block (median over partitions; whole sample), edf,",
      "threshold\n")
  nrm <- vapply(g, function(z) cell(z$norm), numeric(length(blocks)))
  edf <- vapply(g, function(z) cell(z$edf), numeric(length(blocks)))
  print(data.frame(block = blocks,
                   norm.med = apply(nrm[, part], 1L, median),
                   norm.whole = nrm[, 1L],
                   edf.med = apply(edf[, part], 1L, median),
                   edf.whole = edf[, 1L]), row.names = FALSE, digits = 3)
  for (r in RULES) {
    tt <- vapply(g, function(z) z$rules[[r]]$t, 0)
    cat(sprintf("t %s: median %.3g, range %.3g-%.3g, whole %.3g\n", r,
                median(tt[part]), min(tt[part]), max(tt[part]), tt[1L]))
  }
  cat(sprintf("seconds per split: median %.1f, total %.0f\n",
              median(vapply(g, `[[`, 0, "elapsed")),
              sum(vapply(g, `[[`, 0, "elapsed"))))
  utils::write.csv(tab, file.path(s1_dir, "s1-blocks.csv"), row.names = FALSE)
  per <- do.call(rbind, lapply(g, function(z) {
    data.frame(split = z$split, block = blocks, edf = cell(z$edf),
               norm = cell(z$norm), kept.cv1se = cell(z$rules$cv1se$kept),
               kept.cv = cell(z$rules$cv$kept), rmse = z$rmse,
               rmse.cv1se = z$rules$cv1se$rmse, rmse.cv = z$rules$cv$rmse,
               seconds = z$elapsed)
  }))
  utils::write.csv(per, file.path(s1_dir, "s1-splits.csv"), row.names = FALSE)
}
