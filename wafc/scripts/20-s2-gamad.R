## Probe S2 (D143): cost of gam.ad, replicates 1-3, with a time cap per fit.
## Each unit (cell, n, method, replicate) runs in its own callr child, killed
## at the cap; a killed fit counts as a failure (D123, D126).
##
##   Rscript wafc/scripts/20-s2-gamad.R [workers] [methods]     (from the repo root)
##
## Run with Rscript --vanilla (callr is outside the renv library).
## Writes wafc/cache/s2/{units/, status/, summary.csv, done}.

root <- normalizePath(".")
s2 <- file.path(root, "wafc", "cache", "s2")
cap <- 30 * 60
args <- commandArgs(trailingOnly = TRUE)
workers <- if (length(args)) as.integer(args[1L]) else 6L
## the library of the compendium (renv.lock), as in the production
renvlib <- Sys.glob(file.path(root, "wafc-studies", "renv", "library",
                              "*", "R-*", "*"))
stopifnot(length(renvlib) == 1L)
dir.create(file.path(s2, "status"), showWarnings = FALSE)
unlink(file.path(s2, "done"))

units <- rbind(
  expand.grid(cell = "mixed", n = c(500L, 1000L), stringsAsFactors = FALSE),
  data.frame(cell = "inhomogeneous", n = 2000L))
units <- merge(units, expand.grid(method = c("gam.ad", "wafc"), rep = 1:3,
                                  stringsAsFactors = FALSE), by = NULL)
if (length(args) > 1L) units <- units[units$method == args[2L], ]
units <- units[order(units$method, units$rep, units$n), ]

child <- function(root, s2, cell, n, method, rep) {
  setwd(file.path(root, "wafc-studies"))
  stopifnot(packageVersion("mgcv") == "1.9.4", packageVersion("glmnet") == "5.1")
  source(file.path("scripts", "00_setup.R"))
  cfg <- study_config(file.path(s2, "s2.yaml"))
  load_wafc_code(cfg)
  res <- run_unit(cfg, cell, n, method, rep,
                  basis_tables(cfg, n), code_provenance(cfg))
  save_unit(res, unit_path(s2, cell, n, method, rep))
  res$elapsed
}

one <- function(i) {
  u <- units[i, ]
  id <- sprintf("%s_n%d_%s_rep%d", u$cell, u$n, u$method, u$rep)
  t0 <- proc.time()[["elapsed"]]
  r <- try(callr::r(child, timeout = cap, libpath = c(renvlib, .Library),
    system_profile = FALSE, user_profile = FALSE,
    args = list(root, s2, u$cell, u$n, u$method, u$rep),
    env = c(callr::rcmd_safe_env(), OMP_NUM_THREADS = "1",
            OPENBLAS_NUM_THREADS = "1", MKL_NUM_THREADS = "1")),
    silent = TRUE)
  wall <- proc.time()[["elapsed"]] - t0
  status <- if (!inherits(r, "try-error")) "done" else
    if (wall >= cap - 5) "timeout" else "error"
  msg <- if (status == "error") substr(gsub("\\s+", " ", r[1L]), 1, 300) else ""
  out <- cbind(u, status = status, wall = round(wall, 1), msg = msg)
  write.csv(out, file.path(s2, "status", paste0(id, ".csv")), row.names = FALSE)
  message(sprintf("[s2] %s: %s %.1f s", id, status, wall))
  out
}

res <- parallel::mclapply(seq_len(nrow(units)), one, mc.cores = workers,
                          mc.preschedule = FALSE)
all <- lapply(list.files(file.path(s2, "status"), full.names = TRUE), read.csv)
write.csv(do.call(rbind, all), file.path(s2, "summary.csv"), row.names = FALSE)
writeLines(format(Sys.time()), file.path(s2, "done"))
