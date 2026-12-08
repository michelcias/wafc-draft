## E12.2g2 (2026-12-07): as tabelas do S9 (simulacao) do supp da k = 8, no molde de
## manuscript/tables/make-sim-supp.R e make-sim-vcbart.R (k = 7) e de make-sim.R (k = 8).
## Le:
##   results/tables/{core,arms,scale}/{summary,replicates,slopes}.csv  a producao E4.4
##   wafc-studies/outputs/e116-g1/{structure,pairs}.csv                o limiar, 100 replicas
##   wafc-studies/outputs/e116-g2/{ratios.csv,tables/summary.csv}      as trends, 100 replicas
##   wafc-studies/outputs/e116-g4/{ratios.csv,tables/}                 o gam.ad
##   wafc/cache/e91c/g1-table.csv e wafc/cache/e92c/g2.csv             os gates, 30 replicas
## Os de wafc-studies/outputs/ e wafc/cache/ nao sao versionados.
## Escreve tab-supp-sim-*.tex nesta pasta. Os tempos sao so os da E4.4 (D152).
## Uso (da raiz do repositorio ou de qualquer pasta):
##   Rscript manuscript/k8/tables/make-supp-sim.R
##   Rscript manuscript/k8/tables/make-supp-sim.R --check   (nao escreve; "ok" ou para no erro)
## Em ambos os modos, as afirmacoes sem numero do texto do S9 sao conferidas (stopifnot).
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
root <- normalizePath(file.path(here, "..", "..", ".."))
check <- "--check" %in% commandArgs(trailingOnly = TRUE)
rd <- function(...) utils::read.csv(file.path(root, ...), stringsAsFactors = FALSE)
one <- function(x) { stopifnot(length(x) == 1L); x }
ok <- function(x) x[is.na(x[["error"]]) | x[["error"]] == "", ]

core <- rd("results/tables/core/summary.csv")
arms <- rbind(rd("results/tables/arms/summary.csv"), rd("results/tables/scale/summary.csv"))
slopes <- rd("results/tables/core/slopes.csv")
creps <- ok(rd("results/tables/core/replicates.csv"))
areps <- ok(rd("results/tables/arms/replicates.csv"))
g1 <- rd("wafc-studies/outputs/e116-g1/structure.csv")
g1p <- rd("wafc-studies/outputs/e116-g1/pairs.csv")
g2s <- rd("wafc-studies/outputs/e116-g2/tables/summary.csv")
g2r <- rd("wafc-studies/outputs/e116-g2/ratios.csv")
g2reps <- ok(rd("wafc-studies/outputs/e116-g2/tables/replicates.csv"))
g4 <- rd("wafc-studies/outputs/e116-g4/ratios.csv")
adsum <- rd("wafc-studies/outputs/e116-g4/tables/summary.csv")
adreps <- ok(rd("wafc-studies/outputs/e116-g4/tables/replicates.csv"))
adk <- rd("wafc-studies/outputs/e116-g4/tables/gam_k.csv")
t30 <- rd("wafc/cache/e91c/g1-table.csv")
p30 <- rd("wafc/cache/e92c/g2.csv")

## ---- auxiliares ---------------------------------------------------------------------
val <- function(d, cell, n, m, v) {
  x <- d[d[["cell"]] == cell & d[["n"]] == n & d[["method"]] == m, v]
  if (!length(x)) return(NA_real_)
  one(x)
}
fmt <- function(x, k) ifelse(is.na(x), "--", sprintf("%.*f", k, x))
row <- function(...) paste0(paste(c(...), collapse = " & "), " \\\\")
head_float <- function(caption, label, sep = "3pt", size = "\\footnotesize") c(
  "\\begin{table}[tp]",
  paste0("\\caption{", caption, "}"),
  paste0("\\label{", label, "}\\centering"),
  paste0("\\renewcommand{\\baselinestretch}{1}", size, "\\setlength{\\tabcolsep}{", sep, "}"))
tail_float <- c("\\hline\\end{tabular}\\end{table}", "")
header <- "% Gerado por manuscript/k8/tables/make-supp-sim.R (E12.2g2). Nao editar a mao."
## razao pareada de rmse_f (a sobre b), media sobre as replicas; vitorias de a (D163)
paired <- function(D, cell, n, a, b) {
  A <- D[D[["cell"]] == cell & D[["n"]] == n & D[["method"]] == a, ]
  B <- D[D[["cell"]] == cell & D[["n"]] == n & D[["method"]] == b, ]
  if (!nrow(A) || !nrow(B)) return(c(ratio = NA_real_, wins = NA_real_, pairs = 0))
  r <- A[["rmse_f"]] / B[["rmse_f"]][match(A[["rep"]], B[["rep"]])]
  r <- r[!is.na(r)]
  c(ratio = mean(r), wins = sum(r < 1 - 1e-6), pairs = length(r))
}

cells <- c(smooth = "smooth", uneven = "uneven", inhomogeneous = "inhomogeneous",
           mixed = "mixed", null = "null")
