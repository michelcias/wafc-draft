## E12.3a: os numeros empiricos dos rascunhos da k = 8 como macros (regra 6 do plano).
## Le as fontes e escreve numbers_8.tex nesta pasta. Nenhum numero e digitado aqui.
## Uso: Rscript manuscript/k8/numbers/make-numbers.R
## Com options(numbers.write = FALSE) antes do source(), so monta a lista `numbers`
## (e como o check-numbers.R o usa).
if (!exists("here_numbers")) {
  args <- commandArgs(trailingOnly = FALSE)
  here_numbers <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
}
root <- normalizePath(file.path(here_numbers, "..", "..", ".."))
src <- function(...) file.path(root, ...)
rd <- function(f) utils::read.csv(src(f), stringsAsFactors = FALSE)

numbers <- list()
add <- function(name, value, source) {
  stopifnot(grepl("^[A-Za-z]+$", name), is.null(numbers[[name]]),
            length(value) == 1L, !is.na(value), nzchar(value))
  numbers[[name]] <<- list(value = value, source = source)
}
fx <- function(x, d) { stopifnot(length(x) == 1L, is.finite(x)); sprintf("%.*f", d, x) }
one <- function(x) { stopifnot(length(x) == 1L); x }

## ---- §3: o numero de colunas da celula mixed ------------------------------------------
cell <- yaml::read_yaml(src("wafc-studies/config/core.yaml"))[["cells"]][["mixed"]]
Jw <- 6L  # o J e o n sao os do exemplo do texto (rem:wide)
add("numMixedColumns", sprintf("%d", as.integer(cell[["p"]] * cell[["q"]] * (2^Jw - 1))),
    "pq(2^6 - 1), p e q da celula mixed em wafc-studies/config/core.yaml")

## ---- §4: a conferencia dos motores (D89, D145) ----------------------------------------
f <- "wafc/cache/e113b/d89/d89.csv"
d89 <- rd(f)
d89 <- d89[d89[["split"]] > 0, ]  # a particao 0 e a amostra inteira
stopifnot(all(d89[["same.J"]]), all(d89[["same.blocks"]]))
add("numEnginePartitions", sprintf("%d", length(unique(d89[["split"]]))),
    paste(f, "split > 0"))
## as diferencas relativas do CSV: lambda, t e RMSE
rel <- intersect(c("dlambda", "dt", "drmse"), names(d89))
dmax <- max(unlist(d89[, rel]), na.rm = TRUE)
add("numEngineDiffExp", sprintf("%d", as.integer(ceiling(log10(dmax)))),
    paste(f, "teto do log10 do maximo de", paste(rel, collapse = ", ")))

## ---- §4: o termo polinomial (G2) ------------------------------------------------------
f <- "wafc/cache/e92c/g2.csv"
g2 <- rd(f)
g <- function(method, cell, n, col) {
  one(g2[g2[["method"]] == method & g2[["cell"]] == cell & g2[["n"]] == n, col])
}
meth <- c(Zero = "wafc.cv1se", One = "wafc.poly.cv1se", Two = "wafc.poly2.cv1se")
add("numPolyReplicates", sprintf("%d", one(unique(g2[g2[["cell"]] == "trend", "R"]))),
    paste(f, "R, cell trend"))
ns <- sort(unique(g2[g2[["cell"]] == "trend", "n"]))
stopifnot(length(ns) == 2L)
add("numPolyNsmall", sprintf("%d", ns[1L]), paste(f, "n"))
add("numPolyNlarge", sprintf("%d", ns[2L]), paste(f, "n"))
for (k in names(meth)) {
  for (i in 1:2) {
    add(paste0("numPolyRatioDeg", k, c("Nsmall", "Nlarge")[i]),
        fx(g(meth[[k]], "trend", ns[i], "ratio"), if (k == "Zero") 1L else 2L),
        sprintf("%s ratio, %s, trend, n = %d", f, meth[[k]], ns[i]))
  }
}
per <- c("smooth", "inhomogeneous", "mixed", "null", "uneven")
v <- g2[g2[["method"]] == "wafc.poly2.cv1se" & g2[["cell"]] %in% per, "vsper"]
stopifnot(length(v) == 10L)
add("numPolyPeriodicLoss", fx(100 * (max(v) - 1), 0L),
    paste(f, "100 (max vsper - 1), wafc.poly2, celulas periodicas"))

