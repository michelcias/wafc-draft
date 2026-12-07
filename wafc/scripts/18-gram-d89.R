## wafc/scripts/18-gram-d89.R -- E11.3b: the check of decision D89 on the
## engine of the Gram. The WAFC of the periodic Marylebone application, as
## the compendium fits it (wafc-studies/, base "marylebone.periodic", method
## "wafc"), once with each engine.
##
## E11.3c adds the two other arms of section 8 of docs/desenho-E11.3.md:
## 'core', the five cells of the core design at n = 2000, 20 replicates, the
## Gram forced against grpreg; and 'big', the time at n about 60000 (the
## periodic Marylebone with no partition, and a sample of each cell of the
## core with J = 4:6, by grpreg once). Each saves its units in
## wafc/cache/e113b/{core,big}/ (a unit there is not fitted again), then
## prints the verdict, writes it as a table and creates the file 'done'.
##
## From the root of the repository:
##
##   OPENBLAS_NUM_THREADS=1 Rscript wafc/scripts/18-gram-d89.R fit <from> <to>
##       [--workers W] [--engines grpreg,gram]
##   Rscript wafc/scripts/18-gram-d89.R report
##   OPENBLAS_NUM_THREADS=1 Rscript wafc/scripts/18-gram-d89.R core
##       [--workers W] [--reps R] [--cells a,b]
##   OPENBLAS_NUM_THREADS=1 Rscript wafc/scripts/18-gram-d89.R big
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
reps <- as.integer(opt("--reps", 20L))
cells <- opt("--cells", NA_character_)
if (length(args) < 1L ||
    !(args[1L] %in% c("fit", "report", "core", "big")) ||
    !all(engines %in% c("grpreg", "gram"))) {
  stop("usage: 18-gram-d89.R fit <from> <to> [--workers W] ",
       "[--engines grpreg,gram] | report | core [--workers W] [--reps R] ",
       "[--cells a,b] | big", call. = FALSE)
}
mode <- args[1L]
d89_dir <- file.path(root, "wafc", "cache", "e113b", "d89")
dir.create(d89_dir, recursive = TRUE, showWarnings = FALSE)
BASE <- "marylebone.periodic"
d89_path <- function(engine, split) {
  file.path(d89_dir, sprintf("%s-split%02d.rds", engine, split))
}

## ---- the arms 'core' and 'big' (E11.3c) ---------------------------------

load_compendium <- function() {
  setwd(file.path(root, "wafc-studies"))
  for (f in sort(list.files("R", pattern = "\\.[Rr]$", full.names = TRUE))) {
    source(f, local = globalenv())
  }
}

## Counts the paths the Gram was asked for and the ones it sent to grpreg,
## the folds of the threshold included.
gram_count <- new.env()
count_gram <- function() {
  original <- get("wafc_fit_gram", envir = globalenv())
  assign("wafc_fit_gram", function(...) {
    out <- original(...)
    gram_count$paths <- gram_count$paths + 1L
    if (inherits(out, "wafc_gram_fallback")) {
      gram_count$fallback <- c(gram_count$fallback, out[["reason"]])
    }
    out
  }, envir = globalenv())
}

## One whole fit with one engine: cv.wafc(), the folds of the threshold and
## the two rules, as the compendium fits the WAFC.
whole_fit <- function(train, test, J, foldid, table, engine) {
  gram_count$paths <- 0L
  gram_count$fallback <- character(0L)
  t0 <- proc.time()[["elapsed"]]
  cv <- cv.wafc(train$x, train$u, train$y, J = J, penalty = "block",
                foldid = foldid, wavelet.table = table, threshold = "none",
                engine = engine)
  ff <- wafc_threshold_folds(cv)
  th <- lapply(c(cv1se = "cv1se", cv = "cv"), function(r) {
    wafc_threshold(cv, rule = r, fold.fits = ff)
  })
  seconds <- proc.time()[["elapsed"]] - t0
  list(J = cv[["J.min"]], lambda = cv[["lambda.min"]],
       index = which.min(abs(cv[["wafc.fit"]][["lambda"]] -
                               cv[["lambda.min"]])),
       rules = lapply(th, function(v) {
         list(t = v[["extra"]][["t"]], kept = v[["extra"]][["kept"]],
              blocks = v[["blocks"]],
              pred = as.numeric(predict(v, test$x, test$u)))
       }),
       f = test$f, y = test$y, n = length(train$y), seconds = seconds,
       paths = gram_count$paths, fallback = gram_count$fallback)
}

