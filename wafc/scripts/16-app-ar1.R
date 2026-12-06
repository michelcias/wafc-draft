## wafc/scripts/16-app-ar1.R -- E9.3a: the spline with AR(1) error ("gam.ar1")
## in the two applications, on the partitions of step E6.2.
##
## From the root of the repository:
##
##   Rscript wafc/scripts/16-app-ar1.R <base> fit <from> <to> [--workers W]
##   Rscript wafc/scripts/16-app-ar1.R <base> report
##
## <base> is marylebone.ukair or beijing.heat (marylebone, beijing).
## Splits 0 (the whole sample) to 20 are those of wafc-studies/config/
## application.yaml, built by application_context() with the same seeds.
##
## Specification (card E9.3a, step 2). In each split the basis dimension k
## is the one gam.reml chose in that split (results/tables/choices-*.csv).
## Fit 1: bam, method = "fREML", discrete = TRUE, the formula of gam.reml
## (wafc_fit_gam with k fixed, engine "bam"), no AR term. rho: lag-1
## correlation of the training residuals y - fitted, over pairs of
## consecutive rows of the same run. A run is a stretch of rows in the
## training sample with no gap longer than one hour (from the date and the
## hour of the data file) and in the same block (week). Fit 2: the same bam
## with rho and AR.start (TRUE at the first row of each run). The test
## prediction is the mean of fit 2 (the AR error is not used), like that of
## the other methods.
##
## Output: wafc/cache/e93a/<base>/split-<s>.csv (cached by split; an
## existing file is skipped) and, in report mode,
## wafc/cache/e93a/prediction-ar1-<base>.csv.

args <- commandArgs(trailingOnly = TRUE)
if (!file.exists(file.path("wafc", "R", "load.R"))) {
  stop("run from the root of the repository.", call. = FALSE)
}
root <- getwd()
workers <- 1L
i <- match("--workers", args)
if (!is.na(i)) {
  workers <- as.integer(args[i + 1L])
  args <- args[-c(i, i + 1L)]
}
if (length(args) < 2L) {
  stop("usage: 16-app-ar1.R <base> fit <from> <to> [--workers W] | ",
       "<base> report", call. = FALSE)
}
base <- c(marylebone = "marylebone.ukair", beijing = "beijing.heat")[args[1L]]
if (is.na(base)) base <- args[1L]
mode <- args[2L]
if (!(base %in% c("marylebone.ukair", "beijing.heat"))) {
  stop("unknown base: ", base, call. = FALSE)
}
if (!(mode %in% c("fit", "report"))) stop("unknown mode: ", mode, call. = FALSE)

cache_dir <- file.path(root, "wafc", "cache", "e93a")
out_dir <- file.path(cache_dir, base)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

## The compendium: its functions and its configuration, from its own root
## (the paths of the configuration are relative to it).
setwd(file.path(root, "wafc-studies"))
for (f in sort(list.files("R", pattern = "\\.[Rr]$", full.names = TRUE))) {
  source(f)
}
cfg <- application_config(file.path("config", "application.yaml"),
                          file.path("config", "study.yaml"))
load_wafc_code(cfg)
data <- application_data(cfg, base)
raw <- readRDS(file.path(cfg[["data_dir"]], data[["def"]][["file"]]))
## Time of each row in hours, to find the runs
tm <- if (inherits(raw[["date"]], "POSIXct")) {
  as.numeric(raw[["date"]]) / 3600
} else {
  as.numeric(raw[["date"]]) * 24 + raw[["hour"]]
}
stopifnot(length(tm) == length(data[["y"]]), !is.unsorted(tm))

choices <- utils::read.csv(file.path(root, "results", "tables",
                                     paste0("choices-", base, ".csv")),
                           stringsAsFactors = FALSE)
reml <- choices[choices[["label"]] == "gam.reml", ]
rownames(reml) <- as.character(reml[["split"]])

## ---------------------------------------------------------------- fit ---

## Runs of the training rows: TRUE at the first row of each run.
run_starts <- function(tm, block) {
  n <- length(tm)
  brk <- c(TRUE, diff(tm) > 1 + 1e-6 | diff(block) != 0)
  stopifnot(length(brk) == n)
  brk
}