Cells <- c("Smooth", "Uneven", "Inhomog.", "Mixed", "Null")
ns <- c(250, 500, 1000, 2000)
lab <- c(wafc.cv1se = "WAFC, $t_{\\rm 1se}$", wafc.cv = "WAFC, $t_{\\min}$",
         lasso = "Lasso", lasso.cv1se = "Lasso, $t_{\\rm 1se}$",
         gam.reml = "GAM (REML)", gam.gcv = "GAM (GCV)",
         bsgl = "B-spline group lasso", aspline = "Spline with BIC knots",
         klopp = "Block lasso (KP)", oracle = "Oracle support",
         linear = "Constant coefficients")
out <- list()

## ---- 1. erros por celula e tamanho --------------------------------------------------
tab <- header
for (ci in seq_along(cells)) {
  cl <- cells[[ci]]
  cap <- sprintf(paste0("The %s cell, 100 replicates per sample size: root mean squared ",
                        "error of prediction, integrated squared error of the components ",
                        "times 100, and frequency of the exact structure."), cl)
  if (ci == 1L) {
    cap <- paste(cap, paste0("The rows WAFC are thresholded by the rule named, and ",
                             "Lasso is the coordinatewise lasso, thresholded by ",
                             "$t_{\\rm 1se}$ only. GAM (GCV) is not run in the mixed cell."))
  }
  tab <- c(tab, head_float(cap, paste0("tab:supp-sim-sizes-", cl), "2pt"),
           "\\begin{tabular}{lcccccccccccc}\\hline",
           paste0(" & \\multicolumn{4}{c}{Prediction error} & ",
                  "\\multicolumn{4}{c}{Components ($\\times 100$)} & ",
                  "\\multicolumn{4}{c}{Exact structure} \\\\"),
           paste0("$n$ & ", paste(rep(ns, 3), collapse = " & "), " \\\\ \\hline"))
  for (m in names(lab)) {
    if (m == "gam.gcv" && cl == "mixed") next
    tab <- c(tab, row(lab[[m]],
      fmt(sapply(ns, function(n) val(core, cl, n, m, "rmse_f_mean")), 3),
      fmt(100 * sapply(ns, function(n) val(core, cl, n, m, "ise_mean")), 2),
      fmt(sapply(ns, function(n) val(core, cl, n, m, "exact_support")), 2)))
  }
  tab <- c(tab, tail_float)
}
out[["tab-supp-sim-sizes.tex"]] <- tab

## ---- 2. o painel n = 500 ------------------------------------------------------------
meth5 <- c(wafc.cv1se = "WAFC, $t_{\\rm 1se}$", gam.reml = "GAM (REML)",
           gam.gcv = "GAM (GCV)", gam.ad = "GAM (adaptive)", klopp = "Block lasso (KP)",
           bsgl = "B-spline group lasso", oracle = "Oracle support")
g5 <- function(m, cl, col) val(if (m == "gam.ad") adsum else core, cl, 500, m, col)
fits5 <- vapply(c("inhomogeneous", "mixed"), function(cl) {
  as.integer(one(g4[["fits"]][g4[["cell"]] == cl & g4[["n"]] == 500]))
}, 0L)
tab <- c(header, head_float(paste0(
  "Root mean squared error of prediction at $n = 500$ (standard error), the panel of ",
  "Table 1(a) of the paper at the smaller size. GAM (adaptive) is run in two cells and ",
  "averaged over the ", fits5[[1L]], " and ", fits5[[2L]], " replicates in which it fits; ",
  "the larger model is not run at this size."), "tab:supp-sim-n500", "4pt"),
  "\\begin{tabular}{lccccc}\\hline",
  paste0(row("", Cells), " \\hline"))
for (m in names(meth5)) {
  tab <- c(tab, row(meth5[[m]], vapply(cells, function(cl) {
    x <- g5(m, cl, "rmse_f_mean")
    if (is.na(x)) return("--")
    k <- if (cl == "null") 4L else 3L
    sprintf("%.*f (%.*f)", k, x, k, g5(m, cl, "rmse_f_se"))
  }, "")))
}
out[["tab-supp-sim-n500.tex"]] <- c(tab, tail_float)

## ---- 3. blocos nulos mantidos e ativos perdidos -------------------------------------
tab <- c(header, head_float(paste0(
  "Structure at $n = 500$ and $1000$: mean number of null blocks kept and, after the ",
  "slash, of active blocks dropped. The smooth, uneven and inhomogeneous cells have 3 ",
  "active and 3 null blocks, the mixed cell 3 and 13, and the null cell 6 null blocks. ",
  "A smooth of \\texttt{mgcv} counts as kept when its effective degrees of freedom ",
  "exceed 0.1."), "tab:supp-sim-blocks", "5pt"),
  "\\begin{tabular}{lccccc}\\hline",
  paste0(row("", Cells), " \\hline"))
