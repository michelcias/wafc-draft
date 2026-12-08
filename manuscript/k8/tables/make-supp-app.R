## E12.2g1: as tabelas e as macros da secao S10 do suplemento da k = 8.
## Fontes:
##   wafc-studies/results/application/tables/{prediction,structure,choices,readings}-<base>.csv
##     (o compendio; bases marylebone.periodic e beijing.heat)
##   results/tables/e112c/{wafc,gam.*}-splitNN.rds   as escolhas dos ajustes de nove blocos (E11.2c)
##   wafc-studies/data/beijing-dongsi.rds        o numero de horas e o periodo
##   docs/desenho-E11.2c.md e o diario           a hora do congelamento do desenho (D163)
## Escreve tab-supp-app-*.tex e supp-app-numbers.tex nesta pasta. O tempo por ajuste nao
## entra (D152). Uso:
##   Rscript manuscript/k8/tables/make-supp-app.R [--check]
## --check confere cada afirmacao qualitativa do texto da S10.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
root <- normalizePath(file.path(here, "..", "..", ".."))
src <- function(...) file.path(root, ...)
app <- function(what, base) {
  utils::read.csv(src("wafc-studies", "results", "application", "tables",
                      sprintf("%s-%s.csv", what, base)),
                  stringsAsFactors = FALSE, check.names = FALSE)
}

labs <- c(wafc.cv1se = "WAFC, $t_{\\rm 1se}$", wafc.cv = "WAFC, $t_{\\min}$",
          gam.reml = "GAM (REML)", gam.gcv = "GAM (GCV)", gam.cv = "GAM (CV)",
          gam.ar1 = "GAM (AR1)", linear = "Constant coefficients")
P <- "marylebone.periodic"
B <- "beijing.heat"

## ---- --merge: as quatro tabelas da Beijing (D166) ---------------------------------------
## wafc, gam.reml, gam.gcv e linear: as tabelas da rodada de outubro do compendio, no git
## (choices, prediction e readings em 67379fb; structure em 512fbac, a ultima versao).
## gam.cv: as unidades que o compendio ajusta com o config atual. As colunas e a tabela de
## predicao saem das funcoes do proprio compendio. Roda de dentro do wafc-studies/ (renv):
##   Rscript ../manuscript/k8/tables/make-supp-app.R --merge
if ("--merge" %in% commandArgs(trailingOnly = TRUE)) {
  stopifnot(file.exists(file.path("scripts", "00_setup.R")))
  source(file.path("scripts", "00_setup.R"))
  cfg <- application_config(file.path("config", "application.yaml"),
                            file.path("config", "study.yaml"))
  out <- file.path("results", "application")
  old <- function(what, commit = "67379fb") {
    txt <- system2("git", c("show", sprintf("%s:results/tables/%s-%s.csv", commit, what, B)),
                   stdout = TRUE)
    stopifnot(length(txt) > 1L)
    utils::read.csv(text = txt, stringsAsFactors = FALSE, check.names = FALSE)
  }
  all <- collect_application(cfg, out, B)
  cv <- list(rows = Filter(function(r) r[["label"]] == "gam.cv", all[["rows"]]),
             grid = all[["grid"]])
  stopifnot(length(cv[["rows"]]) == 21L,
            !any(vapply(cv[["rows"]], function(r) !is.null(r[["row"]][["error"]]), NA)))
  rp <- application_for(cfg, B)[["report"]]
  data <- application_data(cfg, B)
  drawn <- drawn_grid(cv, data, rp[["figure"]])

  ch0 <- old("choices")
  ch1 <- application_choices(cv)
  ch0[setdiff(names(ch1), names(ch0))] <- NA
  ch <- rbind(ch0[names(ch1)], ch1)
  ch <- ch[order(ch[["label"]], ch[["split"]]), ]
  ## as unidades dos outros metodos ajustadas hoje reproduzem outubro
  for (r in Filter(function(r) r[["label"]] != "gam.cv", all[["rows"]])) {
    o <- ch0[ch0[["label"]] == r[["label"]] & ch0[["split"]] == r[["split"]], ]
    d <- abs(r[["row"]][["rmse"]] - o[["rmse"]])
    stopifnot(nrow(o) == 1L, d < 1e-8, o[["ntrain"]] == r[["sizes"]][["ntrain"]])
    cat(sprintf("hoje = outubro: split %d %-9s |dRMSE| = %.1e\n", r[["split"]], r[["label"]], d))
  }

  ## os tamanhos (e o sd_test) de cada particao vem das unidades do gam.cv, as mesmas linhas
  sizes <- stats::setNames(lapply(cv[["rows"]], `[[`, "sizes"),
                           vapply(cv[["rows"]], function(r) as.character(r[["split"]]), ""))
  as_col <- function(d) list(rows = lapply(seq_len(nrow(d)), function(i) {
    s <- sizes[[as.character(d[["split"]][i])]]
    stopifnot(s[["ntrain"]] == d[["ntrain"]][i], s[["ntest"]] == d[["ntest"]][i])
    list(split = d[["split"]][i], label = d[["label"]][i],
         row = list(rmse = d[["rmse"]][i]), sizes = s)
  }))
  pr0 <- old("prediction")
  again <- application_prediction(as_col(ch0), pr0[["label"]], c("gam.reml", "gam.gcv"))
  stopifnot(isTRUE(all.equal(again, pr0, tolerance = 1e-10, check.attributes = FALSE)))
  cat("a predicao de outubro se reproduz das escolhas e dos tamanhos de hoje\n")
  labels <- c("wafc.cv1se", "wafc.cv", "gam.reml", "gam.gcv", "gam.cv", "linear")
  pr <- application_prediction(as_col(ch), labels, unlist(rp[["splines"]]))

  st0 <- old("structure", "512fbac")
  st1 <- application_structure(cv, "gam.cv", data, drawn)
  stopifnot(identical(st0[["x"]], st1[["x"]]), identical(st0[["u"]], st1[["u"]]))
  st <- cbind(st0, st1[setdiff(names(st1), c("x", "u"))])
  re <- rbind(old("readings"),
              application_readings(cv, "gam.cv", data, rp[["readings"]][[B]], drawn))
  tdir <- file.path(out, "tables")
  for (x in list(list(pr, "prediction"), list(st, "structure"), list(ch, "choices"),
                 list(re, "readings"))) {
    utils::write.csv(x[[1L]], file.path(tdir, sprintf("%s-%s.csv", x[[2L]], B)),
                     row.names = FALSE)
  }
  print(format(pr[c("label", "rmse", "se", "ratio_best_spline", "diff", "diff_se_nb", "wins")],
               digits = 4), row.names = FALSE)
  quit(status = 0L)
}

