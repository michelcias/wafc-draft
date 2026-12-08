## wafc/scripts/25-gamad-time.R -- E11.8 (decisions D125, D152, D170): the time
## per fit of gam.ad (with the search over k, as in the G4 of E11.6) and of the
## WAFC (cv1se, same replicate) on an idle machine.
##
## From wafc-studies/ (so that renv is active), OPENBLAS_NUM_THREADS=1:
##
##   Rscript ../wafc/scripts/25-gamad-time.R run [reps] [--done FILE]
##   Rscript ../wafc/scripts/25-gamad-time.R fit <method> <cell> <n> <rep>
##
## `run` makes one fit at a time, each in its own R process with a cap of
## 30 min, started only when the 1-minute load average is below 3 (it stops
## after 1 h of waiting for one fit). `reps` is a list such as 1,2,3 (default).
## A fit already in the CSV is not repeated. Writes
## results/tables/e118/gamad-time.csv (root of the repository): one row per fit
## and, when all fits are in, the medians per combination and method with the
## ratio of times gam.ad / WAFC.

args <- commandArgs(trailingOnly = TRUE)
done <- NULL
i <- match("--done", args)
if (!is.na(i)) {
  done <- args[i + 1L]
  args <- args[-c(i, i + 1L)]
}
stopifnot(file.exists(file.path("config", "e116-g4.yaml")),
          length(args) >= 1L, Sys.getenv("OPENBLAS_NUM_THREADS") == "1")
self <- sub("^--file=", "",
            grep("^--file=", commandArgs(FALSE), value = TRUE))
csv <- file.path("..", "results", "tables", "e118", "gamad-time.csv")
load1 <- function() as.numeric(scan("/proc/loadavg", quiet = TRUE,
                                    what = "")[1L])

CONFIG <- c(gam.ad = "e116-g4", wafc = "core")
OUT <- c(gam.ad = "e116-g4", wafc = "core")  # directory of the reference units

## One fit, as run_unit() of the compendium; prints one CSV line to `out`.
fit_one <- function(method, cell, n, rep, out) {
  source(file.path("scripts", "00_setup.R"))
  cfg <- study_config(file.path("config", paste0(CONFIG[[method]], ".yaml")))
  load_wafc_code(cfg)
  grpreg_paths <- 0L
  gram_paths <- 0L
  if (method == "wafc") {
    original <- get("wafc_use_gram", envir = globalenv())
    assign("wafc_use_gram", function(...) {
      g <- original(...)
      if (g) gram_paths <<- gram_paths + 1L else
        grpreg_paths <<- grpreg_paths + 1L
      g
    }, envir = globalenv())
  }
  tables <- basis_tables(cfg, n)
  before <- load1()
  u <- run_unit(cfg, cell, n, method, rep, tables)
  after <- load1()
  ref <- readRDS(file.path("outputs", OUT[[method]], "units", cell,
                           paste0("n", n), method,
                           sprintf("rep%03d.rds", rep)))
  lab <- if (method == "wafc") "wafc.cv1se" else "gam.ad"
  pick <- function(z) z[["rows"]][z[["rows"]][["method"]] == lab, ]
  x <- pick(u)
  y <- pick(ref)
  stopifnot(nrow(x) == 1L, nrow(y) == 1L, is.na(x[["error"]]))
  thr <- function(z) {
    s <- z[["side"]][["threshold"]]
    if (is.null(s)) NA_real_ else s[["t"]][s[["method"]] == lab]
  }
  rel <- function(a, b) {
    if (is.na(a) && is.na(b)) return(0)
    abs(a - b) / max(abs(b), .Machine$double.eps)
  }
  reldiff <- max(rel(x[["rmse_f"]], y[["rmse_f"]]),
                 rel(x[["lambda"]], y[["lambda"]]), rel(thr(u), thr(ref)))
  same <- identical(x[["k"]], y[["k"]]) && identical(x[["J"]], y[["J"]]) &&
    reldiff < 1e-5
  engine <- if (method == "gam.ad") "bam" else
    paste(c("grpreg", "gram")[c(grpreg_paths, gram_paths) > 0L],
          collapse = "+")
  d <- data.frame(cell = cell, n = n, method = method, rep = rep,
                  status = "done", seconds = round(x[["time"]], 3),
                  seconds_unit = round(u[["elapsed"]], 3),
                  load_before = before, load_after = after,
                  J = x[["J"]], k = x[["k"]], lambda = x[["lambda"]],
                  t = thr(u), reldiff = signif(reldiff, 3),
                  same_choice = same, engine = engine, ratio = NA_real_,
                  date = format(Sys.time(), "%Y-%m-%d %H:%M:%S"))
  utils::write.table(d, out, sep = ",", row.names = FALSE)
}