## ---- §6: a aplicacao de nove blocos ---------------------------------------------------
dir <- "wafc/cache/e112c"
w0 <- readRDS(src(dir, "wafc-split00.rds"))
spl <- rd(file.path(dir, "e112c-splits.csv"))
ext <- rd(file.path(dir, "e112c-gthrcv.csv"))
n <- as.integer(w0[["sizes"]][["ntrain"]])
add("numAppHours", format(n, big.mark = ",", trim = TRUE),
    paste0(dir, "/wafc-split00.rds sizes$ntrain"))
add("numAppWeeks", sprintf("%d", as.integer(w0[["sizes"]][["blocks"]])),
    paste0(dir, "/wafc-split00.rds sizes$blocks"))
add("numPartitions", sprintf("%d", nrow(spl)), paste0(dir, "/e112c-splits.csv, linhas"))
kept <- function(col) {
  sprintf("%d", as.integer(round(nrow(spl) * one(ext[ext[["block"]] == "nox:doy", col]))))
}
for (m in list(c("Wafc", "f.W.cv1se"), c("GamCv", "f.Gcv.cv1se"), c("GamReml", "f.Greml.cv1se"))) {
  add(paste0("numAppNoxDoyKept", m[1L]), kept(m[2L]),
      sprintf("%s/e112c-gthrcv.csv %s, nox:doy, vezes o numero de particoes", dir, m[2L]))
}
amp <- diff(range(w0[["rows"]][["wafc.cv1se"]][["components"]][["nox", "hr"]]))
add("numAppSlopeRange", fx(amp, 1L),
    paste0(dir, "/wafc-split00.rds, amplitude do nox:hr, wafc.cv1se"))
add("numAppRmseWafcMin", fx(mean(spl[["wafc.cv"]]), 2L),
    paste0(dir, "/e112c-splits.csv, media de wafc.cv"))
add("numAppRmseGamCv", fx(mean(spl[["gam.cv"]]), 2L),
    paste0(dir, "/e112c-splits.csv, media de gam.cv"))
sz <- vapply(seq_len(nrow(spl)), function(s) {
  z <- readRDS(src(dir, sprintf("wafc-split%02d.rds", s)))[["sizes"]]
  z[["ntest"]] / z[["ntrain"]]
}, 0)
d <- spl[["wafc.cv"]] - spl[["gam.cv"]]
add("numAppPairedDiff", fx(mean(d), 2L),
    paste0(dir, "/e112c-splits.csv, media de wafc.cv - gam.cv"))
add("numAppPairedSe", fx(sqrt((1 / nrow(spl) + mean(sz)) * stats::var(d)), 2L),
    paste0(dir, ", erro-padrao de Nadeau-Bengio (splits.csv e sizes dos .rds)"))
add("numAppBehindOnese", fx(100 * (mean(spl[["wafc.cv1se"]] / spl[["best"]]) - 1), 1L),
    paste0(dir, "/e112c-splits.csv, wafc.cv1se / best"))
nine4 <- function(a, b) fx(100 * abs(1 - mean(spl[[a]] / spl[[b]])), 1L)
add("numAppNineGainOnese", nine4("wafc.cv1se", "four.wafc.cv1se"),
    paste0(dir, "/e112c-splits.csv, wafc.cv1se / four.wafc.cv1se"))
add("numAppNineGainMin", nine4("wafc.cv", "four.wafc.cv"),
    paste0(dir, "/e112c-splits.csv, wafc.cv / four.wafc.cv"))
add("numAppNineRemlLoss", nine4("gam.reml", "four.gam.reml"),
    paste0(dir, "/e112c-splits.csv, gam.reml / four.gam.reml"))

## ---- §6: o tempo por ajuste (D152) ----------------------------------------------------
f <- "wafc-studies/results/application/tables/time-marylebone.csv"
tim <- rd(f)
for (z in list(c("Wafc", "wafc9.1se"), c("GamCv", "gam9.cv"))) {
  s <- tim[["seconds"]][tim[["row"]] == z[2L]]
  stopifnot(length(s) == 3L)
  add(paste0("numAppTime", z[1L]),
      sub("\\.$", "", formatC(stats::median(s), digits = 3L, format = "fg", flag = "#")),
      sprintf("%s, mediana de seconds, %s", f, z[2L]))
}