neg <- function(s) sub("^-", "$-$", s)
sg <- function(x, d = 3L) neg(formatC(signif(x, d), digits = d, format = "fg", flag = "#"))
trimdot <- function(s) sub("\\.$", "", s)
num <- function(x, d = 3L) trimdot(sg(x, d))
fx <- function(x, d) neg(sprintf("%.*f", d, x))

wrap <- function(file, source, caption, label, spec, head, body) {
  writeLines(c(
    "% Gerado por manuscript/k8/tables/make-supp-app.R. Nao editar a mao.",
    paste("% Fonte:", source),
    "\\begin{table}[tp]",
    paste0("\\caption{", caption, "}"),
    paste0("\\label{", label, "}\\centering"),
    ## espaco simples e colunas juntas: em espaco duplo as tabelas passam da pagina
    "\\renewcommand{\\baselinestretch}{1}\\footnotesize\\setlength{\\tabcolsep}{4pt}",
    paste0("\\begin{tabular}{", spec, "}\\hline"),
    head, body,
    "\\hline\\end{tabular}\\end{table}"), file.path(here, file))
}

## ---- predicao --------------------------------------------------------------------------
pred_table <- function(base, file, digits, caption, label) {
  d <- app("prediction", base)
  stopifnot(all(d[["partitions"]] == 20L), all(d[["label"]] %in% names(labs)))
  ref <- unique(d[["versus"]])
  body <- vapply(seq_len(nrow(d)), function(i) {
    r <- d[i, ]
    isref <- r[["label"]] == ref
    sprintf("%s & %s (%s) & %.3f & %s & %s & %.2f \\\\", labs[[r[["label"]]]],
            fx(r[["rmse"]], digits), fx(r[["se"]] * r[["nb_factor"]], digits),
            r[["ratio_best_spline"]],
            if (isref) "--" else sprintf("%s (%s)", fx(r[["diff"]], digits),
                                         fx(r[["diff_se_nb"]], digits)),
            if (isref) "--" else sprintf("%.0f", 20 * r[["wins"]]),
            r[["r2"]])
  }, "")
  wrap(file, sprintf("results/application/tables/prediction-%s.csv", base),
       sprintf(caption, labs[[ref]]), label, "lccccc",
       "Method & RMSE & Ratio & Difference & Wins & $R^2$ \\\\ \\hline", body)
}
pred_caption <- function(what) {
  paste0(what, ", the held-out weeks over 20 partitions: root mean squared error ",
         "(RMSE), mean and standard error corrected as in \\citet{Nadeau-Bengio-2003}; ",
         "mean ratio to the best spline of each partition; paired difference to %s, ",
         "the spline with the smallest mean RMSE, with the corrected standard error; ",
         "partitions in which the method is below it; and $R^2$ on the held-out weeks.")
}