for (n in c(500, 1000)) {
  tab <- c(tab, sprintf("\\multicolumn{6}{l}{$n = %d$} \\\\", n))
  for (m in setdiff(names(lab), c("oracle", "linear"))) {
    tab <- c(tab, row(lab[[m]], vapply(cells, function(cl) {
      fp <- val(core, cl, n, m, "false_pos_mean")
      if (is.na(fp)) "--" else sprintf("%.2f/%.2f", fp, val(core, cl, n, m, "false_neg_mean"))
    }, "")))
  }
  if (n == 500) tab <- c(tab, "\\hline")
}
out[["tab-supp-sim-blocks.tex"]] <- c(tab, tail_float)

## ---- 4. comparacoes pareadas --------------------------------------------------------
tab <- header
pm <- setdiff(names(lab), "wafc.cv1se")
for (half in list(c(250, 500), c(1000, 2000))) {
  first <- half[1L] == 250
  cap <- if (first) {
    paste0("Paired comparisons: mean over the replicates of the ratio of the prediction ",
           "error of each method to that of the WAFC with $t_{\\rm 1se}$, and in ",
           "parentheses the number of the 100 replicates in which the method has the ",
           "smaller error (ties within a relative difference of $10^{-6}$ not counted).")
  } else {
    "Paired comparisons, continued from Table~\\ref{tab:supp-sim-paired}."
  }
  tab <- c(tab, head_float(cap, if (first) "tab:supp-sim-paired" else "tab:supp-sim-paired-b",
                           "5pt"),
           "\\begin{tabular}{lccccc}\\hline",
           paste0(row("", Cells), " \\hline"))
  for (n in half) {
    tab <- c(tab, sprintf("\\multicolumn{6}{l}{$n = %d$} \\\\", n))
    for (m in pm) {
      tab <- c(tab, row(lab[[m]], vapply(cells, function(cl) {
        z <- paired(creps, cl, n, m, "wafc.cv1se")
        if (is.na(z[["ratio"]])) return("--")
        stopifnot(z[["pairs"]] == 100)
        sprintf("%.2f (%d)", z[["ratio"]], as.integer(z[["wins"]]))
      }, "")))
    }
    if (n == half[1L]) tab <- c(tab, "\\hline")
  }
  tab <- c(tab, tail_float)
}
out[["tab-supp-sim-paired.tex"]] <- tab

## ---- 5. o limiar comum, 100 replicas (E11.6, G1) -------------------------------------
stopifnot(all(g1[["reps"]] == 100L))
gm <- c("wafc.g1.cv1se" = "WAFC, $t_{\\rm 1se}$", "wafc.g1.cv" = "WAFC, $t_{\\min}$",
        "wafc.raw" = "WAFC, no threshold",
        "gam.reml.cv1se" = "GAM (REML), $t_{\\rm 1se}$",
        "gam.reml.cv" = "GAM (REML), $t_{\\min}$",
        "bsgl.cv1se" = "B-spline group lasso, $t_{\\rm 1se}$",
        "bsgl.cv" = "B-spline group lasso, $t_{\\min}$",
        "klopp.cv1se" = "Block lasso (KP), $t_{\\rm 1se}$",
        "klopp.cv" = "Block lasso (KP), $t_{\\min}$",
        "bsgl.mcp" = "B-spline group MCP (BIC)")
scells <- c(scale = "Larger model", inhomogeneous.snr1 = "Inhomogeneous, ratio 1",
            mixed.snr1 = "Mixed, ratio 1")
g1v <- function(cl, m, col) one(g1[g1[["cell"]] == cl & g1[["method"]] == m, col])
tab <- c(header, head_float(paste0(
  "The same threshold for four methods, $n = 1000$, 100 replicates: frequency of the ",
  "exact structure, mean numbers of null blocks kept and of active blocks dropped, and ",
  "root mean squared error of prediction. The group MCP has no threshold."),
  "tab:supp-sim-threshold", "2pt", "\\scriptsize"),
  "\\begin{tabular}{lcccccccccccc}\\hline",
  paste0(" & ", paste(sprintf("\\multicolumn{4}{c}{%s}", scells), collapse = " & "), " \\\\"),
  paste0(row("Method", rep(c("Exact", "Null", "Drop", "Error"), 3)), " \\hline"))
for (m in names(gm)) {
  tab <- c(tab, row(gm[[m]], unlist(lapply(names(scells), function(cl) {
    c(fmt(g1v(cl, m, "exact"), 2), fmt(g1v(cl, m, "fp"), 2), fmt(g1v(cl, m, "fn"), 2),
      fmt(g1v(cl, m, "rmse"), 3))
  }))))
}
tab <- c(tab, tail_float)
pp <- g1p[g1p[["R"]] == 100 & g1p[["comp"]] != "bsgl.mcp", ]
pn <- c("gam.reml" = "GAM (REML)", "bsgl" = "B-spline group lasso", "klopp" = "Block lasso (KP)")
tab <- c(tab, head_float(paste0(
  "The WAFC against each thresholded competitor under the same rule, $n = 1000$, 100 ",
  "replicates: difference in the frequency of the exact structure, in points, WAFC minus ",
  "competitor (standard error); mean ratio of the prediction error of the WAFC to that of ",
  "the competitor, with a 95\\% interval; and replicates in which the WAFC has the smaller ",
  "error."), "tab:supp-sim-threshold-pairs", "4pt"),
  "\\begin{tabular}{lllccc}\\hline",
  "Cell & Rule & Competitor & Points & Ratio & Wins \\\\ \\hline")