## The two engines on one sample, one row per rule of the threshold.
compare_engines <- function(a, b) {
  rmse <- function(p, z) sqrt(mean((p - z)^2))
  do.call(rbind, lapply(names(a$rules), function(r) {
    ra <- a$rules[[r]]
    rb <- b$rules[[r]]
    data.frame(
      rule = r, n = a$n, J = b$J, same.J = identical(a$J, b$J),
      same.index = identical(a$index, b$index),
      dlambda = abs(b$lambda / a$lambda - 1),
      dt = if (ra$t == rb$t) 0 else abs(rb$t / ra$t - 1),
      same.blocks = identical(ra$kept, rb$kept) &&
        identical(ra$blocks, rb$blocks),
      drmse.f = abs(rmse(rb$pred, a$f) / rmse(ra$pred, a$f) - 1),
      drmse.y = abs(rmse(rb$pred, a$y) / rmse(ra$pred, a$y) - 1),
      s.grpreg = a$seconds, s.gram = b$seconds,
      gram.paths = b$paths, gram.fallback = length(b$fallback))
  }))
}

## two levels of a path differ by about 7%, so 1e-6 reads "the same one"
passes <- function(tab) {
  tab$same.J & tab$same.index & tab$dlambda < 1e-6 & tab$dt < 1e-6 &
    tab$same.blocks & tab$drmse.f <= 0.005 & tab$drmse.y <= 0.005
}

arm_dir <- function(arm) {
  d <- file.path(root, "wafc", "cache", "e113b", arm)
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  unlink(file.path(d, "done"))
  writeLines(as.character(Sys.getpid()), file.path(d, "pid"))
  d
}