## Lag-1 correlation of e between consecutive rows of the same run.
run_rho <- function(e, start) {
  n <- length(e)
  ok <- which(!start)
  a <- e[ok]
  b <- e[ok - 1L]
  sum(a * b) / sqrt(sum(a^2) * sum(b^2))
}

fit_split <- function(s) {
  t0 <- elapsed()
  row <- data.frame(split = s, label = "gam.ar1", rmse = NA_real_,
                    rmse_train = NA_real_, rho = NA_real_,
                    k = NA_character_, time = NA_real_,
                    ntrain = NA_integer_, ntest = NA_integer_,
                    error = NA_character_, conv = NA, stringsAsFactors = FALSE)
  res <- tryCatch({
    ctx <- application_context(cfg, data, s, NULL)
    sp <- application_split(data[["block"]],
                            application_seed(cfg, base, s),
                            if (s == 0L) 0 else cfg[["test_fraction"]],
                            cfg[["tuning"]][["nfolds"]])
    tr <- sp[["train"]]
    stopifnot(identical(ctx[["train"]][["y"]], data[["y"]][tr]))
    row[["ntrain"]] <- ctx[["sizes"]][["ntrain"]]
    row[["ntest"]] <- ctx[["sizes"]][["ntest"]]
    ref <- reml[as.character(s), ]
    if (row[["ntrain"]] != ref[["ntrain"]] || row[["ntest"]] != ref[["ntest"]]) {
      stop(sprintf("ntrain/ntest %d/%d differ from choices-%s.csv (%d/%d)",
                   row[["ntrain"]], row[["ntest"]], base, ref[["ntrain"]],
                   ref[["ntest"]]))
    }
    row[["k"]] <- ref[["k"]]
    kk <- as.integer(strsplit(ref[["k"]], ",", fixed = TRUE)[[1L]])
    trn <- ctx[["train"]]
    fit1 <- wafc_fit_gam(trn[["x"]], trn[["u"]], trn[["y"]], k = kk,
                         k.select = "none", engine = "bam")
    e <- trn[["y"]] - fit1[["fitted"]]
    start <- run_starts(tm[tr], data[["block"]][tr])
    rho <- run_rho(e, start)
    row[["rho"]] <- rho
    if (!is.finite(rho) || abs(rho) >= 1) stop("rho outside (-1, 1): ", rho)
    warn <- character(0)
    fit2 <- withCallingHandlers(
      wafc_fit_gam(trn[["x"]], trn[["u"]], trn[["y"]], k = kk,
                   k.select = "none", engine = "bam", rho = rho,
                   AR.start = start),
      warning = function(w) {
        warn <<- c(warn, conditionMessage(w))
        invokeRestart("muffleWarning")
      })
    row[["conv"]] <- isTRUE(as.logical(fit2[["fit"]][["mgcv.conv"]]))
    ## the mean of the fit, as predict.wafc_competitor() does it
    pred <- function(x, u) as.numeric(rowSums(x * fit2[["beta"]](u)))
    row[["rmse_train"]] <- application_rmse(trn[["y"]],
                                            pred(trn[["x"]], trn[["u"]]))
    if (!is.null(ctx[["test"]])) {
      row[["rmse"]] <- application_rmse(
        ctx[["test"]][["y"]], pred(ctx[["test"]][["x"]], ctx[["test"]][["u"]]))
    }
    NULL
  }, error = function(e) e)
  if (inherits(res, "error")) {
    row[["error"]] <- gsub("\\s+", " ", conditionMessage(res))
  }
  row[["time"]] <- elapsed() - t0
  row
}

run_split <- function(s) {
  path <- file.path(out_dir, sprintf("split-%02d.csv", s))
  if (file.exists(path)) {
    message("[", base, "] split ", s, ": cached")
    return(invisible(path))
  }
  row <- fit_split(s)
  tmp <- paste0(path, ".tmp")
  utils::write.csv(row, tmp, row.names = FALSE)
  file.rename(tmp, path)
  message(sprintf("[%s] split %d: rmse %.4f rho %.4f time %.1f s%s", base, s,
                  row[["rmse"]], row[["rho"]], row[["time"]],
                  if (is.na(row[["error"]])) "" else paste0(" ERROR ",
                                                           row[["error"]])))
  invisible(path)
}