for (cl in names(scells)) for (rl in c("cv1se", "cv")) for (m in names(pn)) {
  x <- pp[pp[["cell"]] == cl & pp[["rule"]] == rl & pp[["comp"]] == paste0(m, ".", rl), ]
  stopifnot(nrow(x) == 1L, x[["pairs"]] == 100L)
  tab <- c(tab, row(scells[[cl]], if (rl == "cv1se") "$t_{\\rm 1se}$" else "$t_{\\min}$",
                    pn[[m]], sprintf("%.0f (%.1f)", x[["diff_pts"]], x[["se_pts"]]),
                    sprintf("%.2f (%.2f, %.2f)", x[["ratio"]], x[["lo"]], x[["hi"]]),
                    sprintf("%d", as.integer(x[["wins"]]))))
}
out[["tab-supp-sim-threshold.tex"]] <- c(tab, tail_float)

## ---- 6. bracos e modelo maior (E4.4) -------------------------------------------------
ac <- c("inhomogeneous.snr1", "inhomogeneous.urho", "inhomogeneous.xu",
        "mixed.snr1", "mixed.urho", "mixed.xu", "scale")
tab <- c(header, head_float(paste0(
  "The arms and the larger model at $n = 1000$, 100 replicates: (a) root mean squared ",
  "error of prediction; (b) frequency of the exact structure. SNR 1: signal to noise ",
  "ratio 1; Copula: correlated modulators; $X$ on $U$: covariates dependent on the ",
  "modulators; Larger: $(p,q) = (6,4)$ with 6 of 24 blocks active. GAM (GCV) is run only ",
  "in the arms of the inhomogeneous cell."), "tab:supp-sim-arms", "4pt"),
  "\\begin{tabular}{lccccccc}\\hline",
  " & \\multicolumn{3}{c}{Inhomogeneous} & \\multicolumn{3}{c}{Mixed} & \\\\",
  " & SNR 1 & Copula & $X$ on $U$ & SNR 1 & Copula & $X$ on $U$ & Larger \\\\ \\hline")
for (v in c("rmse_f_mean", "exact_support")) {
  tab <- c(tab, sprintf("\\multicolumn{8}{l}{%s} \\\\",
                        if (v == "rmse_f_mean") "(a) Prediction error" else "(b) Exact structure"))
  for (m in names(lab)) {
    if (m == "linear" || (v == "exact_support" && m == "oracle")) next
    tab <- c(tab, row(lab[[m]], fmt(vapply(ac, function(cl) val(arms, cl, 1000, m, v), 0),
                                    if (v == "rmse_f_mean") 3 else 2)))
  }
  if (v == "rmse_f_mean") tab <- c(tab, "\\hline")
}
out[["tab-supp-sim-arms.tex"]] <- c(tab, tail_float)

## ---- 7. o gam.ad (E11.6, G4; D168; pergunta 129) -------------------------------------
g4 <- g4[order(g4[["cell"]], g4[["n"]]), ]
stopifnot(identical(g4[["cell"]], rep(c("inhomogeneous", "mixed"), c(3L, 2L))),
          identical(as.numeric(g4[["n"]]), c(500, 1000, 2000, 500, 1000)),
          all(g4[["pairs"]] == g4[["fits"]]), all(g4[["fits"]] + g4[["failed"]] == 100L),
          all(g4[["hi"]] < 1), all(g4[["fail_hi"]] < 1))