## Fits a unit unless it is on disk.
cached <- function(path, fit) {
  if (!file.exists(path)) {
    u <- fit()
    saveRDS(u, paste0(path, ".tmp"))
    file.rename(paste0(path, ".tmp"), path)
    message(sprintf("%s: %.1f s", basename(path), u$seconds))
  }
  invisible(TRUE)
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
} else if (mode == "core") {
  out <- arm_dir("core")
  load_compendium()
  cfg <- study_config(file.path("config", "core.yaml"),
                      file.path("config", "study.yaml"))
  load_wafc_code(cfg)
  count_gram()
  n <- 2000L
  tables <- basis_tables(cfg, n)
  tn <- size_tuning(cfg, n)
  ## "mixed", by far the slowest cell, last
  cells <- if (is.na(cells)) c(setdiff(names(cfg$cells), "mixed"), "mixed") else
    strsplit(cells, ",", fixed = TRUE)[[1L]]
  units <- expand.grid(rep = seq_len(reps), cell = cells,
                       stringsAsFactors = FALSE)
  path <- function(cell, rep, engine) {
    file.path(out, sprintf("%s-rep%02d-%s.rds", cell, rep, engine))
  }
  one <- function(i) {
    cell <- units$cell[i]
    r <- units$rep[i]
    cl <- cfg$cells[[cell]]
    st <- unit_settings(cfg, cl, n, "wafc", r)
    ctx <- replicate_context(cfg, cl, n, r, st$seeds, tn,
                             tables[[basis_key(tn$basis)]])
    for (e in c("grpreg", "gram")) {
      cached(path(cell, r, e), function() {
        whole_fit(ctx$train, ctx$test, st$tuning$J, ctx$foldid, ctx$table, e)
      })
    }
    TRUE
  }
  parallel::mclapply(seq_len(nrow(units)), one, mc.cores = workers,
                     mc.preschedule = FALSE)
  done <- file.exists(path(units$cell, units$rep, "grpreg")) &
    file.exists(path(units$cell, units$rep, "gram"))
  if (!all(done)) stop(sum(!done), " replicate(s) failed.", call. = FALSE)
  tab <- do.call(rbind, lapply(seq_len(nrow(units)), function(i) {
    u <- lapply(c("grpreg", "gram"), function(e) {
      readRDS(path(units$cell[i], units$rep[i], e))
    })
    cbind(cell = units$cell[i], rep = units$rep[i],
          compare_engines(u[[1L]], u[[2L]]))
  }))
  utils::write.csv(tab, file.path(out, "core.csv"), row.names = FALSE)
  ok <- passes(tab)
  cat("replicates passing D89 (both rules), time per whole fit (median s)\n")
  for (cell in cells) {
    i <- tab$cell == cell
    once <- i & !duplicated(paste(tab$cell, tab$rep))
    good <- tapply(ok[i], tab$rep[i], all)
    cat(sprintf(paste0("%-14s %2d of %2d  grpreg %7.1f  gram %7.1f  ",
                       "max drmse %.1e  fallbacks %d\n"),
                cell, sum(good), length(good), median(tab$s.grpreg[once]),
                median(tab$s.gram[once]),
                max(tab$drmse.f[i], tab$drmse.y[i]),
                sum(tab$gram.fallback[once])))
  }
  bad <- tab[!ok, c("cell", "rep", "rule", "same.J", "same.index", "dt",
                    "same.blocks", "drmse.f")]
  if (nrow(bad) > 0L) print(head(bad, 20L), row.names = FALSE, digits = 2)
  file.create(file.path(out, "done"))
} else if (mode == "big") {
  out <- arm_dir("big")
  load_compendium()
  cfg <- application_config(file.path("config", "application.yaml"),
                            file.path("config", "study.yaml"))
  load_wafc_code(cfg)
  count_gram()
  data <- application_data(cfg, BASE)
  b <- cfg[["tuning"]][["basis"]]
  table <- WaveBased::wtable(family = b[["family"]],
                             filter.size = as.integer(b[["filter_size"]]),
                             prec.wavelet = as.integer(b[["prec_wavelet"]]),
                             check = FALSE)
  ## the periodic Marylebone with no partition, as the application fits it
  path <- file.path(out, sprintf("marylebone-%s.rds", c("gram", "grpreg")))
  for (k in 1:2) {
    e <- c("gram", "grpreg")[k]
    cached(path[k], function() {
      options(wafc.engine = e)
      gram_count$paths <- 0L
      gram_count$fallback <- character(0L)
      u <- application_unit(cfg, data, 0L, "wafc", table)
      err <- unlist(lapply(u$rows, `[[`, "error"))
      if (length(err) > 0L) stop(err[1L])
      list(unit = u, n = u$sizes$ntrain, seconds = u$elapsed,
           paths = gram_count$paths, fallback = gram_count$fallback)
    })
  }
  options(wafc.engine = NULL)
  ## a sample of 60000 of each cell of the core, J = 4:6
  core <- study_config(file.path("config", "core.yaml"),
                       file.path("config", "study.yaml"))
  nbig <- 60000L
  syn <- expand.grid(engine = "gram", cell = names(core$cells),
                     stringsAsFactors = FALSE)
  syn <- rbind(syn, data.frame(engine = "grpreg", cell = "inhomogeneous"))
  spath <- file.path(out, sprintf("%s-%s.rds", syn$cell, syn$engine))
  for (k in seq_len(nrow(syn))) {
    cached(spath[k], function() {
      cl <- core$cells[[syn$cell[k]]]
      train <- draw_cell(cl, nbig, 20261207L)
      test <- draw_test(cl, train, 2000L, 20261208L)
      set.seed(1L)
      foldid <- sample(rep_len(1:10, nbig))
      whole_fit(train, test, 4:6, foldid, table, syn$engine[k])
    })
  }
  m <- lapply(path, readRDS)
  cat("whole fit (cv.wafc and the threshold), seconds; limit 600 s\n")
  cat(sprintf(paste0("marylebone n = %d: gram %.1f (J = %d, fallbacks %d), ",
                     "grpreg %.1f\n"),
              m[[1L]]$n, m[[1L]]$seconds, m[[1L]]$unit$rows$wafc.cv$J,
              length(m[[1L]]$fallback), m[[2L]]$seconds))
  same <- vapply(c("wafc.cv1se", "wafc.cv"), function(r) {
    a <- m[[2L]]$unit$rows[[r]]
    g <- m[[1L]]$unit$rows[[r]]
    identical(a$J, g$J) && abs(g$lambda / a$lambda - 1) < 1e-6 &&
      abs(g$t - a$t) <= 1e-6 * abs(a$t) && identical(a$blocks, g$blocks)
  }, TRUE)
  cat("marylebone, same J, lambda, t and blocks in both rules:", all(same),
      "\n")
  u <- lapply(spath, readRDS)
  for (k in seq_along(u)) {
    cat(sprintf("%-14s %-6s n = %d: %7.1f s  J = %d  fallbacks %d\n",
                syn$cell[k], syn$engine[k], u[[k]]$n, u[[k]]$seconds,
                u[[k]]$J, length(u[[k]]$fallback)))
  }
  g <- which(syn$cell == "inhomogeneous")
  v <- compare_engines(u[[g[syn$engine[g] == "grpreg"]]],
                       u[[g[syn$engine[g] == "gram"]]])
  cat("inhomogeneous, the two engines agree (both rules):", all(passes(v)),
      "\n")
  worst <- max(m[[1L]]$seconds,
               vapply(u[syn$engine == "gram"], `[[`, 0, "seconds"))
  cat(sprintf("slowest fit on the Gram: %.1f s; below 600 s: %s\n", worst,
              worst < 600))
  utils::write.csv(v, file.path(out, "inhomogeneous.csv"), row.names = FALSE)
  file.create(file.path(out, "done"))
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
