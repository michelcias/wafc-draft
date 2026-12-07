## E12.2e (2026-12-07): as Tabelas 1 a 3 da k = 8, a simulacao (docs/esqueleto-k8.md §4;
## D97, D124, D125, D141, D151, D168). Le:
##   results/tables/{core,scale}/{summary,replicates}.csv   a producao E4.4 (100 replicas)
##   wafc-studies/outputs/e116-g4/tables/summary.csv        o gam.ad (E11.6)
##   wafc-studies/outputs/e116-g1/structure.csv             a estrutura sob o limiar (E11.6)
##   wafc-studies/outputs/e116-g2/ratios.csv                as celulas trend (E11.6)
## Os tres ultimos nao sao versionados (como o wafc/cache/ da aplicacao).
## Escreve tab-sim-pred.tex, tab-sim-struct.tex e tab-sim-trend.tex nesta pasta.
## Uso (da raiz do repositorio ou de qualquer pasta):
##   Rscript manuscript/k8/tables/make-sim.R
##   Rscript manuscript/k8/tables/make-sim.R --check   (nao escreve; "ok" ou para no erro)
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
root <- normalizePath(file.path(here, "..", "..", ".."))
check <- "--check" %in% commandArgs(trailingOnly = TRUE)
rd <- function(...) utils::read.csv(file.path(root, ...), stringsAsFactors = FALSE)
one <- function(x) { stopifnot(length(x) == 1L); x }
ok <- function(x) x[is.na(x[["error"]]) | x[["error"]] == "", ]

summ <- rbind(rd("results/tables/core/summary.csv"), rd("results/tables/scale/summary.csv"))
reps <- ok(rbind(rd("results/tables/core/replicates.csv"),
                 rd("results/tables/scale/replicates.csv")))
ad <- rd("wafc-studies/outputs/e116-g4/tables/summary.csv")

## ---- Tabela 1: predicao -------------------------------------------------------------
cells <- c("smooth", "uneven", "inhomogeneous", "mixed", "scale", "null")
meth <- c(wafc.cv1se = "WAFC", gam.reml = "GAM (REML)", gam.gcv = "GAM (GCV)",
          gam.ad = "GAM (adaptive)", klopp = "Block lasso (KP)",
          bsgl = "B-spline group lasso", oracle = "Oracle support")
get1 <- function(m, cl, col) {
  d <- if (m == "gam.ad") ad else summ
  x <- d[d[["cell"]] == cl & d[["n"]] == 1000 & d[["method"]] == m, col]
  if (!length(x)) return(NA_real_)
  one(x)
}
val <- outer(names(meth), cells, Vectorize(function(m, cl) get1(m, cl, "rmse_f_mean")))
se <- outer(names(meth), cells, Vectorize(function(m, cl) get1(m, cl, "rmse_f_se")))
dimnames(val) <- dimnames(se) <- list(names(meth), cells)
## gam.ad so na inhomogeneous e na mixed; gam.gcv fora da mixed e da scale
stopifnot(identical(unname(!is.na(val["gam.ad", ])), cells %in% c("inhomogeneous", "mixed")),
          identical(unname(!is.na(val["gam.gcv", ])), !cells %in% c("mixed", "scale")),
          all(!is.na(val[c("wafc.cv1se", "gam.reml", "klopp", "bsgl", "oracle"), ])))
## tres casas, ou quatro na celula null (todos os erros abaixo de 0,1)
fmt <- function(x, cl) {
  ifelse(is.na(x), "--", sprintf(if (cl == "null") "%.4f" else "%.3f", x))
}
body <- sapply(cells, function(cl) fmt(val[, cl], cl))
rows_a <- paste0(meth, " & ", apply(body, 1, paste, collapse = " & "), " \\\\")

## (b): media sobre as replicas da razao pareada WAFC / gam.reml
ratio <- function(cl, n) {
  A <- reps[reps[["cell"]] == cl & reps[["n"]] == n & reps[["method"]] == "wafc.cv1se", ]
  B <- reps[reps[["cell"]] == cl & reps[["n"]] == n & reps[["method"]] == "gam.reml", ]
  if (!nrow(A)) return(NA_real_)
  r <- A[["rmse_f"]] / B[["rmse_f"]][match(A[["rep"]], B[["rep"]])]
  stopifnot(length(r) == 100L, !anyNA(r))
  mean(r)
}
ns <- c(500, 1000, 2000)
rows_b <- vapply(ns, function(n) {
  r <- vapply(cells, ratio, 0, n = n)
  paste0("$n = ", n, "$ & ", paste(ifelse(is.na(r), "--", sprintf("%.2f", r)),
                                    collapse = " & "), " \\\\")
}, "")