## replicas ajustadas com e sem algum candidato k > 5 falho (a regra do read.R)
split_k <- function(cl, n) {
  gk <- adk[adk[["cell"]] == cl & adk[["n"]] == n, ]
  bad <- !is.na(gk[["error"]]) & gk[["error"]] != "" & gk[["k"]] != 5 &
    !grepl("^not fitted", gk[["error"]])
  badreps <- unique(gk[["rep"]][bad])
  ad <- adreps[adreps[["cell"]] == cl & adreps[["n"]] == n, ]
  w <- creps[creps[["cell"]] == cl & creps[["n"]] == n & creps[["method"]] == "wafc.cv1se", ]
  r <- w[["rmse_f"]][match(ad[["rep"]], w[["rep"]])] / ad[["rmse_f"]]
  stopifnot(!anyNA(r))
  clean <- !ad[["rep"]] %in% badreps
  c(n0 = sum(clean), r0 = mean(r[clean]), n1 = sum(!clean), r1 = mean(r[!clean]),
    all = mean(r))
}
sp <- lapply(seq_len(nrow(g4)), function(i) split_k(g4[["cell"]][i], g4[["n"]][i]))
stopifnot(all(abs(vapply(sp, `[[`, 0, "all") - g4[["ratio"]]) < 6e-4))
## o texto: so a mixed 500 sem candidato falho passa de 1
r0 <- vapply(sp, `[[`, 0, "r0"); r1 <- vapply(sp, `[[`, 0, "r1")
n0 <- vapply(sp, `[[`, 0, "n0"); n1 <- vapply(sp, `[[`, 0, "n1")
stopifnot(r0[4L] > 1, all(r0[-4L][n0[-4L] > 0] < 1), all(r1[n1 > 0] < 1))
## o motivo das falhas: arquivos de status da rodada
st_dir <- file.path(root, "wafc-studies/outputs/e116-g4/status")
status <- list.files(st_dir, "\\.csv$", full.names = TRUE)
st <- do.call(rbind, lapply(status, function(f) {
  l <- readLines(f, warn = FALSE)
  if (!length(l)) return(NULL)
  z <- strsplit(l[length(l)], ",")[[1L]]
  data.frame(cell = z[1L], n = as.integer(z[2L]), rep = as.integer(z[3L]), status = z[4L])
}))
timeouts <- vapply(seq_len(nrow(g4)), function(i) {
  sum(st[["cell"]] == g4[["cell"]][i] & st[["n"]] == g4[["n"]][i] & st[["status"]] == "timeout")
}, 0L)
nofit <- vapply(seq_len(nrow(g4)), function(i) {
  as.integer(one(adsum[["failed"]][adsum[["cell"]] == g4[["cell"]][i] &
                                     adsum[["n"]] == g4[["n"]][i]]))
}, 0L)
## a replica 18 (D126), interrompida numa rodada anterior
stopped <- g4[["failed"]] - timeouts - nofit
stopifnot(identical(as.integer(stopped), c(0L, 1L, 0L, 0L, 0L)), sum(timeouts) == 29L,
          sum(nofit) == 3L)
topk <- vapply(seq_len(nrow(g4)), function(i) {
  val(adsum, g4[["cell"]][i], g4[["n"]][i], "gam.ad", "top_fraction")
}, 0)
stopifnot(all(topk > 0.95))
adcol <- function(f) vapply(seq_len(nrow(g4)), f, "")
tab <- c(header, head_float(paste0(
  "GAM (adaptive) against the WAFC with $t_{\\rm 1se}$, 100 replicates per column. ",
  "Failures: over the limit of 30 minutes, with no basis dimension that could be fitted, ",
  "or stopped by hand. Ratios are of the error of the WAFC to that of GAM (adaptive), mean ",
  "over replicates. Imputed: the range of the ratio when each failure gets the best or ",
  "the worst error observed. The last rows split the replicates that were fitted by ",
  "whether a candidate dimension above 5 failed (Some failure) or none did (No failure)."), "tab:supp-sim-ad", "3pt", "\\scriptsize"),
  "\\begin{tabular}{lccccc}\\hline",
  " & \\multicolumn{3}{c}{Inhomogeneous} & \\multicolumn{2}{c}{Mixed} \\\\",
  paste0(row("$n$", g4[["n"]]), " \\hline"),
  row("Fits", g4[["fits"]]),
  row("Failures: time limit", timeouts),
  row("Failures: no dimension", nofit),
  row("Failures: stopped", stopped),
  row("Fraction at the largest $k$", fmt(topk, 2)),
  row("Ratio", sprintf("%.3f", g4[["ratio"]])),
  row("95\\% interval", sprintf("(%.3f, %.3f)", g4[["lo"]], g4[["hi"]])),
  row("WAFC smaller (replicates)", g4[["wins"]]),
  row("Imputed", sprintf("(%.3f, %.3f)", g4[["fail_lo"]], g4[["fail_hi"]])),
  "\\hline",
  row("No failure: replicates", as.integer(n0)),
  row("\\quad ratio", adcol(function(i) fmt(if (n0[i] > 0) r0[i] else NA, 3))),
  row("Some failure: replicates", as.integer(n1)),
  row("\\quad ratio", adcol(function(i) fmt(if (n1[i] > 0) r1[i] else NA, 3))))
out[["tab-supp-sim-ad.tex"]] <- c(tab, tail_float)

## ---- 8. as trends, 100 replicas (E11.6, G2) ------------------------------------------
tm <- c("wafc.cv1se" = "WAFC, $d_P = 0$, $t_{\\rm 1se}$",
        "wafc.cv" = "WAFC, $d_P = 0$, $t_{\\min}$",
        "wafc.poly.cv1se" = "WAFC, $d_P = 1$, $t_{\\rm 1se}$",
        "wafc.poly.cv" = "WAFC, $d_P = 1$, $t_{\\min}$",
        "wafc.poly2.cv1se" = "WAFC, $d_P = 2$, $t_{\\rm 1se}$",
        "wafc.poly2.cv" = "WAFC, $d_P = 2$, $t_{\\min}$",
        "gam.reml" = "GAM (REML)", "gam.gcv" = "GAM (GCV)", "oracle" = "Oracle support")
