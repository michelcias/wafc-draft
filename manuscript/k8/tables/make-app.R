## E12.2d (2026-12-07): as Tabelas 4 e 5 da k = 8, a aplicacao de nove blocos (D149, D150, D153).
## Le os resultados da E11.2c e da E11.2d em results/tables/e112c/:
##   e112c-blocks.csv   frequencias e amostra inteira do WAFC e do gam.reml limiarizado (por regra)
##   e112c-gthrcv.csv   o mesmo com o gam.cv limiarizado (extensao declarada, D150)
##   e112c-splits.csv   o RMSE de teste por particao (nove blocos; e os de quatro, pareados)
##   gthr.cv-splitNN.rds o RMSE de teste do gam.cv limiarizado por particao (so ele nao esta num CSV)
## Escreve tab-app-struct.tex e tab-app-pred.tex nesta pasta. O tempo (D152) e a mediana
## das particoes de wafc-studies/results/application/tables/time-marylebone.csv
## (wafc/scripts/24-app-time.R: maquina ociosa, WAFC com o motor da Gram).
## Uso (da raiz do repositorio ou de qualquer pasta):
##   Rscript manuscript/k8/tables/make-app.R
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
root <- normalizePath(file.path(here, "..", "..", ".."))
cache <- file.path(root, "results", "tables", "e112c")
rd <- function(f) utils::read.csv(file.path(cache, f), stringsAsFactors = FALSE)

blk <- rd("e112c-blocks.csv")
ext <- rd("e112c-gthrcv.csv")
spl <- rd("e112c-splits.csv")
stopifnot(identical(blk[["block"]], ext[["block"]]), nrow(spl) == 20L,
          all(spl[["split"]] == 1:20))
## o CSV da extensao repete as colunas do WAFC e do gam.reml: confere
stopifnot(isTRUE(all.equal(blk[["wafc.cv1se"]], ext[["f.W.cv1se"]])),
          isTRUE(all.equal(blk[["gam.cv1se"]], ext[["f.Greml.cv1se"]])),
          isTRUE(all.equal(blk[["wafc.cv"]], ext[["f.W.cv"]])),
          isTRUE(all.equal(blk[["gam.cv"]], ext[["f.Greml.cv"]])))

## ---- Tabela 4: estrutura -------------------------------------------------------------
cnt <- function(f) as.integer(round(20 * f))
cell <- function(f, whole) {
  sprintf("%d%s", cnt(f), ifelse(whole, "$^{\\dagger}$", "\\phantom{$^{\\dagger}$}"))
}
has <- function(s, ch) grepl(ch, s, fixed = TRUE)
rows4 <- character(nrow(ext))
for (i in seq_len(nrow(ext))) {
  e <- ext[i, ]
  rows4[i] <- paste0(
    "\\texttt{", e[["block"]], "} & ",
    paste(c(cell(e[["f.W.cv1se"]], has(e[["whole.cv1se"]], "W")),
            cell(e[["f.W.cv"]], has(e[["whole.cv"]], "W")),
            cell(e[["f.Greml.cv1se"]], has(e[["whole.cv1se"]], "R")),
            cell(e[["f.Greml.cv"]], has(e[["whole.cv"]], "R")),
            cell(e[["f.Gcv.cv1se"]], has(e[["whole.cv1se"]], "C")),
            cell(e[["f.Gcv.cv"]], has(e[["whole.cv"]], "C"))),
          collapse = " & "), " \\\\")
}
## a amostra inteira dos dois arquivos tem de coincidir para o WAFC e o gam.reml
stopifnot(all(has(ext[["whole.cv1se"]], "W") == blk[["whole.wafc.cv1se"]]),
          all(has(ext[["whole.cv1se"]], "R") == blk[["whole.gam.cv1se"]]),
          all(has(ext[["whole.cv"]], "W") == blk[["whole.wafc.cv"]]),
          all(has(ext[["whole.cv"]], "R") == blk[["whole.gam.cv"]]))
