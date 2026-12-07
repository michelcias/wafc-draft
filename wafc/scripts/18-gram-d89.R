## wafc/scripts/18-gram-d89.R -- E11.3b: the check of decision D89 on the
## engine of the Gram. The WAFC of the periodic Marylebone application, as
## the compendium fits it (wafc-studies/, base "marylebone.periodic", method
## "wafc"), once with each engine.
##
## From the root of the repository:
##
##   OPENBLAS_NUM_THREADS=1 Rscript wafc/scripts/18-gram-d89.R fit <from> <to>
##       [--workers W] [--engines grpreg,gram]
##   Rscript wafc/scripts/18-gram-d89.R report
##
## Splits 1 to 20 are the partitions of the application; split 0 is the whole
## sample (no test sample, for the time at the largest n). The compendium is
## only read: each unit is fitted by application_unit() with the option
## wafc.engine set, and saved in wafc/cache/e113b/d89/, where a unit already
## there is not fitted again. 'fit' writes its process id in 'pid' and, when
## every unit asked is on disk, the file 'done'.
##
## Criterion (D89), in each of the 20 partitions and for both rows (cv1se and
## cv): the same J, the same lambda, the same threshold t and blocks kept,
## and a test RMSE within 0.5% of the one of grpreg.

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
workers <- as.integer(opt("--workers", 1L))
engines <- strsplit(opt("--engines", "grpreg,gram"), ",", fixed = TRUE)[[1L]]
if (length(args) < 1L || !(args[1L] %in% c("fit", "report")) ||
    !all(engines %in% c("grpreg", "gram"))) {
  stop("usage: 18-gram-d89.R fit <from> <to> [--workers W] ",
       "[--engines grpreg,gram] | report", call. = FALSE)
}
mode <- args[1L]
d89_dir <- file.path(root, "wafc", "cache", "e113b", "d89")
dir.create(d89_dir, recursive = TRUE, showWarnings = FALSE)
BASE <- "marylebone.periodic"
d89_path <- function(engine, split) {
  file.path(d89_dir, sprintf("%s-split%02d.rds", engine, split))
}

if (mode == "fit") {
  splits <- seq(as.integer(args[2L]), as.integer(args[3L]))
  stopifnot(all(splits %in% 0:20))
  unlink(file.path(d89_dir, "done"))
  writeLines(as.character(Sys.getpid()), file.path(d89_dir, "pid"))
  setwd(file.path(root, "wafc-studies"))
  for (f in sort(list.files("R", pattern = "\\.[Rr]$", full.names = TRUE))) {
    source(f)
  }
  cfg <- application_config(file.path("config", "application.yaml"),
                            file.path("config", "study.yaml"))
  load_wafc_code(cfg)
  data <- application_data(cfg, BASE)
  b <- cfg[["tuning"]][["basis"]]
  table <- WaveBased::wtable(family = b[["family"]],
                             filter.size = as.integer(b[["filter_size"]]),
                             prec.wavelet = as.integer(b[["prec_wavelet"]]),
                             check = FALSE)
  units <- expand.grid(engine = engines, split = splits,
                       stringsAsFactors = FALSE)
  units <- units[!file.exists(d89_path(units$engine, units$split)), ,
                 drop = FALSE]
  one <- function(i) {
    e <- units$engine[i]
    s <- units$split[i]
    options(wafc.engine = e)
    u <- application_unit(cfg, data, s, "wafc", table)
    err <- unlist(lapply(u[["rows"]], `[[`, "error"))
    if (length(err) > 0L) {
      message(e, " split ", s, ": row error: ", err[1L])
      return(FALSE)
    }
    save_unit(u, d89_path(e, s))
    message(sprintf("%s split %d: %.1f s (n = %d)", e, s, u[["elapsed"]],
                    u[["sizes"]][["ntrain"]]))
    TRUE
  }
  if (nrow(units) > 0L) {
    parallel::mclapply(seq_len(nrow(units)), one, mc.cores = workers,
                       mc.preschedule = FALSE)
  }
  want <- expand.grid(engine = engines, split = splits,
                      stringsAsFactors = FALSE)
  missing <- !file.exists(d89_path(want$engine, want$split))
  if (any(missing)) stop(sum(missing), " unit(s) failed.", call. = FALSE)
  file.create(file.path(d89_dir, "done"))
} else {
  rel <- function(a, b) abs(a / b - 1)
  rows <- list()
  for (s in 0:20) {
    if (!all(file.exists(d89_path(c("grpreg", "gram"), s)))) next
    u <- lapply(c(grpreg = "grpreg", gram = "gram"),
                function(e) readRDS(d89_path(e, s)))
    for (lab in c("wafc.cv1se", "wafc.cv")) {
      a <- u$grpreg$rows[[lab]]
      b <- u$gram$rows[[lab]]
      drmse <- if (s == 0L) NA_real_ else rel(b$rmse, a$rmse)
      rows[[length(rows) + 1L]] <- data.frame(
        split = s, rule = sub("wafc.", "", lab, fixed = TRUE),
        n = u$gram$sizes$ntrain, J = b$J,
        same.J = identical(a$J, b$J), dlambda = rel(b$lambda, a$lambda),
        dt = if (a$t == b$t) 0 else rel(b$t, a$t),
        same.blocks = identical(a$blocks, b$blocks),
        rmse = b$rmse, drmse = drmse,
        s.grpreg = u$grpreg$elapsed, s.gram = u$gram$elapsed)
    }
  }
  if (length(rows) == 0L) stop("no split with both engines in ", d89_dir)
  tab <- do.call(rbind, rows)
  utils::write.csv(tab, file.path(d89_dir, "d89.csv"), row.names = FALSE)
  ## two levels of a path differ by about 7%, so 1e-6 reads "the same one"
  ok <- tab$same.J & tab$dlambda < 1e-6 & tab$dt < 1e-6 & tab$same.blocks &
    (is.na(tab$drmse) | tab$drmse <= 0.005)
  part <- tab$split > 0L
  good <- tapply(ok[part], tab$split[part], all)
  once <- !duplicated(tab$split)
  cat(sprintf("partitions passing D89: %d of %d (20 needed)\n",
              sum(good), length(good)))
  cat(sprintf("max relative difference: lambda %.1e, t %.1e, rmse %.1e\n",
              max(tab$dlambda), max(tab$dt),
              if (any(part)) max(tab$drmse[part]) else NA_real_))
  cat(sprintf("seconds per fit (median): grpreg %.1f, gram %.1f, ratio %.1f\n",
              median(tab$s.grpreg[once]), median(tab$s.gram[once]),
              median(tab$s.grpreg[once] / tab$s.gram[once])))
  w <- tab[once, c("split", "n", "J", "s.grpreg", "s.gram")]
  print(w, row.names = FALSE, digits = 4)
}