tk <- list(c("trend", 500), c("trend", 1000), c("trend.inhom", 500), c("trend.inhom", 1000))
tab <- c(header, head_float(paste0(
  "The cells with trends, 100 replicates: (a) root mean squared error of prediction; ",
  "(b) mean ratio of the error to that of GAM (REML); (c) frequency of the exact ",
  "structure. $d_P$ is the degree of the unpenalized polynomial term."),
  "tab:supp-sim-trend", "5pt"),
  "\\begin{tabular}{lcccc}\\hline",
  " & \\multicolumn{2}{c}{Trend} & \\multicolumn{2}{c}{Trend, inhomogeneous} \\\\",
  paste0(row("$n$", 500, 1000, 500, 1000), " \\hline"),
  "\\multicolumn{5}{l}{(a) Prediction error} \\\\")
for (m in names(tm)) {
  tab <- c(tab, row(tm[[m]], vapply(tk, function(k) {
    fmt(val(g2s, k[1L], as.numeric(k[2L]), m, "rmse_f_mean"), 3)
  }, "")))
}
tab <- c(tab, "\\hline", "\\multicolumn{5}{l}{(b) Ratio to GAM (REML)} \\\\")
for (m in setdiff(names(tm), "gam.reml")) {
  tab <- c(tab, row(tm[[m]], vapply(tk, function(k) {
    z <- paired(g2reps, k[1L], as.numeric(k[2L]), m, "gam.reml")
    stopifnot(z[["pairs"]] == 100)
    fmt(z[["ratio"]], 2)
  }, "")))
}
tab <- c(tab, "\\hline", "\\multicolumn{5}{l}{(c) Exact structure} \\\\")
for (m in setdiff(names(tm), "oracle")) {
  tab <- c(tab, row(tm[[m]], vapply(tk, function(k) {
    fmt(val(g2s, k[1L], as.numeric(k[2L]), m, "exact_support"), 2)
  }, "")))
}
out[["tab-supp-sim-trend.tex"]] <- c(tab, tail_float)

## ---- 9. as linhas de 30 replicas dos gates (D141) -------------------------------------
stopifnot(all(t30[["n"]] == 30L), all(p30[["R"]] == 30L))
t3 <- function(cl, m, col) one(t30[t30[["cell"]] == cl & t30[["method"]] == m, col])
tab <- c(header, head_float(paste0(
  "The same threshold for four methods in the inhomogeneous and mixed cells at $n = 1000$, ",
  "30 replicates: frequency of the exact structure, mean number of null blocks kept and ",
  "root mean squared error of prediction."), "tab:supp-sim-thirty-threshold", "5pt"),
  "\\begin{tabular}{lcccccc}\\hline",
  " & \\multicolumn{3}{c}{Inhomogeneous} & \\multicolumn{3}{c}{Mixed} \\\\",
  paste0(row("Method", rep(c("Exact", "Null", "Error"), 2)), " \\hline"))
for (m in names(gm)) {
  tab <- c(tab, row(gm[[m]], unlist(lapply(c("inhomogeneous", "mixed"), function(cl) {
    c(fmt(t3(cl, m, "exact"), 2), fmt(t3(cl, m, "fp"), 2), fmt(t3(cl, m, "rmse"), 3))
  }))))
}
tab <- c(tab, tail_float)
p3 <- function(m, cl, n, col) {
  x <- p30[p30[["method"]] == m & p30[["cell"]] == cl & p30[["n"]] == n, col]
  one(x)
}
rem <- c("wafc.int.cv1se" = "Interval basis", "wafc.poly.cv1se" = "$d_P = 1$",
         "wafc.poly2.cv1se" = "$d_P = 2$")
rc <- c("smooth", "uneven", "inhomogeneous", "mixed", "null", "trend", "trend.inhom")
rcn <- c("Smooth", "Uneven", "Inhomogeneous", "Mixed", "Null", "Trend", "Trend, inhomog.")
tab <- c(tab, head_float(paste0(
  "The WAFC with the interval basis and with the polynomial term, rule $t_{\\rm 1se}$, 30 ",
  "replicates: mean ratio of the prediction error to that of GAM (REML) and, after the ",
  "slash, to that of the periodic WAFC. The polynomial term in the two cells with trends ",
  "is in Table~\\ref{tab:supp-sim-trend}, with 100 replicates."),
  "tab:supp-sim-thirty-remedies", "5pt"),
  "\\begin{tabular}{llccc}\\hline",
  paste0("Cell & $n$ & ", paste(rem, collapse = " & "), " \\\\ \\hline"))