## ---- estrutura -------------------------------------------------------------------------
struct_table <- function(base, file, caption, label) {
  d <- app("structure", base)
  w <- intersect(c("wafc.cv1se", "wafc.cv"), names(labs))
  sp <- intersect(c("gam.reml", "gam.gcv", "gam.cv"),
                  sub("^range_", "", grep("^range_", names(d), value = TRUE)))
  body <- vapply(seq_len(nrow(d)), function(i) {
    r <- d[i, ]
    wc <- vapply(w, function(m) {
      k <- as.integer(round(20 * r[[paste0("kept_", m)]]))
      v <- r[[paste0("range_", m)]]
      sprintf("%d (%s)", k, if (!isTRUE(as.logical(r[[paste0("full_", m)]]))) "0" else num(v))
    }, "")
    sc <- vapply(sp, function(m) num(r[[paste0("range_", m)]]), "")
    paste0("\\texttt{", r[["x"]], ":", r[["u"]], "} & ",
           paste(c(wc, sc), collapse = " & "), " \\\\")
  }, "")
  wrap(file, sprintf("results/application/tables/structure-%s.csv", base),
       caption, label, paste0("l", strrep("c", length(w) + length(sp))),
       paste0("Block & ", paste(labs[c(w, sp)], collapse = " & "), " \\\\ \\hline"),
       body)
}

## ---- escolhas --------------------------------------------------------------------------
range_med <- function(x, f) {
  sprintf("%s (%s to %s)", f(stats::median(x)), f(min(x)), f(max(x)))
}
kfmt <- function(k) paste0("(", gsub(",", ", ", k), ")")
tuning_rows <- function(ch) {
  g <- function(m) ch[ch[["label"]] == m, ]
  line <- function(name, m, col, f, indent = TRUE) {
    r <- g(m)
    w <- r[r[["split"]] == 0L, col]
    p <- r[r[["split"]] > 0L, col]
    stopifnot(length(w) == 1L, length(p) == 20L, !anyNA(c(w, p)))
    sprintf("%s%s & %s & %s \\\\", if (indent) "\\quad " else "", name, f(w), range_med(p, f))
  }
  kline <- function(m) {
    r <- g(m)
    w <- r[["k"]][r[["split"]] == 0L]
    t <- sort(table(r[["k"]][r[["split"]] > 0L]), decreasing = TRUE)
    stopifnot(length(w) == 1L, sum(t) == 20L)
    sprintf("\\quad $k$ & %s & %s \\\\", kfmt(w),
            paste(sprintf("%s in %d", kfmt(names(t)), as.integer(t)), collapse = ", "))
  }
  i0 <- function(x) sprintf("%.0f", x)
  out <- c(line("$J$", "wafc.cv1se", "J", i0, FALSE),
           line("$\\pen \\times 10^{3}$", "wafc.cv1se", "lambda",
                function(x) num(1000 * x), FALSE))
  for (m in c("wafc.cv1se", "wafc.cv")) {
    out <- c(out, sprintf("\\multicolumn{3}{l}{%s} \\\\", labs[[m]]),
             line("Threshold (\\%)", m, "t_frac", function(x) num(100 * x, 2L)),
             line("Nonzero coefficients", m, "nzero", i0))
  }
  for (m in intersect(c("gam.reml", "gam.gcv", "gam.cv", "gam.ar1"), ch[["label"]])) {
    out <- c(out, sprintf("\\multicolumn{3}{l}{%s} \\\\", labs[[m]]), kline(m))
    has <- function(n) !is.null(g(m)[[n]]) && !anyNA(g(m)[[n]])
    if (has("kcheck_n_low")) out <- c(out, line("Smooths flagged", m, "kcheck_n_low", i0))
    if (has("rho")) out <- c(out, line("$\\rho$ of the AR(1) errors", m, "rho",
                                                   function(x) fx(x, 2L)))
  }
  out
}
tuning_table <- function(ch, file, source, caption, label) {
  wrap(file, source, caption, label, "lcc",
       " & Whole sample & Partitions \\\\ \\hline", tuning_rows(ch))
}
tuning_caption <- function(what) {
  paste0(what, ", tuning choices on the whole sample and over the 20 partitions ",
         "(median and range, or, for $k$, the partitions with each value): $J$ and ",
         "$\\pen$ of the WAFC, which the two thresholds share; the threshold in percent ",
         "of the largest block norm and the nonzero coefficients after it; the basis ",
         "dimension $k$ of each spline, one per modulator; the smooths flagged by ",
         "\\texttt{k.check} of \\texttt{mgcv}, when it applies.")
}