tab4 <- c(
  "% Tabela 4 da k = 8 (E12.2d), gerada por manuscript/k8/tables/make-app.R de",
  "% results/tables/e112c/e112c-gthrcv.csv (E11.2c, E11.2d). Nao editar a mao.",
  "\\begin{table}[tp]",
  paste0("\\caption{Marylebone Road, nine blocks: the partitions, of 20, in which ",
         "each block is kept, by rule; a dagger marks the blocks kept on the whole ",
         "sample. The threshold on GAM (CV) is outside the design fixed in advance.}"),
  "\\label{tab:app-struct}\\centering\\small",
  "\\begin{tabular}{lcccccc}\\hline",
  paste0(" & \\multicolumn{2}{c}{WAFC} & \\multicolumn{2}{c}{GAM (REML)} & ",
         "\\multicolumn{2}{c}{GAM (CV)} \\\\"),
  paste0("Block & $t_{\\rm 1se}$ & $t_{\\min}$ & $t_{\\rm 1se}$ & $t_{\\min}$ & ",
         "$t_{\\rm 1se}$ & $t_{\\min}$ \\\\ \\hline"),
  rows4,
  "\\hline\\end{tabular}\\end{table}")
writeLines(tab4, file.path(here, "tab-app-struct.tex"))

## ---- Tabela 5: predicao ----------------------------------------------------------------
gv <- lapply(1:20, function(s) {
  readRDS(file.path(cache, sprintf("gthr.cv-split%02d.rds", s)))[["gthr"]]
})
## o ajuste sem limiar do gthr.cv e o gam.cv da mesma particao (como no report do 21)
stopifnot(isTRUE(all.equal(vapply(gv, function(z) z[["rmse"]], 0),
                           spl[["gam.cv"]], tolerance = 1e-10)))
gcv1se <- vapply(gv, function(z) z[["rules"]][["cv1se"]][["rmse"]], 0)
gcvmin <- vapply(gv, function(z) z[["rules"]][["cv"]][["rmse"]], 0)
splines <- c("gam.reml", "gam.gcv", "gam.cv", "gam.ar1")
best <- apply(as.matrix(spl[, splines]), 1L, min)
stopifnot(isTRUE(all.equal(best, spl[["best"]])))
## O CSV guarda 15 algarismos; o gam.cv limiarizado que mantem todos os blocos empata
## exatamente com o gam.cv, e o arredondamento desfaria o empate. As vitorias se contam,
## como no report do 21, contra o gam.cv sem arredondar (o do .rds), que e o melhor
## spline nas 20 particoes (conferido).
gcv_exact <- vapply(gv, function(z) z[["rmse"]], 0)
stopifnot(all(abs(best - spl[["gam.cv"]]) == 0))
best <- gcv_exact
R <- list(
  list("Nine blocks", "WAFC, $t_{\\rm 1se}$", spl[["wafc.cv1se"]], "wafc9.1se"),
  list("", "WAFC, $t_{\\min}$", spl[["wafc.cv"]], "wafc9.min"),
  list("", "GAM (REML)", spl[["gam.reml"]], "gam9.reml"),
  list("", "GAM (GCV)", spl[["gam.gcv"]], "gam9.gcv"),
  list("", "GAM (CV)", spl[["gam.cv"]], "gam9.cv"),
  list("", "GAM (AR1)", spl[["gam.ar1"]], "gam9.ar1"),
  list("", "GAM (CV), $t_{\\rm 1se}$", gcv1se, "gam9.cv.1se"),
  list("", "GAM (CV), $t_{\\min}$", gcvmin, "gam9.cv.min"),
  list("Four blocks", "WAFC, $t_{\\rm 1se}$", spl[["four.wafc.cv1se"]], "wafc4.1se"),
  list("", "WAFC, $t_{\\min}$", spl[["four.wafc.cv"]], "wafc4.min"),
  list("", "GAM (REML)", spl[["four.gam.reml"]], "gam4.reml"))
is_spline9 <- c(FALSE, FALSE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE)
tim <- utils::read.csv(file.path(root, "wafc-studies", "results", "application", "tables",
                                 "time-marylebone.csv"), stringsAsFactors = FALSE)
keys <- vapply(R, function(r) r[[4L]], "")
stopifnot(setequal(tim[["row"]], keys), all(tim[["same_choice"]]), all(tim[["load_before"]] < 3),
          all(table(tim[["row"]]) == 3L))