## ---- §6: Beijing contra o gam.cv (o compendio, E12.2g1) -------------------------------
f <- "wafc-studies/results/application/tables/prediction-beijing.heat.csv"
pb <- rd(f)
## o gam.cv e o spline de menor RMSE medio (a razao do CSV e ao melhor spline da particao)
stopifnot(all(pb[["versus"]] == "gam.cv"))
r <- vapply(c("wafc.cv1se", "wafc.cv"), function(m) {
  one(pb[pb[["label"]] == m, "ratio_best_spline"])
}, 0)
add("numBeijingBehindLow", fx(100 * (min(r) - 1), 1L), paste(f, "razao ao melhor spline, menor"))
add("numBeijingBehindHigh", fx(100 * (max(r) - 1), 1L), paste(f, "razao ao melhor spline, maior"))

## ---- §5: a simulacao (E12.2e) -------------------------------------------------------
sok <- function(x) x[is.na(x[["error"]]) | x[["error"]] == "", ]
fc <- "results/tables/core/replicates.csv"
fs <- "results/tables/core/summary.csv"
fa <- "results/tables/arms/replicates.csv"
core <- sok(rd(fc))
arms <- sok(rd(fa))
csum <- rbind(rd(fs), rd("results/tables/scale/summary.csv"))
## razao pareada de rmse_f (a sobre b), uma por replica; vitorias com a tolerancia da D163
sratio <- function(D, cell, n, a, b) {
  A <- D[D[["cell"]] == cell & D[["n"]] == n & D[["method"]] == a, ]
  B <- D[D[["cell"]] == cell & D[["n"]] == n & D[["method"]] == b, ]
  r <- A[["rmse_f"]] / B[["rmse_f"]][match(A[["rep"]], B[["rep"]])]
  r <- r[!is.na(r)]
  stopifnot(length(r) > 0L)
  r
}
mr <- function(...) mean(sratio(...))
pct <- function(x) fx(100 * abs(x), 0L)
for (k in list(c("Inh", "inhomogeneous"), c("Mix", "mixed"))) {
  r <- sratio(core, k[2L], 1000, "wafc.cv1se", "gam.reml")
  stopifnot(mean(r) < 1)
  add(paste0("numSim", k[1L], "RemlGain"), pct(1 - mean(r)),
      sprintf("%s, 1 - media wafc.cv1se/gam.reml, %s, n = 1000", fc, k[2L]))
  o <- mr(core, k[2L], 1000, "wafc.cv1se", "oracle")
  stopifnot(o > 1)
  add(paste0("numSim", k[1L], "Oracle"), pct(o - 1),
      sprintf("%s, media wafc.cv1se/oracle - 1, %s, n = 1000", fc, k[2L]))
}
for (k in list(c("Smooth", "smooth"), c("Uneven", "uneven"))) {
  r <- mr(core, k[2L], 1000, "wafc.cv1se", "gam.reml")
  stopifnot(r > 1)
  add(paste0("numSim", k[1L], "Loss"), pct(r - 1),
      sprintf("%s, media wafc.cv1se/gam.reml - 1, %s, n = 1000", fc, k[2L]))
}
r <- vapply(c(250, 500), function(n) mr(core, "inhomogeneous", n, "wafc.cv1se", "gam.gcv"), 0)
stopifnot(all(r > 1), mr(core, "mixed", 2000, "wafc.cv1se", "gam.reml") > 1,
          mr(core, "inhomogeneous", 2000, "wafc.cv1se", "gam.reml") > 1,
          mr(core, "mixed", 250, "wafc.cv1se", "gam.reml") > 1)
cs <- function(cell, n, method, col) {
  one(csum[csum[["cell"]] == cell & csum[["n"]] == n & csum[["method"]] == method, col])
}
## a estrutura exata em n = 1000 nas cinco celulas do nucleo (frase do texto)
stopifnot(all(vapply(c("smooth", "uneven", "inhomogeneous", "mixed", "null"),
                     cs, 0, n = 1000, method = "wafc.cv1se", col = "exact_support") == 1))
for (k in list(c("InhMid", "inhomogeneous", 500), c("MixMid", "mixed", 500))) {
  add(paste0("numSimExact", k[1L]),
      pct(cs(k[2L], as.numeric(k[3L]), "wafc.cv1se", "exact_support")),
      sprintf("%s exact_support, wafc.cv1se, %s, n = %s", fs, k[2L], k[3L]))
}
## o ruido forte (razao 1) contra os GAMs sem limiar e os outros bracos
w <- c("inhomogeneous.snr1", "mixed.snr1")
r <- vapply(w, function(cl) mr(arms, cl, 1000, "wafc.cv1se", "gam.reml"), 0)
stopifnot(all(r > 1),
          all(vapply(w, function(cl) mr(arms, cl, 1000, "wafc.cv", "gam.reml"), 0) < 1),
          mr(arms, w[1L], 1000, "wafc.cv", "gam.gcv") > 1,
          mr(arms, w[1L], 1000, "wafc.cv1se", "gam.gcv") > 1)
