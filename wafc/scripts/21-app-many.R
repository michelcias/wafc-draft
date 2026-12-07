## wafc/scripts/21-app-many.R -- E11.2c (decision D144, RV1 R2): the
## application with nine blocks, base "marylebone.many" of the compendium
## (wafc-studies/), specified in docs/desenho-E11.2c.md before any fit.
##
## From the root of the repository:
##
##   OPENBLAS_NUM_THREADS=1 Rscript wafc/scripts/21-app-many.R fit <from> <to>
##       [--workers W] [--methods wafc,gam.reml,gam.gcv,gam.cv,gam.ar1,gthr]
##   Rscript wafc/scripts/21-app-many.R report
##
## A unit is one (split, method). The methods are those of the compendium
## for the base (application_methods()), fitted as application_unit() fits
## them, and "gthr", the threshold of the gate G1 on the gam.reml of the base
## (the functions of wafc/R/threshold-competitors.R, as in
## wafc/scripts/19-s1-gam-thr.R; the fold refits keep the cyclic knots).
## "gthr.cv" is the same threshold on the gam.cv of the base, an extension
## outside the frozen design (decision D150): it is fitted only when asked for
## (--methods gthr.cv) and 'report' prints it apart, after the criterion.
## Split 0 is the whole sample; splits 1 to 20 are the partitions of
## "marylebone.periodic": the seed is the one of that base, whose rows and
## weeks are the same, so the test samples are the same and the nine-block
## fits pair with the four-block ones of the compendium. Units are saved in
## wafc/cache/e112c/, where a unit already there is not fitted again; 'fit'
## writes its process id in 'pid' and, when every unit asked is on disk, the
## file 'done'.
##
## 'report' reads the units against the criterion frozen in section 5 of the
## design and writes e112c-blocks.csv and e112c-splits.csv next to them.

args <- commandArgs(trailingOnly = TRUE)
if (!file.exists(file.path("wafc", "R", "load.R"))) {
  stop("run from the root of the repository.", call. = FALSE)
}
root <- getwd()
opt <- function(name, default) {
  i <- match(name, args)
  if (is.na(i)) return(default)
  v <- args[i + 1L]
  args <<- args[-c(i, i + 1L)]
  v
}
METHODS <- c("wafc", "gam.reml", "gam.gcv", "gam.cv", "gam.ar1", "gthr")
GTHR <- c("gthr", "gthr.cv")
workers <- as.integer(opt("--workers", 1L))
methods <- strsplit(opt("--methods", paste(METHODS, collapse = ",")), ",",
                    fixed = TRUE)[[1L]]
if (length(args) < 1L || !(args[1L] %in% c("fit", "report")) ||
    !all(methods %in% c(METHODS, GTHR))) {
  stop("usage: 21-app-many.R fit <from> <to> [--workers W] ",
       "[--methods ", paste(c(METHODS, "gthr.cv"), collapse = ","),
       "] | report",
       call. = FALSE)
}
out_dir <- file.path(root, "wafc", "cache", "e112c")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
BASE <- "marylebone.many"
SEED_BASE <- "marylebone.periodic"
RULES <- c("cv1se", "cv")
SPLINES <- c("gam.reml", "gam.gcv", "gam.cv", "gam.ar1")
e112c_path <- function(method, split) {
  file.path(out_dir, sprintf("%s-split%02d.rds", method, split))
}
periodic_unit <- function(method, split) {
  readRDS(file.path(root, "wafc-studies", "results", "application", "units",
                    SEED_BASE, method, sprintf("split%02d.rds", split)))
}