time_s <- vapply(keys, function(k) {
  sub("\\.$", "", formatC(stats::median(tim[["seconds"]][tim[["row"]] == k]),
                          digits = 3L, format = "fg", flag = "#"))
}, "")
rows5 <- character(length(R))
for (i in seq_along(R)) {
  x <- R[[i]][[3L]]
  wins <- if (is_spline9[i]) "--" else sprintf("%d", sum(x < best * (1 - 1e-6)))
  rows5[i] <- sprintf("%s & %s & %.2f & %.3f & %s & %s \\\\",
                      R[[i]][[1L]], R[[i]][[2L]], mean(x), mean(x / best), wins,
                      time_s[i])
}
rows5[9L] <- paste0("\\hline ", rows5[9L])
tab5 <- c(
  "% Tabela 5 da k = 8 (E12.2d), gerada por manuscript/k8/tables/make-app.R de",
  "% results/tables/e112c/e112c-splits.csv e gthr.cv-splitNN.rds (E11.2c, E11.2d). Nao editar a mao.",
  "% Tempo: mediana das particoes 1 a 3, wafc-studies/results/application/tables/time-marylebone.csv.",
  "\\begin{table}[tp]",
  paste0("\\caption{Marylebone Road: test RMSE (ppb) over 20 partitions; mean ",
         "ratio to the best nine-block spline; partitions below it by a relative margin "
         , "over $10^{-6}$; time per fit.}"),
  "\\label{tab:app-pred}\\centering\\small",
  "\\begin{tabular}{llcccc}\\hline",
  "Model & Method & RMSE & Ratio & Wins & Time (s) \\\\ \\hline",
  rows5,
  "\\hline\\end{tabular}\\end{table}")
writeLines(tab5, file.path(here, "tab-app-pred.tex"))
cat("escritas:", file.path(here, c("tab-app-struct.tex", "tab-app-pred.tex")), sep = "\n")

