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

## ---- §6: Beijing contra o gam.cv (E6.1b) ----------------------------------------------
## O cache da E6.1b (wafc/cache/e61b) nao esta nesta maquina: a fonte e a tabela
## registrada em docs/aplicacao-candidatas.md (linhas da base beijing.heat).
f <- "docs/aplicacao-candidatas.md"
md <- readLines(src(f), encoding = "UTF-8")
i <- one(grep("^\\| beijing\\.heat \\| WAFC `\\+cv1se`", md))
ratio <- function(line) {
  as.numeric(sub(",", ".", trimws(strsplit(line, "|", fixed = TRUE)[[1L]][5L])))
}
r <- c(ratio(md[i]), ratio(md[i + 1L]))
add("numBeijingBehindLow", fx(100 * (min(r) - 1), 1L), paste(f, "razao ao gam.cv, menor"))
add("numBeijingBehindHigh", fx(100 * (max(r) - 1), 1L), paste(f, "razao ao gam.cv, maior"))

## ---- escrita --------------------------------------------------------------------------
numbers_tex <- c(
  "% Gerado por manuscript/k8/numbers/make-numbers.R (E12.3a). Nao editar a mao.",
  unlist(lapply(names(numbers), function(k) {
    c(paste("%", numbers[[k]][["source"]]),
      sprintf("\\newcommand{\\%s}{%s}", k, numbers[[k]][["value"]]))
  })),
  "% D152: o tempo por ajuste, provisorio ate a medicao com a maquina ociosa.",
  "\\newcommand{\\apptime}[1]{[TEMPO]}")
if (getOption("numbers.write", TRUE)) {
  writeLines(numbers_tex, file.path(here_numbers, "numbers_8.tex"))
  cat(length(numbers), "macros e \\apptime em", file.path(here_numbers, "numbers_8.tex"), "\n")
}
