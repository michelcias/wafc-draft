## wafc/scripts/24-app-time.R -- E11.7 (decisions D145, D152): the time per fit
## of every row of Table 5 of the application, on an idle machine.
##
## From wafc-studies/ (so that renv is active):
##
##   OPENBLAS_NUM_THREADS=1 Rscript ../wafc/scripts/24-app-time.R <from> <to>
##       [--done FILE]
##
## One fit at a time, each started only when the 1-minute load average is below
## 3 (the script stops after 1 h of waiting for one fit). The fits are those of
## the compendium (application_methods) and of 21-app-many.R, on the partitions
## of marylebone.periodic; the WAFC is forced to engine = "gram".
##
## `seconds` is the wall time of a complete fit, with the choice of (J, lambda)
## or of k:
##   WAFC            search + fold refits + the threshold of the row
##   GAM             the search over k (the compendium's time)
##   GAM (AR1)       the whole unit: the REML search over k and the AR refits
##                   (seconds_row is the compendium's, without the search)
##   GAM (CV) thr.   the gam.cv fit + the fold refits + the threshold of the row
## Writes (appending after each fit)
## wafc-studies/results/application/tables/time-marylebone.csv.

args <- commandArgs(trailingOnly = TRUE)
done <- NULL
i <- match("--done", args)
if (!is.na(i)) {
  done <- args[i + 1L]
  args <- args[-c(i, i + 1L)]
}
stopifnot(file.exists(file.path("config", "application.yaml")),
          length(args) == 2L, Sys.getenv("OPENBLAS_NUM_THREADS") == "1")
splits <- seq(as.integer(args[1L]), as.integer(args[2L]))
root <- normalizePath("..")
csv <- file.path("results", "application", "tables", "time-marylebone.csv")
dir.create(dirname(csv), recursive = TRUE, showWarnings = FALSE)

for (f in sort(list.files("R", pattern = "\\.[Rr]$", full.names = TRUE))) {
  source(f, local = globalenv())
}
cfg0 <- application_config(file.path("config", "application.yaml"),
                           file.path("config", "study.yaml"))
load_wafc_code(cfg0)
b <- cfg0[["tuning"]][["basis"]]
table <- WaveBased::wtable(family = b[["family"]],
                           filter.size = as.integer(b[["filter_size"]]),
                           prec.wavelet = as.integer(b[["prec_wavelet"]]),
                           check = FALSE)

gram <- new.env()
gram$paths <- 0L
gram$fallback <- 0L
original_gram <- get("wafc_fit_gram", envir = globalenv())
assign("wafc_fit_gram", function(...) {
  out <- original_gram(...)
  gram$paths <- gram$paths + 1L
  if (inherits(out, "wafc_gram_fallback")) gram$fallback <- gram$fallback + 1L
  out
}, envir = globalenv())

BASES <- c(nine = "marylebone.many", four = "marylebone.periodic")
DATA <- lapply(BASES, function(x) application_data(cfg0, x))
CFG <- lapply(BASES, function(x) application_for(cfg0, x))

context <- function(model, s) {
  d <- DATA[[model]]
  d[["base"]] <- "marylebone.periodic"  # the partitions of that base
  application_context(CFG[[model]], d, s, table)
}
reference <- function(model, method, s) {
  if (model == "nine") {
    readRDS(file.path(root, "wafc", "cache", "e112c",
                      sprintf("%s-split%02d.rds", method, s)))
  } else {
    readRDS(file.path("results", "application", "units",
                      "marylebone.periodic", method,
                      sprintf("split%02d.rds", s)))
  }
}

load1 <- function() scan("/proc/loadavg", quiet = TRUE, what = "")[1L]
wait_idle <- function() {
  t0 <- elapsed()
  while ((l <- as.numeric(load1())) >= 3) {
    if (elapsed() - t0 > 3600) stop("machine not idle after 1 h.")
    Sys.sleep(15)
  }
  c(load = l, waited = elapsed() - t0)
}
rel <- function(a, b) max(abs(a - b) / pmax(abs(b), .Machine$double.eps))

