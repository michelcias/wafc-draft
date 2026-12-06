## E10.7: VCBART beside WAFC and GAM (REML), from results/tables/{core,arms,scale}/summary.csv.
## Run from the root of wafc-draft; writes manuscript/tables/sim-vcbart_7.tex.
rd <- function(d) read.csv(file.path("results/tables", d, "summary.csv"))
core <- rd("core"); arms <- rbind(rd("arms"), rd("scale"))
ms <- c("vcbart", "wafc.cv1se", "gam.reml")
get <- function(d, cell, n, m, v) d[d$cell == cell & d$n == n & d$method == m, v]
fmt <- function(x, k) formatC(x, format = "f", digits = k)
cells <- c("smooth", "uneven", "inhomogeneous", "mixed", "null")
rows <- list()
for (cl in cells) for (n in c(250, 500, 1000, 2000)) rows[[length(rows) + 1]] <- list(core, cl, n, cl)
for (cl in c("inhomogeneous.snr1", "inhomogeneous.urho", "inhomogeneous.xu",
             "mixed.snr1", "mixed.urho", "mixed.xu"))
  rows[[length(rows) + 1]] <- list(arms, cl, 1000, cl)
rows[[length(rows) + 1]] <- list(arms, "scale", 1000, "larger model")
out <- c("% Gerado por tables/make-sim-vcbart.R (E10.7) de results/tables/.",
  "% \\color{colR2} dentro do float (D86).",
  "\\begin{table}[tp]", "\\color{colR2}",
  paste0("\\caption{Simulation, the VCBART beside the WAFC and GAM (REML) in every ",
  "cell run: the root mean squared error of prediction (standard error), the median ",
  "time in seconds, and the ratio of the error of the VCBART to that of the WAFC. ",
  "The VCBART is a sum of trees with no additive decomposition, so it has no ",
  "structure to report. The first twenty rows are the cells of the main design, ",
  "the next six the arms and the last the larger model, at $n = 1000$.}"),
  "\\label{tab:sim-vcbart}", "\\centering", "\\footnotesize", "\\setlength{\\tabcolsep}{3pt}",
  "\\begin{tabular}{l r cc cc cc c}", "\\hline",
  " & & \\multicolumn{2}{c}{VCBART} & \\multicolumn{2}{c}{WAFC} & \\multicolumn{2}{c}{GAM (REML)} & Ratio \\\\",
  "Cell & $n$ & Error & Time & Error & Time & Error & Time & V/W \\\\", "\\hline")
for (r in rows) {
  d <- r[[1]]; cl <- r[[2]]; n <- r[[3]]
  cs <- unlist(lapply(ms, function(m) c(
    sprintf("%s (%s)", fmt(get(d, cl, n, m, "rmse_f_mean"), 3), fmt(get(d, cl, n, m, "rmse_f_se"), 3)),
    fmt(get(d, cl, n, m, "time_median"), 1))))
  ratio <- get(d, cl, n, "vcbart", "rmse_f_mean") / get(d, cl, n, "wafc.cv1se", "rmse_f_mean")
  out <- c(out, paste0(r[[4]], " & ", n, " & ", paste(cs, collapse = " & "), " & ", fmt(ratio, 2), " \\\\"))
}
out <- c(out, "\\hline", "\\end{tabular}", "\\end{table}", "")
writeLines(out, "manuscript/tables/sim-vcbart_7.tex")