## as escolhas dos nove blocos, no mesmo formato das do compendio
nine_choices <- function() {
  cache <- src("results", "tables", "e112c")
  one <- function(method, s) {
    x <- readRDS(file.path(cache, sprintf("%s-split%02d.rds", method, s)))
    do.call(rbind, lapply(names(x[["rows"]]), function(lab) {
      r <- x[["rows"]][[lab]]
      val <- function(n) if (is.null(r[[n]])) NA else r[[n]]
      data.frame(split = s, label = lab, J = val("J")[1L], lambda = val("lambda")[1L],
                 t_frac = val("t_frac")[1L], nzero = val("nzero")[1L],
                 k = if (is.null(r[["k"]])) NA_character_ else paste(r[["k"]], collapse = ","),
                 kcheck_n_low = val("kcheck_n_low")[1L], rho = val("rho")[1L])
    }))
  }
  do.call(rbind, lapply(c("wafc", "gam.reml", "gam.gcv", "gam.cv", "gam.ar1"), function(m)
    do.call(rbind, lapply(0:20, function(s) one(m, s)))))
}

tuning_table(nine_choices(), "tab-supp-app-nine-tuning.tex", "results/tables/e112c/*-splitNN.rds",
             tuning_caption("Marylebone Road, nine blocks"), "tab:supp-app-nine-tuning")

pred_table(P, "tab-supp-app-four-pred.tex", 2L,
           pred_caption("Marylebone Road, four blocks (ppb)"), "tab:supp-app-four-pred")
struct_table(P, "tab-supp-app-four-struct.tex",
  paste0("Marylebone Road, four blocks: for the WAFC, the partitions, of 20, in which ",
         "each block is kept and, in parentheses, the range of the component in the ",
         "fit to the whole sample, zero when that fit sets the block to zero; for the ",
         "splines, which keep every block, the range. In ppb for the background ",
         "(\\texttt{one}) and in percent of NOx for the slope (\\texttt{nox})."),
  "tab:supp-app-four-struct")
tuning_table(app("choices", P), "tab-supp-app-four-tuning.tex",
             sprintf("results/application/tables/choices-%s.csv", P),
             tuning_caption("Marylebone Road, four blocks"), "tab:supp-app-four-tuning")

pred_table(B, "tab-supp-app-beijing-pred.tex", 3L,
           pred_caption("Dongsi, logarithm of PM2.5"), "tab:supp-app-beijing-pred")
struct_table(B, "tab-supp-app-beijing-struct.tex",
  paste0("Dongsi: for the WAFC, the partitions, of 20, in which each block is kept ",
         "and, in parentheses, the range of the component in the fit to the whole ",
         "sample, zero when that fit sets the block to zero; for the splines, which ",
         "keep every block, the range. In the logarithm of PM2.5, per unit of the ",
         "covariate for the coefficients of wind speed (\\texttt{wind}, m/s), ",
         "temperature (\\texttt{temp}, $^{\\circ}$C) and pressure (\\texttt{pres}, hPa)."),
  "tab:supp-app-beijing-struct")
tuning_table(app("choices", B), "tab-supp-app-beijing-tuning.tex",
             sprintf("results/application/tables/choices-%s.csv", B),
             tuning_caption("Dongsi"), "tab:supp-app-beijing-tuning")