stopifnot(identical(pct(min(r) - 1), pct(max(r) - 1)))
add("numSimWeakLoss", pct(max(r) - 1), paste(fa, "media wafc.cv1se/gam.reml - 1, as duas snr1"))
r <- vapply(c("inhomogeneous.urho", "mixed.urho", "inhomogeneous.xu", "mixed.xu"),
            function(cl) mr(arms, cl, 1000, "wafc.cv1se", "gam.reml"), 0)
add("numSimArmLow", fx(min(r), 2L), paste(fa, "menor media wafc.cv1se/gam.reml, urho e xu"))
add("numSimArmHigh", fx(max(r), 2L), paste(fa, "maior media wafc.cv1se/gam.reml, urho e xu"))

## o gam.ad (E11.6, G4; D168): razao, falhas e o intervalo com elas imputadas
f <- "wafc-studies/outputs/e116-g4/ratios.csv"
g4 <- rd(f)
g4 <- g4[order(g4[["cell"]], g4[["n"]]), ]
stopifnot(identical(g4[["cell"]], rep(c("inhomogeneous", "mixed"), c(3L, 2L))),
          identical(as.numeric(g4[["n"]]), c(500, 1000, 2000, 500, 1000)))
add("numSimAdRatioLow", fx(min(g4[["ratio"]]), 2L), paste(f, "menor ratio"))
add("numSimAdRatioHigh", fx(max(g4[["ratio"]]), 2L), paste(f, "maior ratio"))
add("numSimAdImputedLow", fx(min(g4[["fail_lo"]]), 2L), paste(f, "menor fail_lo"))
add("numSimAdImputedHigh", fx(max(g4[["fail_hi"]]), 2L), paste(f, "maior fail_hi"))
for (i in 1:5) {
  k <- c("InhA", "InhB", "InhC", "MixA", "MixB")[i]
  add(paste0("numSimAdFail", k), sprintf("%d", as.integer(g4[["failed"]][i])),
      sprintf("%s failed, %s, n = %d", f, g4[["cell"]][i], g4[["n"]][i]))
}
## pergunta 129: a mixed 500 nas replicas sem candidato k > 5 falho (a regra do read.R)
gk <- rd("wafc-studies/outputs/e116-g4/tables/gam_k.csv")
gk <- gk[gk[["cell"]] == "mixed" & gk[["n"]] == 500, ]
bad <- !is.na(gk[["error"]]) & gk[["error"]] != "" & gk[["k"]] != 5 &
  !grepl("^not fitted", gk[["error"]])
clean <- setdiff(gk[["rep"]], gk[["rep"]][bad])
ad <- sok(rd("wafc-studies/outputs/e116-g4/tables/replicates.csv"))
ad <- ad[ad[["cell"]] == "mixed" & ad[["n"]] == 500 & ad[["rep"]] %in% clean, ]
wm <- core[core[["cell"]] == "mixed" & core[["n"]] == 500 & core[["method"]] == "wafc.cv1se", ]
r <- wm[["rmse_f"]][match(ad[["rep"]], wm[["rep"]])] / ad[["rmse_f"]]
stopifnot(length(r) > 0L, !anyNA(r), mean(r) > 1)
add("numSimAdCleanCount", sprintf("%d", length(r)),
    "e116-g4/tables, mixed 500, replicas com gam.ad ajustado e sem k > 5 falho")
add("numSimAdCleanRatio", fx(mean(r), 2L), "idem, media wafc.cv1se/gam.ad")