## ---- Conferencia (E12.2d): cada numero e cada afirmacao do texto do §6 ------------------
## Rscript manuscript/k8/tables/make-app.R --check   (imprime "ok" ou para no primeiro erro)
if ("--check" %in% commandArgs(trailingOnly = TRUE)) {
  ok <- function(what, cond, val = "") {
    if (!isTRUE(cond)) stop("FALHOU: ", what, " ", val)
    cat(sprintf("ok  %-58s %s\n", what, val))
  }
  w0 <- readRDS(file.path(cache, "wafc-split00.rds"))
  sz <- t(vapply(1:20, function(s) {
    unlist(readRDS(file.path(cache, sprintf("wafc-split%02d.rds", s)))[["sizes"]][
      c("ntrain", "ntest")])
  }, numeric(2)))
  ok("57,153 hours (whole sample)", w0[["sizes"]][["ntrain"]] == 57153L, w0[["sizes"]][["ntrain"]])
  ok("358 weeks", w0[["sizes"]][["blocks"]] == 358L, w0[["sizes"]][["blocks"]])
  n20 <- function(col, b) cnt(ext[ext[["block"]] == b, col])
  st <- function(col, b) { k <- n20(col, b); if (k >= 18) "keep" else if (k <= 2) "zero" else "undecided" }
  kept <- c("one:wd", "one:hr", "one:doy", "nox:hr"); zero <- c("nox:wd", "ws:wd")
  und <- c("nox:doy", "ws:hr", "ws:doy")
  ok("t1se WAFC keeps background x3 and nox:hr", all(vapply(kept, st, "", col = "f.W.cv1se") == "keep"))
  ok("t1se WAFC zeroes nox:wd, ws:wd", all(vapply(zero, st, "", col = "f.W.cv1se") == "zero"))
  ok("t1se WAFC leaves nox:doy, ws:hr, ws:doy undecided",
     all(vapply(und, st, "", col = "f.W.cv1se") == "undecided"),
     paste(vapply(und, n20, 0L, col = "f.W.cv1se"), collapse = ", "))
  wh <- stats::setNames(ext[["whole.cv1se"]], ext[["block"]])
  ok("whole t1se: WAFC zeroes nox:doy, ws:hr; both GAM thr keep",
     all(wh[c("nox:doy", "ws:hr")] == "-RC"), paste(wh[c("nox:doy", "ws:hr")], collapse = " "))
  ok("whole t1se: other blocks the same in the three",
     all(wh[setdiff(names(wh), c("nox:doy", "ws:hr"))] %in% c("WRC", "---")))
  dmax <- max(abs(ext[["f.W.cv"]] - ext[["f.Gcv.cv"]]))
  ok("t_min: GAM (CV) thr same structure as WAFC (<= 0.15, whole equal)",
     dmax <= 0.15 && all(has(ext[["whole.cv"]], "W") == has(ext[["whole.cv"]], "C")),
     sprintf("max diff %.2f (%d partitions)", dmax, as.integer(round(20 * dmax))))
  ok("nox:doy t1se kept 9, 15, 19 (WAFC, GAM CV, GAM REML)",
     identical(c(n20("f.W.cv1se", "nox:doy"), n20("f.Gcv.cv1se", "nox:doy"),
                 n20("f.Greml.cv1se", "nox:doy")), c(9L, 15L, 19L)))
  ok("nox:doy t1se: undecided in WAFC and GAM (CV), kept in GAM (REML)",
     identical(unname(vapply(c("f.W.cv1se", "f.Gcv.cv1se", "f.Greml.cv1se"), st, "", b = "nox:doy")),
               c("undecided", "undecided", "keep")))
  ok("canyon blocks (nox:wd, ws:wd) zero in 20 of 20 by the three under t1se",
     all(unlist(ext[ext[["block"]] %in% zero, c("f.W.cv1se", "f.Greml.cv1se", "f.Gcv.cv1se")]) == 0))
  v <- w0[["rows"]][["wafc.cv1se"]][["components"]][["nox", "hr"]]
  hr <- 24 * w0[["grid"]][, "hr"] - 0.5
  ok("nox:hr moves over 4.3 points, lowest at night",
     round(diff(range(v)), 1) == 4.3 && (hr[which.min(v)] < 5 || hr[which.min(v)] > 21),
     sprintf("%.2f, min at hour %.1f", diff(range(v)), hr[which.min(v)]))
  ok("WAFC t_min 13.02, GAM (CV) 13.08",
     sprintf("%.2f", mean(spl[["wafc.cv"]])) == "13.02" && sprintf("%.2f", mean(spl[["gam.cv"]])) == "13.08")
  ok("GAM (CV) is the best spline in all 20", all(spl[["gam.cv"]] == spl[["best"]]))
  d <- spl[["wafc.cv"]] - spl[["gam.cv"]]
  se <- sqrt((1 / 20 + mean(sz[, "ntest"] / sz[, "ntrain"])) * stats::var(d))
  ok("paired difference -0.06, SE 0.06 (Nadeau-Bengio)",
     sprintf("%.2f", mean(d)) == "-0.06" && sprintf("%.2f", se) == "0.06",
     sprintf("%.3f, %.3f", mean(d), se))
  ok("WAFC t1se 2.3% behind the best spline",
     sprintf("%.1f", 100 * (mean(spl[["wafc.cv1se"]] / best) - 1)) == "2.3")
  r94 <- c(mean(spl[["wafc.cv1se"]] / spl[["four.wafc.cv1se"]]),
           mean(spl[["wafc.cv"]] / spl[["four.wafc.cv"]]),
           mean(spl[["gam.reml"]] / spl[["four.gam.reml"]]))
  ok("nine vs four: 3.6% and 4.6% better; REML 5.2% worse",
     identical(sprintf("%.1f", 100 * abs(1 - r94)), c("3.6", "4.6", "5.2")),
     paste(sprintf("%.6f", r94), collapse = " "))
  ok("nine vs four: WAFC wins 18 and 20",
     sum(spl[["wafc.cv1se"]] < spl[["four.wafc.cv1se"]]) == 18L &&
       sum(spl[["wafc.cv"]] < spl[["four.wafc.cv"]]) == 20L)
  cat("fora dos CSVs: 10% (Carslaw, 2005); 2.0% a 2.6% da Beijing (D85, E6.1b); J, k, 30%, 10 folds,",
      "18 e 2 de 20 (docs/desenho-E11.2c.md §3 a §5)\n")
}