## o erro-padrao, a faixa que a legenda cita
se_rng <- range(se, na.rm = TRUE)
fails <- vapply(c("inhomogeneous", "mixed"), function(cl) {
  100L - as.integer(get1("gam.ad", cl, "replicates") - get1("gam.ad", cl, "failed"))
}, 0L)
head1 <- c("% Tabela 1 da k = 8, gerada por manuscript/k8/tables/make-sim.R (E12.2e). Nao editar a mao.")
tab1 <- c(head1,
  "\\begin{table}[!tb]",
  paste0("\\caption{Simulation, 100 replicates per cell. (a) Root mean squared error of ",
         "prediction at $n = 1000$ (standard errors at most ", sprintf("%.3f", se_rng[2L]),
         "); (b) mean over the replicates of the ratio of the error of the WAFC to that of ",
         "GAM (REML). The adaptive GAM is run in two cells, over the ",
         100L - fails[[1L]], " and ", 100L - fails[[2L]], " replicates in which it fits; ",
         "the larger model is run at $n = 1000$ only.}"),
  "\\label{tab:sim-pred}\\centering\\small",
  "\\setlength{\\tabcolsep}{4pt}\\begin{tabular}{lcccccc}\\hline",
  " & Smooth & Uneven & Inhomog. & Mixed & Larger & Null \\\\ \\hline",
  "\\multicolumn{7}{l}{(a) Prediction error, $n = 1000$} \\\\",
  rows_a, "\\hline",
  "\\multicolumn{7}{l}{(b) WAFC over GAM (REML)} \\\\",
  rows_b,
  "\\hline\\end{tabular}\\end{table}")

## ---- Tabela 2: estrutura ------------------------------------------------------------
st <- rd("wafc-studies/outputs/e116-g1/structure.csv")
stopifnot(all(st[["reps"]] == 100L))
scells <- c("scale", "inhomogeneous.snr1", "mixed.snr1")
sget <- function(m) {
  paste(vapply(scells, function(cl) {
    x <- st[st[["cell"]] == cl & st[["method"]] == m, ]
    stopifnot(nrow(x) == 1L)
    sprintf("%.2f & %.2f", x[["exact"]], x[["fp"]])
  }, ""), collapse = " & ")
}
sm <- list(c("WAFC", "wafc.g1"), c("GAM (REML)", "gam.reml"),
           c("B-spline group lasso", "bsgl"), c("Block lasso (KP)", "klopp"))
rows2 <- unlist(lapply(sm, function(m) {
  c(paste0(m[1L], " & $t_{\\rm 1se}$ & ", sget(paste0(m[2L], ".cv1se")), " \\\\"),
    paste0(" & $t_{\\min}$ & ", sget(paste0(m[2L], ".cv")), " \\\\"))
}))
rows2 <- c(rows2, paste0("WAFC, no threshold & -- & ", sget("wafc.raw"), " \\\\"))
tab2 <- c(sub("Tabela 1", "Tabela 2", head1),
  "\\begin{table}[!tb]",
  paste0("\\caption{The structure under the same threshold, $n = 1000$, 100 replicates: ",
         "frequency of the exact structure and mean number of null blocks kept.}"),
  "\\label{tab:sim-struct}\\centering\\small",
  "\\setlength{\\tabcolsep}{4pt}\\begin{tabular}{llcccccc}\\hline",
  paste0(" & & \\multicolumn{2}{c}{Larger} & \\multicolumn{2}{c}{Inhom., ratio 1} & ",
         "\\multicolumn{2}{c}{Mixed, ratio 1} \\\\"),
  "Method & Rule & Exact & Null & Exact & Null & Exact & Null \\\\ \\hline",
  rows2,
  "\\hline\\end{tabular}\\end{table}")

## ---- Tabela 3: trend ------------------------------------------------------------------
tr <- rd("wafc-studies/outputs/e116-g2/ratios.csv")
stopifnot(all(tr[["reps"]] == 100L), all(tr[["pairs"]] == 100L))
tm <- list(c("WAFC, $d_P = 0$", "wafc.cv1se"), c("WAFC, $d_P = 1$", "wafc.poly.cv1se"),
           c("WAFC, $d_P = 2$", "wafc.poly2.cv1se"), c("GAM (GCV)", "gam.gcv"))
rows3 <- vapply(tm, function(m) {
  v <- unlist(lapply(c("trend", "trend.inhom"), function(cl) {
    vapply(c(500, 1000), function(n) {
      one(tr[tr[["cell"]] == cl & tr[["n"]] == n & tr[["method"]] == m[2L], "ratio"])
    }, 0)
  }))
  paste0(m[1L], " & ", paste(sprintf("%.2f", v), collapse = " & "), " \\\\")
}, "")
tab3 <- c(sub("Tabela 1", "Tabela 3", head1),
  "\\begin{table}[!tb]",
  paste0("\\caption{Cells with trends, 100 replicates: mean ratio of the prediction error ",
         "to that of GAM (REML).}"),
  "\\label{tab:sim-trend}\\centering\\small",
  "\\begin{tabular}{lcccc}\\hline",
  " & \\multicolumn{2}{c}{Trend} & \\multicolumn{2}{c}{Trend, inhomogeneous} \\\\",
  "Method & $n = 500$ & $n = 1000$ & $n = 500$ & $n = 1000$ \\\\ \\hline",
  rows3,
  "\\hline\\end{tabular}\\end{table}")

out <- list("tab-sim-pred.tex" = tab1, "tab-sim-struct.tex" = tab2,
            "tab-sim-trend.tex" = tab3)
for (f in names(out)) {
  p <- file.path(here, f)
  if (check) {
    if (!file.exists(p) || !identical(readLines(p), out[[f]])) {
      stop(f, " difere das fontes: rode make-sim.R")
    }
  } else {
    writeLines(out[[f]], p)
  }
}
cat(if (check) "ok\n" else paste("escritos:", paste(names(out), collapse = " "), "\n"))
