## wafc/scripts/17-app-periodic.R -- E9.3b: Marylebone Road with two periodic
## modulators, the wind direction and the hour of the day (G3(b)).
##
## From the root of the repository:
##
##   Rscript wafc/scripts/17-app-periodic.R dry
##   Rscript wafc/scripts/17-app-periodic.R fit <from> <to> [--workers W]
##                                          [--methods a,b,...]
##   Rscript wafc/scripts/17-app-periodic.R report
##
## Splits 1 to 20 are the partitions by block (a week) of the sample without
## 2005, seeded by the key "marylebone.periodic" (appended here to the keys
## of config/application.yaml, which is not changed). The rows of 2005-01-01
## onwards are outside every partition and every fit: the script refuses to
## use them (option --final, not implemented).
##
## Specification (card E9.3b, fixed before any fit).
##  - Rows: those of data/marylebone.rds, in order, before 2005-01-01.
##    Response Y = NO2 + O3; linear covariates X = (1, NOx/100).
##  - Modulators, both in [0, 1) and periodic. wd: the ERA5 wind direction
##    taken to the middle of the hour as prepare.R takes the speed, but by
##    interpolating sin and cos (circular angle), over 360. hr: (hour GMT +
##    0.5)/24, which has 24 distinct values, so the level J of the WAFC runs
##    from 2 to 4 (2^J <= 16 < 24). The modulators are not rescaled
##    (rescale = FALSE): they are already on the circle of period one.
##  - Methods: wafc (rows cv1se and cv; lambda grid and 10 blocked folds as
##    in the application), gam.reml, gam.gcv and gam.cv in blocked folds with
##    cyclic smooths (bs = "cc", knots 0 and 1) in wd and hr, one per
##    coefficient, the grid of k of the application (5, 10, 20, 40, 80)
##    truncated at the distinct values of each modulator minus one (23 for
##    hr), and gam.ar1 as in E9.3a (rho of the residuals of the fit at the
##    k of gam.reml, over runs of consecutive hours in a block).
##
## Output: wafc/cache/e93b/split-<s>.csv (one row per method; cached by
## split) and, in report mode, wafc/cache/e93b/prediction-periodic.csv.

args <- commandArgs(trailingOnly = TRUE)
if (!file.exists(file.path("wafc", "R", "load.R"))) {
  stop("run from the root of the repository.", call. = FALSE)
}
root <- getwd()
opt <- function(name, default = NULL) {
  i <- match(name, args)
  if (is.na(i)) return(default)
  v <- args[i + 1L]
  args <<- args[-c(i, i + 1L)]
  v
}
workers <- as.integer(opt("--workers", 1L))
methods_only <- opt("--methods")
if ("--final" %in% args) {
  stop("--final is not implemented: the rows of 2005 stay out of every ",
       "fit until the final version.", call. = FALSE)
}
if (length(args) < 1L || !(args[1L] %in% c("dry", "fit", "report"))) {
  stop("usage: 17-app-periodic.R dry | fit <from> <to> [--workers W] ",
       "[--methods a,b] | report", call. = FALSE)
}
mode <- args[1L]

cache_dir <- file.path(root, "wafc", "cache", "e93b")
dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
BASE <- "marylebone.periodic"
LABELS <- c("wafc.cv1se", "wafc.cv", "gam.reml", "gam.gcv", "gam.cv",
            "gam.ar1")
KNOTS <- list(wd = c(0, 1), hr = c(0, 1))

## The compendium: its functions and its configuration, from its own root.
setwd(file.path(root, "wafc-studies"))
for (f in sort(list.files("R", pattern = "\\.[Rr]$", full.names = TRUE))) {
  source(f)
}
cfg <- application_config(file.path("config", "application.yaml"),
                          file.path("config", "study.yaml"))
load_wafc_code(cfg)
cfg[["seeds"]][["keys"]] <- c(unlist(cfg[["seeds"]][["keys"]]), BASE)
cfg[["tuning"]][["J"]] <- 2:4