record <- function(row, s, seconds, seconds_row, idle, J = NA, k = NA,
                   lambda = NA, t = NA, reldiff, same, engine) {
  d <- data.frame(row = row, split = s, seconds = round(seconds, 3),
                  seconds_row = round(seconds_row, 3),
                  load_before = idle[["load"]],
                  load_after = as.numeric(load1()),
                  waited = round(idle[["waited"]]), J = J,
                  k = paste(k, collapse = " "), lambda = lambda, t = t,
                  reldiff = signif(reldiff, 3), same_choice = same,
                  engine = engine, gram_paths = gram$paths,
                  gram_fallback = gram$fallback,
                  date = format(Sys.time(), "%Y-%m-%d %H:%M:%S"))
  new <- !file.exists(csv)
  utils::write.table(d, csv, sep = ",", row.names = FALSE, col.names = new,
                     append = !new)
  message(sprintf("%-12s split %d: %.1f s (load %.2f, same %s)", row, s,
                  seconds, idle[["load"]], same))
}

fit_unit <- function(model, method, s) {
  cfg <- CFG[[model]]
  ctx <- context(model, s)
  o <- cfg[["method_options"]][[method]]
  if (is.null(o)) o <- list()
  if (method == "wafc") o[["engine"]] <- "gram"
  idle <- wait_idle()
  gram$paths <- 0L
  gram$fallback <- 0L
  t0 <- elapsed()
  res <- application_methods[[method]][["fit"]](ctx, cfg[["tuning"]], o)
  total <- elapsed() - t0
  err <- unlist(lapply(res, `[[`, "error"))
  if (length(err) > 0L) stop(model, " ", method, ": ", err[1L])
  ref <- reference(model, method, s)[["rows"]]
  n <- if (model == "nine") "9" else "4"
  if (method == "wafc") {
    stopifnot(gram$paths > 0L)
    for (r in c("cv1se", "cv")) {
      x <- res[[paste0("wafc.", r)]]
      y <- ref[[paste0("wafc.", r)]]
      d <- rel(c(x[["lambda"]], x[["t"]]), c(y[["lambda"]], y[["t"]]))
      record(paste0("wafc", n, if (r == "cv") ".min" else ".1se"), s,
             x[["time"]], x[["time"]], idle, J = x[["J"]],
             lambda = x[["lambda"]], t = x[["t"]], reldiff = d,
             same = x[["J"]] == y[["J"]] && d < 1e-5 &&
               identical(x[["blocks"]], y[["blocks"]]), engine = "gram")
    }
  } else {
    x <- res[[method]]
    y <- ref[[method]]
    record(paste0("gam", n, ".", sub("^gam\\.", "", method)), s,
           if (method == "gam.ar1") total else x[["time"]], x[["time"]], idle,
           k = x[["k"]], reldiff = rel(x[["rmse"]], y[["rmse"]]),
           same = isTRUE(all.equal(as.numeric(x[["k"]]),
                                   as.numeric(y[["k"]]))), engine = "bam")
  }
}

fit_gthr <- function(s) {
  cfg <- CFG[["nine"]]
  ctx <- context("nine", s)
  o <- cfg[["method_options"]][["gam.cv"]]
  o[["knots"]] <- lapply(o[["knots"]], as.numeric)
  tr <- ctx[["train"]]
  idle <- wait_idle()
  gram$paths <- 0L
  gram$fallback <- 0L
  restore_stream(ctx)
  t0 <- elapsed()
  f <- do.call(wafc_competitor,
               c(list(method = "gam", tr[["x"]], tr[["u"]], tr[["y"]],
                      active = NULL, foldid = ctx[["foldid"]],
                      wavelet.table = ctx[["table"]]),
                 list(k = cfg[["tuning"]][["k"]]), o))
  prep <- wafc_gthr_prepare(f, tr[["x"]], tr[["u"]], tr[["y"]],
                            ctx[["foldid"]])
  common <- elapsed() - t0
  ref <- reference("nine", "gthr.cv", s)[["gthr"]]
  for (r in c("cv1se", "cv")) {
    t1 <- elapsed()
    th <- wafc_threshold_generic(prep, r)
    sec <- common + elapsed() - t1
    t <- th[["extra"]][["t"]]
    d <- rel(t, ref[["rules"]][[r]][["t"]])
    record(paste0("gam9.cv", if (r == "cv") ".min" else ".1se"), s, sec, sec,
           idle, k = f[["extra"]][["k"]], t = t, reldiff = d,
           same = d < 1e-5 && isTRUE(all.equal(
             as.numeric(f[["extra"]][["k"]]), as.numeric(ref[["k"]]))),
           engine = "bam")
  }
}

for (s in splits) {
  fit_unit("nine", "wafc", s)
  for (m in c("gam.reml", "gam.gcv", "gam.cv", "gam.ar1")) {
    fit_unit("nine", m, s)
  }
  fit_gthr(s)
  fit_unit("four", "wafc", s)
  fit_unit("four", "gam.reml", s)
}
if (!is.null(done)) writeLines("done", done)