for (i in seq_along(rc)) for (n in c(500, 1000)) {
  tab <- c(tab, row(if (n == 500) rcn[i] else "", n, vapply(names(rem), function(m) {
    if (grepl("^trend", rc[i]) && m != "wafc.int.cv1se") return("--")
    sprintf("%.2f/%.2f", p3(m, rc[i], n, "ratio"), p3(m, rc[i], n, "vsper"))
  }, "")))
}
out[["tab-supp-sim-thirty.tex"]] <- c(tab, tail_float)

## ---- 10. ajuste, tempo (so E4.4) e inclinacoes ----------------------------------------
tun <- function(cl_set, lb, first) {
  cap <- if (first) {
    paste0("Tuning and time: mean resolution $J$ chosen by the WAFC and mean dimension $k$ ",
           "chosen by the two splines, each followed by the fraction of replicates at the ",
           "top of its grid, and median time of a tuned fit, in seconds.")
  } else {
    "Tuning and time, continued from Table~\\ref{tab:supp-sim-tuning}."
  }
  o <- c(head_float(cap, lb, "4pt"),
         "\\begin{tabular}{llccccccccc}\\hline",
         paste0(" & & \\multicolumn{2}{c}{WAFC} & \\multicolumn{2}{c}{GAM (REML)} & ",
                "\\multicolumn{2}{c}{GAM (GCV)} & \\multicolumn{3}{c}{Time (s)} \\\\"),
         "Cell & $n$ & $J$ & Top & $k$ & Top & $k$ & Top & WAFC & REML & GCV \\\\ \\hline")
  for (cl in cl_set) for (n in ns) {
    g <- function(m, v, k) fmt(val(core, cl, n, m, v), k)
    o <- c(o, row(if (n == 250) paste0(toupper(substr(cl, 1, 1)), substring(cl, 2)) else "", n,
                  g("wafc.cv1se", "chosen_mean", 2), g("wafc.cv1se", "top_fraction", 2),
                  g("gam.reml", "chosen_mean", 0), g("gam.reml", "top_fraction", 2),
                  g("gam.gcv", "chosen_mean", 0), g("gam.gcv", "top_fraction", 2),
                  g("wafc.cv1se", "time_median", 1), g("gam.reml", "time_median", 1),
                  g("gam.gcv", "time_median", 1)))
  }
  c(o, tail_float)
}
tab <- c(header, tun(c("smooth", "uneven", "null"), "tab:supp-sim-tuning", TRUE),
         tun(c("inhomogeneous", "mixed"), "tab:supp-sim-tuning-b", FALSE))
tab <- c(tab, head_float(paste0(
  "Slope of the least squares line of the logarithm of the mean squared error of ",
  "prediction against $\\log n$, over $n = 250$, 500, 1000 and 2000."),
  "tab:supp-sim-slopes", "5pt"),
  "\\begin{tabular}{lccccc}\\hline", paste0(row("", Cells), " \\hline"))
for (m in names(lab)) {
  tab <- c(tab, row(lab[[m]], vapply(cells, function(cl) {
    x <- slopes[["slope_mse_f"]][slopes[["cell"]] == cl & slopes[["method"]] == m]
    if (length(x)) sprintf("%s%.2f", if (x < 0) "$-$" else "", abs(x)) else "--"
  }, "")))
}
out[["tab-supp-sim-tuning.tex"]] <- c(tab, tail_float)

## ---- 11. VCBART ----------------------------------------------------------------------
vm <- c("vcbart", "wafc.cv1se", "gam.reml")
rows <- list()
for (cl in cells) for (n in ns) rows[[length(rows) + 1L]] <- list(core, cl, n, cl)
vlab <- c(inhomogeneous.snr1 = "inhomog., SNR 1", inhomogeneous.urho = "inhomog., copula",
          inhomogeneous.xu = "inhomog., $X$ on $U$", mixed.snr1 = "mixed, SNR 1",
          mixed.urho = "mixed, copula", mixed.xu = "mixed, $X$ on $U$", scale = "larger model")
for (cl in names(vlab)) rows[[length(rows) + 1L]] <- list(arms, cl, 1000, vlab[[cl]])
tab <- c(header, head_float(paste0(
  "VCBART beside the WAFC with $t_{\\rm 1se}$ and GAM (REML) in every cell of the ",
  "production run: root mean squared error of prediction (standard error), median time in ",
  "seconds, and ratio of the mean error of VCBART to that of the WAFC. VCBART has no ",
  "structure to report."), "tab:supp-sim-vcbart", "3pt"),
  "\\begin{tabular}{lrccccccc}\\hline",
  paste0(" & & \\multicolumn{2}{c}{VCBART} & \\multicolumn{2}{c}{WAFC} & ",
         "\\multicolumn{2}{c}{GAM (REML)} & Ratio \\\\"),
  "Cell & $n$ & Error & Time & Error & Time & Error & Time & V/W \\\\ \\hline")