## wafc_fit_gam() with a cyclic smooth: the same function, the term written
## with bs = 'cc' (the code of wafc/ is not edited).
make_cc_fit <- function() {
  fn <- get("wafc_fit_gam", envir = globalenv())
  txt <- paste(deparse(fn, width.cutoff = 500L), collapse = "\n")
  pat <- "s(%s, k = %d, by = %s)"
  stopifnot(length(gregexpr(pat, txt, fixed = TRUE)[[1L]]) == 1L)
  txt <- sub(pat, "s(%s, bs = 'cc', k = %d, by = %s)", txt, fixed = TRUE)
  out <- eval(parse(text = txt), envir = globalenv())
  environment(out) <- globalenv()
  out
}
wafc_fit_gam <- make_cc_fit()

## ------------------------------------------------------------------ data ---

periodic_data <- function() {
  d <- readRDS(file.path(cfg[["data_dir"]], "marylebone.rds"))
  stopifnot(inherits(d[["date"]], "POSIXct"), !is.unsorted(d[["date"]]))
  w <- utils::read.csv(file.path("data-raw", "marylebone",
                                 "era5-wind-my1-1998-2005.csv"),
                       skip = 3L, check.names = FALSE)
  stopifnot(grepl("direction", names(w)[3L]))
  wt <- as.POSIXct(w[[1L]], format = "%Y-%m-%dT%H:%M", tz = "GMT")
  rad <- w[[3L]] * pi / 180
  xout <- as.numeric(d[["date"]]) + 1800
  sn <- stats::approx(as.numeric(wt), sin(rad), xout = xout)[["y"]]
  cs <- stats::approx(as.numeric(wt), cos(rad), xout = xout)[["y"]]
  wd <- (atan2(sn, cs) * 180 / pi) %% 360 / 360
  wd[!is.na(wd) & wd >= 1] <- 0
  hr <- (as.integer(format(d[["date"]], "%H", tz = "GMT")) + 0.5) / 24
  stopifnot(!anyNA(wd), !anyNA(hr), all(wd >= 0 & wd < 1),
            all(hr > 0 & hr < 1))
  t0 <- as.POSIXct("1998-01-01 00:00:00", tz = "GMT")
  day <- as.numeric(difftime(d[["date"]], t0, units = "days"))
  keep <- d[["date"]] < as.POSIXct("2005-01-01 00:00:00", tz = "GMT")
  d <- d[keep, ]
  list(y = (d[["no2"]] + d[["o3"]]),
       x = cbind(one = 1, nox = d[["nox"]] / 100),
       u = cbind(wd = wd[keep], hr = hr[keep]),
       block = as.integer(floor(day[keep])) %/% 7L,
       date = d[["date"]],
       grid = cbind(wd = seq(0, 1, length.out = cfg[["grid_size"]]),
                    hr = seq(0, 1, length.out = cfg[["grid_size"]])),
       base = BASE)
}
data <- periodic_data()
tm <- as.numeric(data[["date"]]) / 3600

## ------------------------------------------------------------------- dry ---

dry <- function() {
  cat("rows:", length(data[["y"]]), " blocks:", length(unique(data[["block"]])),
      " last date:", format(max(data[["date"]]), tz = "GMT"), "\n")
  cat("rows of 2005 or later in the data:",
      sum(data[["date"]] >= as.POSIXct("2005-01-01", tz = "GMT")), "\n")
  print(summary(data[["u"]][, "wd"]))
  print(summary(data[["u"]][, "hr"]))
  cat("distinct hr:", length(unique(data[["u"]][, "hr"])),
      " distinct wd:", length(unique(data[["u"]][, "wd"])), "\n")
  late <- 0L
  sz <- matrix(NA_integer_, 20L, 4L,
               dimnames = list(NULL, c("ntrain", "ntest", "tr_blocks",
                                       "te_blocks")))
  for (s in 1:20) {
    sp <- application_split(data[["block"]], application_seed(cfg, BASE, s),
                            cfg[["test_fraction"]], cfg[["tuning"]][["nfolds"]])
    rows <- c(sp[["train"]], sp[["test"]])
    late <- late + sum(data[["date"]][rows] >=
                         as.POSIXct("2005-01-01", tz = "GMT"))
    sz[s, ] <- c(length(sp[["train"]]), length(sp[["test"]]),
                 length(unique(data[["block"]][sp[["train"]]])),
                 sp[["test_blocks"]])
  }
  cat("rows of 2005 in the 20 partitions:", late, "\n")
  print(utils::head(sz, 3L))
  cat("sizes over the 20 partitions: ntrain", range(sz[, 1L]), " ntest",
      range(sz[, 2L]), "\n")
}

