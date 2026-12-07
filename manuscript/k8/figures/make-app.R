## E12.2d (2026-12-07): a Figura 2 da k = 8, os componentes do modelo de nove blocos (D149, D153).
## Le as unidades da E11.2c em wafc/cache/e112c/ (wafc-splitNN.rds e gam.cv-split00.rds: os
## componentes ja avaliados na grade de 256 pontos que o script 21 grava) e escreve fig-app.pdf
## nesta pasta, com o tamanho da Figure 2 da k = 7 (518 x 403 pt), na largura do texto.
## Paineis: linhas = coeficiente (one, nox, ws), colunas = moduladora (wd, hr, doy).
##   linha cheia: WAFC com t_1se na amostra inteira; tracejada: WAFC com t_min na amostra inteira;
##   pontilhada: o spline com k por validacao cruzada (gam.cv) na amostra inteira, sem limiar;
##   faixa: o intervalo do WAFC com t_1se nas 20 particoes (zero onde o bloco foi zerado).
## Uso: Rscript manuscript/k8/figures/make-app.R
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
root <- normalizePath(file.path(here, "..", "..", ".."))
cache <- file.path(root, "wafc", "cache", "e112c")
unit <- function(m, s) readRDS(file.path(cache, sprintf("%s-split%02d.rds", m, s)))

w <- lapply(0:20, function(s) unit("wafc", s))
g0 <- unit("gam.cv", 0L)
grid <- w[[1L]][["grid"]]
## a grade e a do contexto do 21 (ctx[["grid"]]), comum a todos os metodos; so a unidade do
## WAFC a grava (21-app-many.R:170), e a do GAM tem o mesmo numero de pontos
stopifnot(all(vapply(w, function(z) isTRUE(all.equal(z[["grid"]], grid)), TRUE)),
          length(g0[["rows"]][["gam.cv"]][["components"]][["one", "wd"]]) == nrow(grid))
L <- c("one", "nox", "ws")
M <- c("wd", "hr", "doy")
comp <- function(z, row, l, m) z[["rows"]][[row]][["components"]][[l, m]]

## a escala natural de cada moduladora (o desenho: wd/360; (hora + 0,5)/24; dia do ano)
xs <- list(wd = 360 * grid[, "wd"], hr = 24 * grid[, "hr"], doy = 365 * grid[, "doy"] + 1)
xlab <- c(wd = "wind direction (degrees)", hr = "hour (GMT)", doy = "day of the year")
xat <- list(wd = c(0, 90, 180, 270, 360), hr = c(0, 6, 12, 18, 24),
            doy = c(1, 91, 182, 274, 366))
ylab <- c(one = "background (ppb)", nox = "slope on NOx (%)", ws = "wind (ppb per m/s)")

out <- file.path(here, "fig-app.pdf")
grDevices::pdf(out, width = 518 / 72, height = 403 / 72, pointsize = 9)
op <- graphics::par(mfrow = c(3L, 3L), mar = c(3.1, 3.6, 0.6, 0.4), mgp = c(2.0, 0.6, 0),
                    oma = c(1.6, 0, 0, 0), las = 1, tcl = -0.3)
for (l in L) {
  ## mesma escala vertical ao longo da linha (um coeficiente), para comparar as moduladoras
  band <- lapply(M, function(m) {
    v <- vapply(w[2:21], function(z) comp(z, "wafc.cv1se", l, m), numeric(nrow(grid)))
    cbind(lo = apply(v, 1L, min), hi = apply(v, 1L, max))
  })
  names(band) <- M
  yr <- range(unlist(band),
              unlist(lapply(M, function(m) c(comp(w[[1L]], "wafc.cv1se", l, m),
                                               comp(w[[1L]], "wafc.cv", l, m),
                                               comp(g0, "gam.cv", l, m)))))
  for (m in M) {
    x <- xs[[m]]
    graphics::plot(range(x), yr, type = "n", xaxt = "n", xlab = if (l == "ws") xlab[[m]] else "",
                   ylab = if (m == "wd") ylab[[l]] else "")
    graphics::axis(1L, at = xat[[m]])
    graphics::polygon(c(x, rev(x)), c(band[[m]][, "lo"], rev(band[[m]][, "hi"])),
                      col = "grey85", border = NA)
    graphics::abline(h = 0, col = "grey60", lwd = 0.5)
    graphics::lines(x, comp(g0, "gam.cv", l, m), lty = 3, lwd = 1.2)
    graphics::lines(x, comp(w[[1L]], "wafc.cv", l, m), lty = 2, lwd = 1)
    graphics::lines(x, comp(w[[1L]], "wafc.cv1se", l, m), lty = 1, lwd = 1.3)
    graphics::mtext(sprintf("%s:%s", l, m), side = 3, line = -1.1, adj = 0.03, cex = 0.8,
                    family = "mono")
  }
}
graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
graphics::plot(0, 0, type = "n", bty = "n", xaxt = "n", yaxt = "n")
graphics::legend("bottom", horiz = TRUE, bty = "n", cex = 0.95,
                 legend = c("WAFC, threshold 1se", "WAFC, threshold min",
                            "GAM (CV), no threshold", "WAFC 1se, range over 20 partitions"),
                 lty = c(1, 2, 3, NA), lwd = c(1.3, 1, 1.2, NA), pch = c(NA, NA, NA, 15),
                 col = c("black", "black", "black", "grey85"), pt.cex = 1.8)
graphics::par(op)
invisible(grDevices::dev.off())
cat("escrita:", out, "\n")