## ------------------------------------------------------------- report ---

report <- function() {
  files <- sprintf(file.path(out_dir, "split-%02d.csv"), 1:20)
  miss <- files[!file.exists(files)]
  if (length(miss) > 0L) stop(length(miss), " of 20 splits are missing.")
  ar <- do.call(rbind, lapply(files, utils::read.csv,
                              stringsAsFactors = FALSE))
  K <- 1:20
  col <- function(lab) {
    d <- choices[choices[["label"]] == lab & choices[["split"]] %in% K, ]
    d[["rmse"]][match(K, d[["split"]])]
  }
  R <- cbind(gam.ar1 = ar[["rmse"]][match(K, ar[["split"]])],
             gam.reml = col("gam.reml"), gam.gcv = col("gam.gcv"),
             wafc.cv1se = col("wafc.cv1se"), wafc.cv = col("wafc.cv"))
  rownames(R) <- K
  ntr <- reml[as.character(K), "ntrain"]
  nte <- reml[as.character(K), "ntest"]
  rho_nb <- mean(nte / ntr)
  sdt <- mean(vapply(K, function(s) {
    sp <- application_split(data[["block"]], application_seed(cfg, base, s),
                            cfg[["test_fraction"]],
                            cfg[["tuning"]][["nfolds"]])
    stats::sd(data[["y"]][sp[["test"]]])
  }, 0))
  nb <- sqrt((1 / nrow(R) + rho_nb) / (1 / nrow(R)))
  best <- apply(R[, c("gam.reml", "gam.gcv")], 1L, min)
  one <- function(lab, ref) {
    n <- sum(!is.na(R[, lab]))
    d <- R[, lab] - R[, ref]
    sdd <- stats::sd(d, na.rm = TRUE)
    data.frame(label = lab, partitions = n,
               rmse = mean(R[, lab], na.rm = TRUE),
               se = stats::sd(R[, lab], na.rm = TRUE) / sqrt(n),
               ratio_best_spline = mean(R[, lab] / best, na.rm = TRUE),
               versus = ref, diff = mean(d, na.rm = TRUE),
               diff_se = sdd / sqrt(n), diff_se_nb = nb * sdd / sqrt(n),
               wins = mean(R[, lab] < R[, ref], na.rm = TRUE),
               r2 = 1 - (mean(R[, lab], na.rm = TRUE) / sdt)^2,
               nb_factor = nb, row.names = NULL, stringsAsFactors = FALSE)
  }
  tab <- rbind(one("gam.ar1", "gam.reml"), one("gam.ar1", "wafc.cv1se"))
  utils::write.csv(tab, file.path(cache_dir,
                                  paste0("prediction-ar1-", base, ".csv")),
                   row.names = FALSE)
  ## Check of the computation against the published table (gam.reml row)
  pub <- utils::read.csv(file.path(root, "results", "tables",
                                   paste0("prediction-", base, ".csv")),
                         stringsAsFactors = FALSE)
  pr <- pub[pub[["label"]] == "gam.reml", ]
  mine <- one("gam.reml", "gam.reml")
  message(sprintf("check gam.reml: rmse %.6f vs %.6f, se %.6f vs %.6f",
                  mine[["rmse"]], pr[["rmse"]], mine[["se"]], pr[["se"]]))
  print(format(tab, digits = 4), row.names = FALSE)
  message(sprintf("rho: min %.3f median %.3f max %.3f; errors %d; ",
                  min(ar[["rho"]]), stats::median(ar[["rho"]]),
                  max(ar[["rho"]]), sum(!is.na(ar[["error"]]))),
          "not converged ", sum(!ar[["conv"]]))
}

if (mode == "fit") {
  rng <- as.integer(args[3:4])
  if (length(rng) != 2L || anyNA(rng) || rng[1L] < 0L || rng[2L] > 20L) {
    stop("fit needs <from> <to> within 0..20.", call. = FALSE)
  }
  ss <- seq.int(rng[1L], rng[2L])
  if (workers > 1L) {
    parallel::mclapply(ss, run_split, mc.cores = workers,
                       mc.preschedule = FALSE)
  } else {
    for (s in ss) run_split(s)
  }
} else {
  report()
}