## ------------------------------------------------------------------- fit ---

kept_string <- function(b) {
  if (is.null(b) || !is.matrix(b) || !any(b)) return("-")
  ij <- which(b, arr.ind = TRUE)
  paste(sprintf("%s:%s", rownames(b)[ij[, 1L]], colnames(b)[ij[, 2L]]),
        collapse = ";")
}

flatten <- function(split, label, r, ctx, extra = list()) {
  if (!is.null(r[["error"]])) {
    return(data.frame(split = split, label = label, rmse = NA_real_,
                      rmse_train = NA_real_, time = NA_real_, nkept = NA,
                      kept = NA_character_, J = NA, k = NA_character_,
                      rho = NA_real_, ntrain = ctx[["sizes"]][["ntrain"]],
                      ntest = ctx[["sizes"]][["ntest"]],
                      error = r[["error"]], stringsAsFactors = FALSE))
  }
  data.frame(split = split, label = label, rmse = r[["rmse"]],
             rmse_train = r[["rmse_train"]], time = r[["time"]],
             nkept = if (is.matrix(r[["blocks"]])) sum(r[["blocks"]]) else NA,
             kept = kept_string(r[["blocks"]]),
             J = if (is.null(r[["J"]])) NA else r[["J"]],
             k = if (is.null(extra[["k"]])) NA_character_ else extra[["k"]],
             rho = if (is.null(extra[["rho"]])) NA_real_ else extra[["rho"]],
             ntrain = ctx[["sizes"]][["ntrain"]],
             ntest = ctx[["sizes"]][["ntest"]], error = NA_character_,
             stringsAsFactors = FALSE)
}

## The spline with AR(1) error: the k of gam.reml, rho of the residuals of
## the fit without the AR term over consecutive hours of the same block.
fit_ar1 <- function(ctx, tr, reml_row) {
  t0 <- elapsed()
  kk <- as.integer(strsplit(reml_row[["k"]], ",", fixed = TRUE)[[1L]])
  trn <- ctx[["train"]]
  fit1 <- wafc_fit_gam(trn[["x"]], trn[["u"]], trn[["y"]], k = kk,
                       k.select = "none", engine = "bam", knots = KNOTS)
  e <- trn[["y"]] - fit1[["fitted"]]
  blk <- data[["block"]][tr]
  start <- c(TRUE, diff(tm[tr]) > 1 + 1e-6 | diff(blk) != 0)
  ok <- which(!start)
  rho <- sum(e[ok] * e[ok - 1L]) / sqrt(sum(e[ok]^2) * sum(e[ok - 1L]^2))
  if (!is.finite(rho) || abs(rho) >= 1) stop("rho outside (-1, 1): ", rho)
  fit2 <- withCallingHandlers(
    wafc_fit_gam(trn[["x"]], trn[["u"]], trn[["y"]], k = kk,
                 k.select = "none", engine = "bam", knots = KNOTS, rho = rho,
                 AR.start = start),
    warning = function(w) invokeRestart("muffleWarning"))
  pred <- function(x, u) as.numeric(rowSums(x * fit2[["beta"]](u)))
  list(rmse = application_rmse(ctx[["test"]][["y"]],
                               pred(ctx[["test"]][["x"]],
                                    ctx[["test"]][["u"]])),
       rmse_train = application_rmse(trn[["y"]], pred(trn[["x"]],
                                                       trn[["u"]])),
       time = elapsed() - t0, rho = rho, k = reml_row[["k"]])
}