## a estrutura sob o mesmo limiar (E11.6, G1)
f <- "wafc-studies/outputs/e116-g1/structure.csv"
st <- rd(f)
ex <- function(cell, method) {
  one(st[st[["cell"]] == cell & st[["method"]] == method, "exact"])
}
others <- function(rule) paste0(c("gam.reml.", "bsgl.", "klopp."), rule)
## frases sem numero: o WAFC na frente na scale com cv1se; empate nas snr1 com cv (D97)
stopifnot(all(ex("scale", "wafc.g1.cv1se") > vapply(others("cv1se"), ex, 0, cell = "scale")))
for (cl in w) {
  g <- vapply(c("bsgl.cv", "klopp.cv"), ex, 0, cell = cl)
  stopifnot(all(abs(g - ex(cl, "wafc.g1.cv")) <= 0.02 + 1e-8),
            ex(cl, "gam.reml.cv") < ex(cl, "wafc.g1.cv"))
}
stopifnot(ex("scale", "bsgl.cv") > ex("scale", "wafc.g1.cv"))
add("numSimLargeMinExactBsgl", pct(ex("scale", "bsgl.cv")), paste(f, "scale, bsgl.cv"))
add("numSimLargeMinExactWafc", pct(ex("scale", "wafc.g1.cv")), paste(f, "scale, wafc.g1.cv"))
f <- "wafc-studies/outputs/e116-g1/pairs.csv"
pr <- rd(f)
cellrule <- c(scale = "cv1se", inhomogeneous.snr1 = "cv", mixed.snr1 = "cv")
pr <- pr[pr[["R"]] == 100 & pr[["rule"]] == cellrule[pr[["cell"]]] & pr[["comp"]] != "bsgl.mcp", ]
stopifnot(nrow(pr) == 9L, all(pr[["ratio"]] < 1))
add("numSimThrRatioLow", fx(min(pr[["ratio"]]), 2L), paste(f, "R = 100, regra da celula, menor"))
add("numSimThrRatioHigh", fx(max(pr[["ratio"]]), 2L), paste(f, "R = 100, regra da celula, maior"))

## as trends (E11.6, G2)
f <- "wafc-studies/outputs/e116-g2/ratios.csv"
tr <- rd(f)
tg <- function(method, cell) {
  x <- tr[tr[["method"]] == method & tr[["cell"]] == cell, ]
  x[["ratio"]][order(x[["n"]])]
}
z <- tg("wafc.cv1se", "trend")
p2 <- tg("wafc.poly2.cv1se", "trend")
gc <- tg("gam.gcv", "trend")
stopifnot(all(p2 > 1), gc[1L] > p2[1L], gc[2L] < p2[2L],
          all(tg("wafc.poly.cv1se", "trend.inhom") < 1),
          all(tg("wafc.poly2.cv1se", "trend.inhom") < 1),
          all(tg("gam.gcv", "trend.inhom") < tg("wafc.poly2.cv1se", "trend.inhom")),
          all(tg("gam.gcv", "trend.inhom") < tg("wafc.poly.cv1se", "trend.inhom")))
add("numSimTrendZeroTimes", sprintf("%d", as.integer(floor(min(z)))),
    paste(f, "piso do menor ratio do wafc.cv1se na trend"))

## o tempo da producao E4.4 (nao o da E11.6, D152)
tm <- function(cell, method) cs(cell, 1000, method, "time_median")
core5 <- c("smooth", "uneven", "inhomogeneous", "mixed", "null", "scale")
wt <- vapply(core5, tm, 0, method = "wafc.cv1se")
gt <- vapply(c("smooth", "uneven", "inhomogeneous", "null"), tm, 0, method = "gam.reml")
add("numSimTimeWafcLow", fx(min(wt), 0L), paste(fs, "e scale, menor time_median do WAFC, n = 1000"))
add("numSimTimeWafcHigh", fx(max(wt), 0L), paste(fs, "e scale, maior time_median do WAFC, n = 1000"))
add("numSimTimeRemlLow", fx(min(gt), 0L), paste(fs, "menor time_median do gam.reml, (3,2)"))
add("numSimTimeRemlHigh", fx(max(gt), 0L), paste(fs, "maior time_median do gam.reml, (3,2)"))
add("numSimTimeRemlMixed", fx(tm("mixed", "gam.reml"), 0L), paste(fs, "gam.reml, mixed 1000"))
add("numSimTimeRemlLarge", fx(tm("scale", "gam.reml"), 0L),
    "results/tables/scale/summary.csv, gam.reml, n = 1000")

## ---- escrita --------------------------------------------------------------------------
numbers_tex <- c(
  "% Gerado por manuscript/k8/numbers/make-numbers.R (E12.3a). Nao editar a mao.",
  unlist(lapply(names(numbers), function(k) {
    c(paste("%", numbers[[k]][["source"]]),
      sprintf("\\newcommand{\\%s}{%s}", k, numbers[[k]][["value"]]))
  })))
if (getOption("numbers.write", TRUE)) {
  writeLines(numbers_tex, file.path(here_numbers, "numbers_8.tex"))
  cat(length(numbers), "macros em", file.path(here_numbers, "numbers_8.tex"), "\n")
}