## ---- Beijing: o contraste da estacao de aquecimento ------------------------------------
rd <- app("readings", B)
coefs <- c(wind = "Wind speed", temp = "Temperature", pres = "Pressure")
seas <- function(m, l) {
  r <- rd[rd[["label"]] == m & rd[["quantity"]] == paste0("season_contrast_", l), ]
  stopifnot(nrow(r) == 1L)
  r
}
mset <- intersect(c("wafc.cv1se", "wafc.cv", "gam.reml", "gam.cv"), rd[["label"]])
stopifnot(all(c("min", "max") %in% names(rd)))
body <- vapply(mset, function(m) {
  paste0(labs[[m]], " & ", paste(vapply(names(coefs), function(l) {
    r <- seas(m, l)
    sprintf("%s (%s to %s)", num(r[["full"]], 2L), num(r[["min"]], 2L), num(r[["max"]], 2L))
  }, ""), collapse = " & "), " \\\\")
}, "")
wrap("tab-supp-app-beijing-season.tex",
     sprintf("results/application/tables/readings-%s.csv", B),
     paste0("Dongsi: mean of the component along the day of the year inside the ",
            "nominal heating season minus its mean outside it, for the fit to the ",
            "whole sample and, in parentheses, its range over the 20 partitions."),
     "tab:supp-app-beijing-season", "lccc",
     paste0("Method & ", paste(coefs, collapse = " & "), " \\\\ \\hline"), body)

## ---- macros do texto -------------------------------------------------------------------
bj <- readRDS(src("wafc-studies", "data", "beijing-dongsi.rds"))
month <- c("January", "February", "March", "April", "May", "June", "July", "August",
           "September", "October", "November", "December")
day <- function(d) {
  x <- as.integer(strsplit(format(as.Date(d)), "-")[[1L]])
  sprintf("%d %s %d", x[3L], month[x[2L]], x[1L])
}
grab <- function(file, re) {
  l <- grep(re, readLines(src(file), encoding = "UTF-8"), value = TRUE)
  stopifnot(length(l) >= 1L)
  regmatches(l[1L], regexec(re, l[1L]))[[1L]][-1L]
}
fz <- grab("docs/desenho-E11.2c.md", "^Congelado em (\\d{4}-\\d{2}-\\d{2}) às (\\d{2}:\\d{2})")
fix <- grab("docs/desenho-E11.2c.md", "\\[Corrigido às (\\d{2}:\\d{2})")
first <- grab("docs/estado/diario-2026-12.md", "primeiro ajuste às (\\d{2}:\\d{2})")

pb <- app("prediction", B)
row <- function(m) pb[pb[["label"]] == m, ]
macros <- c(
  sappPM = "PM$_{2.5}$",
  sappFreezeDate = day(fz[1L]), sappFreezeTime = fz[2L], sappWordingTime = fix[1L],
  sappFirstFitTime = first[1L],
  sappBeijingHours = format(nrow(bj), big.mark = ",", trim = TRUE),
  sappBeijingStart = day(min(bj[["date"]])), sappBeijingEnd = day(max(bj[["date"]])))
if ("gam.cv" %in% pb[["label"]]) {
  r <- sort(c(row("wafc.cv1se")[["ratio_best_spline"]], row("wafc.cv")[["ratio_best_spline"]]))
  macros <- c(macros,
    sappBeijingBehindLow = sprintf("%.1f", 100 * (r[1L] - 1)),
    sappBeijingBehindHigh = sprintf("%.1f", 100 * (r[2L] - 1)),
    sappBeijingCvGain = sprintf("%.0f",
      100 * (1 - row("gam.cv")[["rmse"]] / row("gam.reml")[["rmse"]])))
}
writeLines(c("% Gerado por manuscript/k8/tables/make-supp-app.R. Nao editar a mao.",
             sprintf("\\newcommand{\\%s}{%s}", names(macros), macros)),
           file.path(here, "supp-app-numbers.tex"))
cat("escritas", length(list.files(here, "^tab-supp-app-")), "tabelas e",
    length(macros), "macros em", here, "\n")