append_row <- function(d) {
  new <- !file.exists(csv)
  utils::write.table(d, csv, sep = ",", row.names = FALSE, col.names = new,
                     append = !new)
}

wait_idle <- function() {
  t0 <- Sys.time()
  while (load1() >= 3) {
    if (difftime(Sys.time(), t0, units = "secs") > 3600) {
      stop("machine not idle after 1 h.")
    }
    Sys.sleep(15)
  }
}

## The medians per combination and method, and the ratio on the gam.ad row.
summarize <- function(grid) {
  d <- utils::read.csv(csv)
  d <- d[d[["rep"]] != "median", ]
  for (j in seq_len(nrow(grid))) {
    z <- d[d[["cell"]] == grid[["cell"]][j] & d[["n"]] == grid[["n"]][j], ]
    med <- tapply(z[["seconds"]], z[["method"]], stats::median)
    for (m in c("wafc", "gam.ad")) {
      s <- z[z[["method"]] == m, ]
      row <- s[1L, ]
      row[["rep"]] <- "median"
      row[["seconds"]] <- round(med[[m]], 3)
      row[["seconds_unit"]] <- round(stats::median(s[["seconds_unit"]]), 3)
      row[["load_before"]] <- max(s[["load_before"]])
      row[["load_after"]] <- max(s[["load_after"]])
      row[c("J", "k", "lambda", "t")] <- NA
      row[["reldiff"]] <- max(s[["reldiff"]])
      row[["same_choice"]] <- all(s[["same_choice"]])
      if (m == "gam.ad") {
        row[["ratio"]] <- round(med[["gam.ad"]] / med[["wafc"]], 2)
      }
      row[["date"]] <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")
      append_row(row)
    }
  }
}

if (args[1L] == "fit") {
  tmp <- if (length(args) >= 6L) args[6L] else stdout()
  fit_one(args[2L], args[3L], as.integer(args[4L]), as.integer(args[5L]), tmp)
} else {
  stopifnot(args[1L] == "run")
  reps <- if (length(args) >= 2L) {
    as.integer(strsplit(args[2L], ",")[[1L]])
  } else 1:3
  dir.create(dirname(csv), recursive = TRUE, showWarnings = FALSE)
  grid <- data.frame(cell = c("inhomogeneous", "mixed", "inhomogeneous",
                              "mixed", "inhomogeneous"),
                     n = c(500L, 500L, 1000L, 1000L, 2000L))
  for (r in reps) {
    for (j in seq_len(nrow(grid))) {
      for (m in c("wafc", "gam.ad")) {
        cell <- grid[["cell"]][j]
        n <- grid[["n"]][j]
        if (file.exists(csv)) {
          d <- utils::read.csv(csv)
          if (any(d[["cell"]] == cell & d[["n"]] == n & d[["method"]] == m &
                    d[["rep"]] == r)) next
        }
        wait_idle()
        tmp <- tempfile()
        code <- system2("timeout", c("--kill-after=60", "1800", "Rscript",
                                     self, "fit", m, cell, n, r, tmp),
                        stdout = FALSE, stderr = "")
        if (code != 0L || !file.exists(tmp)) {
          stop(m, " ", cell, " n = ", n, " rep ", r, ": exit ", code)
        }
        row <- utils::read.csv(tmp)
        append_row(row)
        message(sprintf("%-6s %-13s n %4d rep %d: %.1f s (load %.2f, same %s)",
                        m, cell, n, r, row[["seconds"]], row[["load_before"]],
                        row[["same_choice"]]))
      }
    }
  }
  if (identical(reps, 1:3)) summarize(grid)
  if (!is.null(done)) writeLines("done", done)
}