fit_split <- function(s, table, only = NULL) {
  ctx <- application_context(cfg, data, s, table)
  sp <- application_split(data[["block"]], application_seed(cfg, BASE, s),
                          cfg[["test_fraction"]], cfg[["tuning"]][["nfolds"]])
  tr <- sp[["train"]]
  stopifnot(all(data[["date"]][c(tr, sp[["test"]])] <
                  as.POSIXct("2005-01-01", tz = "GMT")))
  tun <- cfg[["tuning"]]
  tun[["k"]] <- unlist(tun[["k"]])
  want <- function(l) is.null(only) || l %in% only
  out <- list()
  gam_opts <- function(sel) list(k.select = sel, engine = "bam",
                                 knots = KNOTS)
  comp <- function(label, sel) {
    r <- application_fit_competitor(ctx, tun, gam_opts(sel), label, "gam",
                                    list(k = tun[["k"]]))[[label]]
    list(r = r, k = if (is.null(r[["k"]])) NA_character_
         else paste(r[["k"]], collapse = ","))
  }
  if (want("wafc.cv1se") || want("wafc.cv")) {
    rows <- application_fit_wafc(ctx, tun, list(rescale = FALSE))
    for (lab in c("wafc.cv1se", "wafc.cv")) {
      if (want(lab)) out[[lab]] <- flatten(s, lab, rows[[lab]], ctx)
    }
  }
  reml <- NULL
  for (spec in list(c("gam.reml", "reml"), c("gam.gcv", "gcv"),
                    c("gam.cv", "cv"))) {
    lab <- spec[1L]
    if (!want(lab) && !(lab == "gam.reml" && want("gam.ar1"))) next
    z <- comp(lab, spec[2L])
    if (lab == "gam.reml") reml <- z
    if (want(lab)) out[[lab]] <- flatten(s, lab, z[["r"]], ctx,
                                         list(k = z[["k"]]))
  }
  if (want("gam.ar1")) {
    out[["gam.ar1"]] <- tryCatch({
      if (is.null(reml) || !is.null(reml[["r"]][["error"]])) {
        stop("gam.reml failed, so k is not available")
      }
      r <- fit_ar1(ctx, tr, list(k = reml[["k"]]))
      flatten(s, "gam.ar1", c(r, list(blocks = NULL)), ctx,
              list(k = r[["k"]], rho = r[["rho"]]))
    }, error = function(e) {
      flatten(s, "gam.ar1", list(error = gsub("\\s+", " ",
                                              conditionMessage(e))), ctx)
    })
  }
  do.call(rbind, out)
}

run_split <- function(s, table) {
  path <- file.path(cache_dir, sprintf("split-%02d.csv", s))
  if (file.exists(path) && is.null(methods_only)) {
    message("split ", s, ": cached")
    return(invisible(path))
  }
  only <- if (is.null(methods_only)) NULL else
    strsplit(methods_only, ",", fixed = TRUE)[[1L]]
  t0 <- elapsed()
  res <- fit_split(s, table, only)
  if (!is.null(only)) path <- file.path(cache_dir, sprintf("part-%02d.csv", s))
  tmp <- paste0(path, ".tmp")
  utils::write.csv(res, tmp, row.names = FALSE)
  file.rename(tmp, path)
  message(sprintf("split %d: %.1f s | %s", s, elapsed() - t0,
                  paste(sprintf("%s %.4f (%.0f s)", res[["label"]],
                                res[["rmse"]], res[["time"]]),
                        collapse = " | ")))
  invisible(path)
}

## ---------------------------------------------------------------- report ---