if (args[1L] == "fit") {
  splits <- seq(as.integer(args[2L]), as.integer(args[3L]))
  stopifnot(all(splits %in% 0:20))
  unlink(file.path(out_dir, "done"))
  writeLines(as.character(Sys.getpid()), file.path(out_dir, "pid"))
  setwd(file.path(root, "wafc-studies"))
  for (f in sort(list.files("R", pattern = "\\.[Rr]$", full.names = TRUE))) {
    source(f, local = globalenv())
  }
  cfg <- application_config(file.path("config", "application.yaml"),
                            file.path("config", "study.yaml"))
  load_wafc_code(cfg)
  data <- application_data(cfg, BASE)
  cfg <- application_for(cfg, BASE)
  ## the partitions of marylebone.periodic: same rows, same weeks, its seed
  seed_data <- data
  seed_data[["base"]] <- SEED_BASE
  b <- cfg[["tuning"]][["basis"]]
  table <- WaveBased::wtable(family = b[["family"]],
                             filter.size = as.integer(b[["filter_size"]]),
                             prec.wavelet = as.integer(b[["prec_wavelet"]]),
                             check = FALSE)

  ## the engine of the block lasso: count the paths the Gram was asked for
  ## and those it sent to grpreg
  gram_count <- new.env()
  original_gram <- get("wafc_fit_gram", envir = globalenv())
  assign("wafc_fit_gram", function(...) {
    out <- original_gram(...)
    gram_count$paths <- gram_count$paths + 1L
    if (inherits(out, "wafc_gram_fallback")) {
      gram_count$fallback <- c(gram_count$fallback, out[["reason"]])
    }
    out
  }, envir = globalenv())

  ## the options of the splines the threshold of G1 is put on: gam.reml
  ## ("gthr") and gam.cv ("gthr.cv")
  gam_options <- function(m) {
    o <- cfg[["method_options"]][[c(gthr = "gam.reml", gthr.cv = "gam.cv")[[m]]]]
    o[["knots"]] <- lapply(o[["knots"]], as.numeric)
    o
  }

  fit_gthr <- function(ctx, gopts) {
    restore_stream(ctx)
    tr <- ctx[["train"]]
    te <- ctx[["test"]]
    t0 <- elapsed()
    f <- do.call(wafc_competitor,
                 c(list(method = "gam", tr[["x"]], tr[["u"]], tr[["y"]],
                        active = NULL, foldid = ctx[["foldid"]],
                        wavelet.table = ctx[["table"]]),
                   list(k = cfg[["tuning"]][["k"]]), gopts))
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
    list(k = f[["extra"]][["k"]], edf = f[["extra"]][["edf"]],
         norm = prep[["N"]], rmse = rmse(f), rules = th,
         candidates = prep[["candidates"]], time.fit = f[["time"]],
         seconds = elapsed() - t0)
  }

  one <- function(i) {
    s <- units$split[i]
    m <- units$method[i]
    t0 <- elapsed()
    ctx <- application_context(cfg, seed_data, s, table)
    ctx[["base"]] <- BASE
    ## the partition is the one of marylebone.periodic
    if (s > 0L) {
      ps <- periodic_unit("wafc", s)[["sizes"]]
      stopifnot(identical(ps[c("ntrain", "ntest", "test_blocks", "blocks")],
                          ctx[["sizes"]][c("ntrain", "ntest", "test_blocks",
                                           "blocks")]),
                isTRUE(all.equal(ps[["sd_test"]], ctx[["sizes"]][["sd_test"]])))
    }
    gram_count$paths <- 0L
    gram_count$fallback <- character(0L)
    res <- try(if (m %in% GTHR) fit_gthr(ctx, gam_options(m)) else {
      o <- cfg[["method_options"]][[m]]
      if (is.null(o)) o <- list()
      application_methods[[m]][["fit"]](ctx, cfg[["tuning"]], o)
    }, silent = TRUE)
    if (inherits(res, "try-error")) {
      message(m, " split ", s, ": ", conditionMessage(attr(res, "condition")))
      return(FALSE)
    }
    err <- if (m %in% GTHR) NULL else unlist(lapply(res, `[[`, "error"))
    if (length(err) > 0L) {
      message(m, " split ", s, ": row error: ", err[1L])
      return(FALSE)
    }
    u <- list(split = s, method = m, sizes = ctx[["sizes"]],
              grid = if (m == "wafc") ctx[["grid"]] else NULL,
              rows = if (m %in% GTHR) NULL else res,
              gthr = if (m %in% GTHR) res else NULL,
              engine = list(option = getOption("wafc.engine", "auto"),
                            gram.paths = gram_count$paths,
                            gram.fallback = gram_count$fallback),
              seed_base = SEED_BASE, elapsed = elapsed() - t0)
    save_unit(u, e112c_path(m, s))
    message(sprintf("%s split %d: %.1f s (n = %d)", m, s, u$elapsed,
                    ctx[["sizes"]][["ntrain"]]))
    TRUE
  }
  units <- expand.grid(method = methods, split = splits,
                       stringsAsFactors = FALSE)
  ## the costliest first
  cost <- c(gthr.cv = 0, gam.cv = 1, gthr = 2, gam.gcv = 3, gam.ar1 = 4, wafc = 5,
            gam.reml = 6)
  units <- units[order(cost[units$method], units$split), , drop = FALSE]
  units <- units[!file.exists(e112c_path(units$method, units$split)), ,
                 drop = FALSE]
  if (nrow(units) > 0L) {
    parallel::mclapply(seq_len(nrow(units)), one, mc.cores = workers,
                       mc.preschedule = FALSE)
  }
  want <- expand.grid(method = methods, split = splits,
                      stringsAsFactors = FALSE)
  missing <- !file.exists(e112c_path(want$method, want$split))
  if (any(missing)) stop(sum(missing), " unit(s) failed.", call. = FALSE)
  file.create(file.path(out_dir, "done"))
} else {
  splits <- 0:20
  part <- 2:21
  stopifnot(all(file.exists(e112c_path(rep(METHODS, each = 21L),
                                      rep(splits, length(METHODS))))))
  U <- lapply(stats::setNames(nm = METHODS), function(m) {
    lapply(splits, function(s) readRDS(e112c_path(m, s)))
  })
  g <- lapply(U$gthr, `[[`, "gthr")
  w <- U$wafc
  nm <- dimnames(g[[1L]]$norm)
  blocks <- as.vector(t(outer(nm[[1L]], nm[[2L]], paste, sep = ":")))
  cell <- function(m) as.vector(t(m[nm[[1L]], nm[[2L]]]))
  kept_g <- function(r) vapply(g, function(z) cell(z$rules[[r]]$kept),
                               logical(length(blocks)))
  kept_w <- function(r) {
    vapply(w, function(z) cell(z$rows[[paste0("wafc.", r)]]$blocks),
           logical(length(blocks)))
  }
  state <- function(f) ifelse(f >= 0.9, "keep", ifelse(f <= 0.1, "zero",
                                                       "unstable"))
  nontrivial <- function(f) any(f >= 0.9) && any(f <= 0.1)

  ## section 5.1 to 5.3 of the design
  tab <- data.frame(block = blocks)
  verdict <- list()
  for (r in RULES) {
    kg <- kept_g(r)
    kw <- kept_w(r)
    fg <- rowMeans(kg[, part])
    fw <- rowMeans(kw[, part])
    tab[[paste0("wafc.", r)]] <- fw
    tab[[paste0("gam.", r)]] <- fg
    tab[[paste0("agree.", r)]] <- rowSums(kg[, part] == kw[, part])
    tab[[paste0("whole.wafc.", r)]] <- kw[, 1L]
    tab[[paste0("whole.gam.", r)]] <- kg[, 1L]
    tab[[paste0("state.wafc.", r)]] <- state(fw)
    tab[[paste0("state.gam.", r)]] <- state(fg)
    d <- abs(fw - fg)
    opposite <- (fw >= 0.9 & !kg[, 1L]) | (fw <= 0.1 & kg[, 1L]) |
      (fg >= 0.9 & !kw[, 1L]) | (fg <= 0.1 & kw[, 1L])
    v <- if (all(d <= 0.15) && all(kg[, 1L] == kw[, 1L])) "same" else
      if (any(d >= 0.25) || any(opposite)) "different" else "near"
    verdict[[r]] <- list(
      wafc.nontrivial = nontrivial(fw), gam.nontrivial = nontrivial(fg),
      comparison = v,
      same.partitions = sum(colSums(kg[, part] != kw[, part]) == 0),
      whole.same = all(kg[, 1L] == kw[, 1L]))
  }
  cat("BLOCKS: frequency kept in the 20 partitions; agreements (of 20);",
      "whole sample (W = WAFC, G = GAM with the G1 threshold)\n")
  for (r in RULES) {
    cat(sprintf("rule %s\n", r))
    o <- tab[, c("block", paste0(c("wafc.", "gam.", "agree."), r))]
    names(o) <- c("block", "f.W", "f.G", "agree")
    o$whole <- paste0(ifelse(tab[[paste0("whole.wafc.", r)]], "W", "-"),
                      ifelse(tab[[paste0("whole.gam.", r)]], "G", "-"))
    print(o, row.names = FALSE, digits = 2)
    v <- verdict[[r]]
    cat(sprintf(paste0("  nontrivial W %s, G %s; comparison: %s; same ",
                       "structure in %d of 20; whole sample same: %s\n"),
                v$wafc.nontrivial, v$gam.nontrivial, v$comparison,
                v$same.partitions, v$whole.same))
  }

  ## section 5.4: prediction
  rmse_of <- function(m, row) {
    vapply(U[[m]][part], function(z) {
      x <- z$rows[[row]]$rmse
      if (is.null(x)) NA_real_ else x
    }, 0)
  }
  rm <- cbind(wafc.cv1se = rmse_of("wafc", "wafc.cv1se"),
              wafc.cv = rmse_of("wafc", "wafc.cv"),
              gthr.cv1se = vapply(g[part], function(z) z$rules$cv1se$rmse, 0),
              gthr.cv = vapply(g[part], function(z) z$rules$cv$rmse, 0),
              gam.reml = rmse_of("gam.reml", "gam.reml"),
              gam.gcv = rmse_of("gam.gcv", "gam.gcv"),
              gam.cv = rmse_of("gam.cv", "gam.cv"),
              gam.ar1 = rmse_of("gam.ar1", "gam.ar1"))
  p4 <- function(m, row) {
    vapply(1:20, function(s) periodic_unit(m, s)$rows[[row]]$rmse, 0)
  }
  rm4 <- cbind(wafc.cv1se = p4("wafc", "wafc.cv1se"),
               wafc.cv = p4("wafc", "wafc.cv"),
               gam.reml = p4("gam.reml", "gam.reml"))
  best <- apply(rm[, SPLINES], 1L, min, na.rm = TRUE)
  cls <- function(ratio) {
    m <- mean(ratio)
    if (m < 0.995 && sum(ratio < 1) >= 15) "gain" else
      if (m >= 0.995 && m <= 1.005) "tie" else "loss"
  }
  pr <- data.frame(row = colnames(rm), rmse = colMeans(rm),
                   vs.best = colMeans(rm / best),
                   wins = colSums(rm < best))
  pr$class <- vapply(colnames(rm), function(j) cls(rm[, j] / best), "")
  cat("\nPREDICTION: test RMSE, mean over 20; ratio to the best spline",
      "(9 blocks) in each partition\n")
  print(pr, row.names = FALSE, digits = 4)
  cat("nine against four blocks (same partitions): mean ratio, wins of 9,",
      "class\n")
  for (j in colnames(rm4)) {
    ratio <- rm[, j] / rm4[, j]
    cat(sprintf("  %-10s 4 blocks %.4f; ratio %.4f; wins %d; %s\n", j,
                mean(rm4[, j]), mean(ratio), sum(ratio < 1), cls(ratio)))
  }

  ## the rest: J, k, the engine, the times, the norms
  J <- vapply(w, function(z) z$rows$wafc.cv1se$J, 0)
  cat(sprintf("\nWAFC J: whole %d; partitions %s\n", J[1L],
              paste(names(table(J[part])), table(J[part]), sep = "x",
                    collapse = " ")))
  cat(sprintf("WAFC engine: %s; Gram paths per unit median %d; fallbacks %d\n",
              w[[1L]]$engine$option,
              as.integer(median(vapply(w, function(z) z$engine$gram.paths, 0))),
              sum(vapply(w, function(z) length(z$engine$gram.fallback), 0))))
  kk <- vapply(g, function(z) paste(z$k, collapse = ","), "")
  cat(sprintf("GAM k (wd,hr,doy): whole %s; partitions %s\n", kk[1L],
              paste(names(table(kk[part])), table(kk[part]), sep = " x",
                    collapse = "; ")))
  secs <- vapply(METHODS, function(m) {
    median(vapply(U[[m]], `[[`, 0, "elapsed"))
  }, 0)
  cat("seconds per unit, median:",
      paste(names(secs), round(secs, 1), sep = " ", collapse = "; "), "\n")
  cat(sprintf("WAFC time row (cv1se) median %.1f s; GAM with threshold %.1f s\n",
              median(vapply(w, function(z) z$rows$wafc.cv1se$time, 0)),
              median(vapply(g, `[[`, 0, "seconds"))))
  for (r in RULES) {
    tt <- vapply(g, function(z) z$rules[[r]]$t, 0)
    tw <- vapply(w, function(z) z$rows[[paste0("wafc.", r)]]$t, 0)
    cat(sprintf("t %s: GAM median %.3g (whole %.3g); WAFC median %.3g (whole %.3g)\n",
                r, median(tt[part]), tt[1L], median(tw[part]), tw[1L]))
  }
  nrm <- vapply(g, function(z) cell(z$norm), numeric(length(blocks)))
  edf <- vapply(g, function(z) cell(z$edf), numeric(length(blocks)))
  nw <- vapply(w, function(z) cell(z$rows$wafc.cv1se$norm),
               numeric(length(blocks)))
  nd <- data.frame(block = blocks,
                   gam.norm.med = apply(nrm[, part], 1L, median),
                   gam.norm.whole = nrm[, 1L],
                   gam.edf.med = apply(edf[, part], 1L, median),
                   wafc.norm.med = apply(nw[, part], 1L, median),
                   wafc.norm.whole = nw[, 1L])
  cat("norms of the blocks (median over partitions; whole sample)\n")
  print(nd, row.names = FALSE, digits = 3)

  tab <- merge(tab, nd, by = "block", sort = FALSE)
  utils::write.csv(tab, file.path(out_dir, "e112c-blocks.csv"),
                   row.names = FALSE)
  utils::write.csv(data.frame(split = 1:20, rm, best = best,
                              four = rm4),
                   file.path(out_dir, "e112c-splits.csv"), row.names = FALSE)
  saveRDS(list(verdict = verdict, prediction = pr),
          file.path(out_dir, "e112c-verdict.rds"))

  ## the extension: the threshold of G1 on gam.cv, outside the design
  if (all(file.exists(e112c_path("gthr.cv", splits)))) {
    gv <- lapply(splits, function(s) {
      readRDS(e112c_path("gthr.cv", s))[["gthr"]]
    })
    ## its unthresholded fit is the gam.cv of the same split
    stopifnot(isTRUE(all.equal(vapply(gv[part], `[[`, 0, "rmse"),
                               unname(rm[, "gam.cv"]), tolerance = 1e-10)))
    cat("\nEXTENSION (outside the frozen design): G1 threshold on gam.cv\n")
    ext <- data.frame(block = blocks)
    for (r in RULES) {
      kv <- vapply(gv, function(z) cell(z$rules[[r]]$kept),
                   logical(length(blocks)))
      kg <- kept_g(r)
      kw <- kept_w(r)
      o <- data.frame(block = blocks, f.W = rowMeans(kw[, part]),
                      f.Greml = rowMeans(kg[, part]),
                      f.Gcv = rowMeans(kv[, part]),
                      whole = paste0(ifelse(kw[, 1L], "W", "-"),
                                     ifelse(kg[, 1L], "R", "-"),
                                     ifelse(kv[, 1L], "C", "-")))
      cat(sprintf("rule %s (whole: W = WAFC, R = gam.reml, C = gam.cv)\n", r))
      print(o, row.names = FALSE, digits = 2)
      x <- vapply(gv[part], function(z) z$rules[[r]]$rmse, 0)
      cat(sprintf(paste0("  rmse %.4f; ratio to the best spline %.4f; wins ",
                         "%d; %s; to WAFC %.4f\n"),
                  mean(x), mean(x / best), sum(x < best), cls(x / best),
                  mean(x / rm[, paste0("wafc.", r)])))
      ext <- cbind(ext, stats::setNames(o[, -1L],
                                        paste0(names(o)[-1L], ".", r)))
    }
    utils::write.csv(ext, file.path(out_dir, "e112c-gthrcv.csv"),
                     row.names = FALSE)
  }
}