## ---- conferencia das afirmacoes do texto da S10 -----------------------------------------
if ("--check" %in% commandArgs(trailingOnly = TRUE)) {
  ok <- function(what, cond, val = "") {
    if (!isTRUE(cond)) stop("FALHOU: ", what, " ", val)
    cat(sprintf("ok  %-62s %s\n", what, val))
  }
  ch <- app("choices", B)
  sp <- app("structure", B)
  ## S10, nove blocos
  nc <- nine_choices()
  q <- function(m) nc[nc[["label"]] == m, ]
  ok("nove blocos: J do WAFC entre 2 e 3", all(q("wafc.cv")[["J"]] %in% 2:3))
  ok("nove blocos: REML e GCV no topo em todo ajuste",
     all(c(q("gam.reml")[["k"]], q("gam.gcv")[["k"]]) == "80,23,80"))
  ok("nove blocos: o gam.cv em 5 ou 10", all(q("gam.cv")[["k"]] %in% c("5,5,5", "10,10,10")),
     paste(unique(q("gam.cv")[["k"]]), collapse = " | "))
  ## S10, quatro blocos
  pf <- app("prediction", P)
  g <- function(m) pf[pf[["label"]] == m, ]
  best <- unique(pf[["versus"]])
  ok("quatro blocos: WAFC t_min a menos de um erro-padrao do melhor spline",
     abs(g("wafc.cv")[["diff"]]) < g("wafc.cv")[["diff_se_nb"]], best)
  ok("quatro blocos: t1se e AR1 atras dos outros splines",
     min(g("wafc.cv1se")[["rmse"]], g("gam.ar1")[["rmse"]]) >
       max(g("gam.reml")[["rmse"]], g("gam.gcv")[["rmse"]], g("gam.cv")[["rmse"]]))
  sf <- app("structure", P)
  nw <- sf[sf[["x"]] == "nox" & sf[["u"]] == "wd", ]
  nh <- sf[sf[["x"]] == "nox" & sf[["u"]] == "hr", ]
  ok("quatro blocos: t1se zera nox:wd na amostra inteira e em toda particao",
     nw[["kept_wafc.cv1se"]] == 0 && !nw[["full_wafc.cv1se"]])
  ok("quatro blocos: t1se mantem nox:hr so em parte", nh[["kept_wafc.cv1se"]] > 0 &&
       nh[["kept_wafc.cv1se"]] < 1, sprintf("%.0f de 20", 20 * nh[["kept_wafc.cv1se"]]))
  ok("quatro blocos: t_min mantem os dois na amostra inteira",
     nw[["full_wafc.cv"]] && nh[["full_wafc.cv"]])
  ## S10, Beijing
  ok("gam.cv e o spline de menor RMSE medio na Beijing",
     identical(unique(pb[["versus"]]), "gam.cv"))
  ok("WAFC abaixo do gam.cv em uma so particao (duas regras)",
     all(round(20 * pb[["wins"]][pb[["label"]] %in% c("wafc.cv1se", "wafc.cv")]) == 1))
  ok("WAFC a frente do gam.reml e do gam.gcv no RMSE medio",
     row("wafc.cv1se")[["rmse"]] < min(row("gam.reml")[["rmse"]], row("gam.gcv")[["rmse"]]))
  part <- function(m) ch[ch[["label"]] == m & ch[["split"]] > 0L, ]
  top <- function(m) all(grepl("^80,", part(m)[["k"]]))
  ok("REML e GCV escolhem k = 80 nas 20 particoes", top("gam.reml") && top("gam.gcv"))
  ok("o gam.cv nunca escolhe o topo", !any(grepl("80", ch[["k"]][ch[["label"]] == "gam.cv"])),
     paste(names(table(part("gam.cv")[["k"]])), table(part("gam.cv")[["k"]]), collapse = " | "))
  ok("todos os blocos mantidos na amostra inteira (duas regras)",
     all(as.logical(c(sp[["full_wafc.cv1se"]], sp[["full_wafc.cv"]]))))
  ok("t1se: so os blocos de pressao saem, em poucas particoes",
     all(sp[["kept_wafc.cv1se"]][sp[["x"]] != "pres"] == 1) &&
       all(sp[["kept_wafc.cv1se"]] >= 0.9),
     paste(sprintf("%s:%s %.0f", sp[["x"]], sp[["u"]], 20 * sp[["kept_wafc.cv1se"]]),
           collapse = " "))
  s <- rd[grepl("^season_contrast_(wind|temp|pres)$", rd[["quantity"]]) & rd[["label"]] %in% mset, ]
  ok("contraste da estacao negativo na amostra inteira", all(s[["full"]] < 0))
  ok("contraste negativo em toda particao, salvo um zero da pressao no t1se",
     all(s[["max"]][!(s[["quantity"]] == "season_contrast_pres" &
                        grepl("^wafc", s[["label"]]))] < 0) && all(s[["max"]] <= 0))
}