report <- function() {
  files <- sprintf(file.path(cache_dir, "split-%02d.csv"), 1:20)
  miss <- files[!file.exists(files)]
  if (length(miss) > 0L) stop(length(miss), " of 20 splits are missing.")
  all <- do.call(rbind, lapply(files, utils::read.csv,
                               stringsAsFactors = FALSE))
  K <- 1:20
  R <- vapply(LABELS, function(l) {
    d <- all[all[["label"]] == l, ]
    d[["rmse"]][match(K, d[["split"]])]
  }, numeric(length(K)))
  rownames(R) <- K
  one <- all[all[["label"]] == "gam.reml", ]
  nte <- one[["ntest"]][match(K, one[["split"]])]
  ntr <- one[["ntrain"]][match(K, one[["split"]])]
  nb <- sqrt((1 / length(K) + mean(nte / ntr)) / (1 / length(K)))
  splines <- c("gam.reml", "gam.gcv", "gam.cv", "gam.ar1")
  best <- apply(R[, splines, drop = FALSE], 1L, min)
  best_lab <- splines[which.min(colMeans(R[, splines], na.rm = TRUE))]
  rowfor <- function(l) {
    n <- sum(!is.na(R[, l]))
    d <- R[, l] - R[, best_lab]
    sdd <- stats::sd(d, na.rm = TRUE)
    data.frame(label = l, partitions = n, rmse = mean(R[, l], na.rm = TRUE),
               se = stats::sd(R[, l], na.rm = TRUE) / sqrt(n),
               ratio_best_spline = mean(R[, l] / best, na.rm = TRUE),
               versus = best_lab, diff = mean(d, na.rm = TRUE),
               diff_se = sdd / sqrt(n), diff_se_nb = nb * sdd / sqrt(n),
               wins = mean(R[, l] < R[, best_lab], na.rm = TRUE),
               nb_factor = nb, time_mean = mean(all[["time"]][all[["label"]] ==
                                                                l], na.rm = TRUE),
               row.names = NULL, stringsAsFactors = FALSE)
  }
  tab <- do.call(rbind, lapply(LABELS, rowfor))
  utils::write.csv(tab, file.path(cache_dir, "prediction-periodic.csv"),
                   row.names = FALSE)
  print(format(tab[, c("label", "partitions", "rmse", "se",
                       "ratio_best_spline", "diff", "diff_se", "diff_se_nb",
                       "wins")], digits = 4), row.names = FALSE)
  cat("best spline (mean rmse):", best_lab, "\n")
  ## the blocks kept by the WAFC, over the partitions
  for (l in c("wafc.cv1se", "wafc.cv")) {
    d <- all[all[["label"]] == l, ]
    sets <- vapply(strsplit(d[["kept"]], ";", fixed = TRUE),
                   function(z) paste(sort(z), collapse = ";"), "")
    ks <- unlist(strsplit(d[["kept"]], ";", fixed = TRUE))
    ks <- ks[ks != "-"]
    cat(sprintf("\n%s: frequency of each kept block over %d partitions\n", l,
                nrow(d)))
    print(table(factor(ks, levels = c("one:wd", "one:hr", "nox:wd",
                                      "nox:hr"))))
    tb <- sort(table(sets), decreasing = TRUE)
    cat("most frequent structure:", names(tb)[1L], "in", tb[[1L]], "of",
        nrow(d), "\n")
    has <- function(m) vapply(strsplit(d[["kept"]], ";", fixed = TRUE),
                              function(z) any(grepl(paste0(":", m, "$"), z)),
                              NA)
    cat("both modulators kept (wd and hr in some block):",
        sum(has("wd") & has("hr")), "of", nrow(d), "\n")
    cat("ratio to the best spline:", format(tab[tab[["label"]] == l,
                                               "ratio_best_spline"],
                                           digits = 4), "\n")
  }
  cat("\nnot converged / errors:", sum(!is.na(all[["error"]])), "\n")
}

## ------------------------------------------------------------------ main ---

if (mode == "dry") {
  dry()
} else if (mode == "fit") {
  rng <- as.integer(args[2:3])
  if (length(rng) != 2L || anyNA(rng) || rng[1L] < 1L || rng[2L] > 20L) {
    stop("fit needs <from> <to> within 1..20.", call. = FALSE)
  }
  b <- cfg[["tuning"]][["basis"]]
  table <- WaveBased::wtable(family = b[["family"]],
                             filter.size = as.integer(b[["filter_size"]]),
                             prec.wavelet = as.integer(b[["prec_wavelet"]]),
                             check = FALSE)
  ss <- seq.int(rng[1L], rng[2L])
  if (workers > 1L) {
    parallel::mclapply(ss, run_split, table = table, mc.cores = workers,
                       mc.preschedule = FALSE)
  } else {
    for (s in ss) run_split(s, table)
  }
} else {
  report()
}