for (r in rows) {
  d <- r[[1L]]; cl <- if (identical(d, core)) r[[2L]] else names(vlab)[match(r[[4L]], vlab)]
  n <- r[[3L]]
  cs <- unlist(lapply(vm, function(m) {
    c(sprintf("%.3f (%.3f)", val(d, cl, n, m, "rmse_f_mean"), val(d, cl, n, m, "rmse_f_se")),
      fmt(val(d, cl, n, m, "time_median"), 1))
  }))
  tab <- c(tab, row(r[[4L]], n, cs, fmt(val(d, cl, n, "vcbart", "rmse_f_mean") /
                                          val(d, cl, n, "wafc.cv1se", "rmse_f_mean"), 2)))
}
out[["tab-supp-sim-vcbart.tex"]] <- c(tab, tail_float)

## ---- as afirmacoes sem numero do texto do S9 ------------------------------------------
## predicao: o gam.gcv a frente na smooth e na uneven em todo n e na inhomogeneous em 250, 500
stopifnot(all(vapply(c("smooth", "uneven"), function(cl) {
  all(vapply(ns, function(n) paired(creps, cl, n, "wafc.cv1se", "gam.gcv")[["ratio"]] > 1, TRUE))
}, TRUE)))
## o lasso coordenado: a mesma estrutura exata do WAFC em n = 1000 e 2000
stopifnot(all(vapply(cells, function(cl) {
  all(vapply(c(1000, 2000), function(n) {
    abs(val(core, cl, n, "lasso.cv1se", "exact_support") -
          val(core, cl, n, "wafc.cv1se", "exact_support")) <= 0.02 + 1e-8
  }, TRUE))
}, TRUE)))
## o limiar: o MCP nao mantem nulo e recupera menos que o WAFC com t_min nas tres
stopifnot(all(vapply(names(scells), function(cl) {
  g1v(cl, "bsgl.mcp", "fp") < 0.02 && g1v(cl, "bsgl.mcp", "exact") < g1v(cl, "wafc.g1.cv", "exact") &&
    g1v(cl, "wafc.g1.cv", "rmse") < g1v(cl, "wafc.raw", "rmse")
}, TRUE)),
g1v("mixed.snr1", "gam.reml.cv1se", "rmse") < g1v("mixed.snr1", "wafc.g1.cv1se", "rmse"),
all(vapply(c("scale", "inhomogeneous.snr1"), function(cl) {
  g1v(cl, "wafc.g1.cv1se", "rmse") <
    min(vapply(c("gam.reml.cv1se", "bsgl.cv1se", "klopp.cv1se"), g1v, 0, cl = cl, col = "rmse"))
}, TRUE)))
## 30 replicas: com t_1se o WAFC recupera a estrutura nas duas celulas
stopifnot(all(vapply(c("inhomogeneous", "mixed"), t3, 0, m = "wafc.g1.cv1se", col = "exact") == 1))
## os bracos com moduladores correlacionados ou X em U: estrutura exata sempre
stopifnot(all(vapply(c("inhomogeneous.urho", "inhomogeneous.xu", "mixed.urho", "mixed.xu"),
                     val, 0, d = arms, n = 1000, m = "wafc.cv1se", v = "exact_support") == 1))
## as bandas do intervalo: nunca abaixo da periodica na smooth, uneven e null
stopifnot(all(p30[["vsper"]][p30[["method"]] == "wafc.int.cv1se" &
                               p30[["cell"]] %in% c("smooth", "uneven", "null")] > 1),
          all(p30[["vsper"]][p30[["method"]] == "wafc.int.cv1se" &
                               p30[["cell"]] == "trend"] < 1))
## VCBART: abaixo do WAFC so nos dois bracos de razao 1; o menor dos tres so na inhomogeneous
rcl <- function(r) if (identical(r[[1L]], core)) r[[2L]] else names(vlab)[match(r[[4L]], vlab)]
below <- function(r, m) {
  val(r[[1L]], rcl(r), r[[3L]], "vcbart", "rmse_f_mean") <
    val(r[[1L]], rcl(r), r[[3L]], m, "rmse_f_mean")
}
bw <- vapply(rows, below, TRUE, m = "wafc.cv1se")
bg <- vapply(rows, below, TRUE, m = "gam.reml")
stopifnot(identical(unname(vapply(rows[bw], rcl, "")), c("inhomogeneous.snr1", "mixed.snr1")),
          identical(unname(vapply(rows[bw & bg], rcl, "")), "inhomogeneous.snr1"))

## ---- escrita ---------------------------------------------------------------------------
for (f in names(out)) {
  p <- file.path(here, f)
  if (check) {
    if (!file.exists(p) || !identical(readLines(p), out[[f]])) {
      stop(f, " difere das fontes: rode make-supp-sim.R")
    }
  } else {
    writeLines(out[[f]], p)
  }
}
cat(if (check) "ok\n" else paste(length(out), "arquivos escritos\n"))
