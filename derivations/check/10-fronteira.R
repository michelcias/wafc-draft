# E9.2a. Conferência numérica da ordem do viés na fronteira para os dois
# remédios do G2: a base do intervalo (boundary = "interval", a base de
# Cohen, Daubechies e Vial do WaveBased 2.10-1, com as colunas de escala
# rotacionadas de 07-rota-intervalo.tex, eq. (bloco)) e o termo polinomial
# não penalizado por bloco (poly = d, com a base periódica). Roda com o
# 2.10-1 na frente do .libPaths(); imprime a tabela e as inclinações e
# termina com OK ou falha com stop().
#
# O viés é o da peneira, sem ruído: para cada n, U ~ Unif(0, 1), y = g(U)
# com g suave e não periódica, e o ajuste é o de mínimos quadrados em todas
# as colunas do desenho de wafc_design() (o nível X_1 = 1 e o bloco inteiro,
# nada penalizado), no nível J_n = log2(n) - 4. O erro é lido numa grade fina
# de [0, 1]: o quadrado médio em toda a grade e na faixa de fronteira
# [0, 2^-J) U (1 - 2^-J, 1], que é onde a emenda 0 = 1 da base periódica
# age.
#
# O que a teoria prevê (07-rota-intervalo.tex):
#   periódica  g(1) != g(0): a extensão periódica salta na emenda, r = 0, e
#              o Lema (ordem) dá s' = r + 1/2 = 1/2: erro^2 ~ 2^(-J);
#   poly = d   o termo polinomial tira os saltos das derivadas de ordem
#              0, ..., d - 1 da extensão periódica (P_1 tira o de valor; P_2,
#              periódica em valor, o da primeira derivada; e assim por
#              diante), r = d, s' = d + 1/2: erro^2 ~ 2^(-J (2 d + 1));
#   intervalo  não há emenda (Proposição (rota do intervalo) (ii), sem o
#              termo 2^(-J)); g analítica, s' = N = L/2 = 4 (a queda por
#              nível do fim do Lema (ordem)): erro^2 ~ 2^(-8 J), até o piso
#              do ponto flutuante (erro^2 ~ 1e-20, atingido em J = 9).
# A inclinação medida é a de log2(erro^2) contra J, por mínimos quadrados
# nos pontos acima do piso (erro^2 > 1e-18). Na faixa de fronteira a
# inclinação é uma unidade menor, porque a faixa tem largura 2^-J e o erro
# se concentra nela; na periódica o erro quadrático médio da faixa não cai
# (o salto da emenda não sai com J, como num fenômeno de Gibbs).

local({
  cand <- c("wafc/R/load.R", "../../wafc/R/load.R")
  hit <- cand[file.exists(cand)]
  if (length(hit) == 0L) stop("rode da raiz do wafc-draft")
  source(hit[1L])
})
if (packageVersion("WaveBased") < "2.10.0") {
  stop("boundary = \"interval\" precisa do WaveBased 2.10-1 (biblioteca ",
       "wafc/cache/e92j/lib na frente do .libPaths()).")
}
cat("WaveBased", as.character(packageVersion("WaveBased")), "\n")

## g analítica, monótona, com g(0) != g(1) e g'(0) != g'(1): a "expo" da
## célula trend, exp(2 u) antes de centrar e normalizar.
g <- wafc_component("expo")
grid <- (seq_len(2^15) - 0.5) / 2^15

fit_err <- function(n, J, boundary, poly) {
  set.seed(1000 + n)
  u <- matrix(runif(n), ncol = 1L)
  ## os extremos 0 e 1 entram na amostra, para que o reescalonamento seja a
  ## identidade e a grade fina seja lida no mesmo [0, 1]
  u[1:2, 1] <- c(0, 1)
  x <- matrix(1, n, 1L)
  d <- wafc_design(x, u, J = J, boundary = boundary, poly = poly,
                   use.table = "never", sparse = "never", cap.J = FALSE)
  Z <- as.matrix(d$Z)
  b <- qr.coef(qr(Z), g(u[, 1]))
  b[is.na(b)] <- 0
  dg <- wafc_design(matrix(1, length(grid), 1L), matrix(grid, ncol = 1L),
                    spec = d)
  e <- as.numeric(as.matrix(dg$Z) %*% b) - g(grid)
  strip <- grid < 2^-J | grid > 1 - 2^-J
  c(all = mean(e^2), strip = mean(e[strip]^2), interior = mean(e[!strip]^2))
}

J <- 5:9
n <- 2^(J + 4)
arms <- list(periodic = list(boundary = "periodic", poly = 0L, slope = -1),
             poly1 = list(boundary = "periodic", poly = 1L, slope = -3),
             poly2 = list(boundary = "periodic", poly = 2L, slope = -5),
             interval = list(boundary = "interval", poly = 0L, slope = -8))
tab <- NULL
for (a in names(arms)) {
  for (i in seq_along(J)) {
    v <- fit_err(n[i], J[i], arms[[a]]$boundary, arms[[a]]$poly)
    tab <- rbind(tab, data.frame(arm = a, n = n[i], J = J[i],
                                 mse = v[["all"]], mse.strip = v[["strip"]],
                                 mse.interior = v[["interior"]]))
  }
}
fmt <- tab
for (k in c("mse", "mse.strip", "mse.interior")) {
  fmt[[k]] <- formatC(tab[[k]], format = "e", digits = 2)
}
print(fmt, row.names = FALSE)

slope <- function(d, col) {
  ok <- d[[col]] > 1e-18
  if (sum(ok) < 2L) return(NA_real_)
  unname(coef(lm(log2(d[[col]][ok]) ~ d$J[ok]))[2L])
}
res <- do.call(rbind, lapply(names(arms), function(a) {
  d <- tab[tab$arm == a, ]
  data.frame(arm = a, theory = arms[[a]]$slope,
             slope.all = round(slope(d, "mse"), 2),
             slope.strip = round(slope(d, "mse.strip"), 2),
             points = sum(d$mse > 1e-18))
}))
cat("\nInclinação de log2(erro^2) em J (teoria: -2 s', com s' do comentário):\n")
print(res, row.names = FALSE)

dir.create(file.path("wafc", "cache", "e92a"), showWarnings = FALSE,
           recursive = TRUE)
write.csv(tab, file.path("wafc", "cache", "e92a", "10-fronteira.csv"),
          row.names = FALSE)

## Critério: a ordem medida a menos de 0,5 da teórica na periódica e nos
## dois poly; na base do intervalo, a queda é pelo menos a do poly = 2 (o
## piso do ponto flutuante encurta a reta a quatro pontos).
chk <- with(res, c(abs(slope.all[arm == "periodic"] - (-1)) < 0.5,
                   abs(slope.all[arm == "poly1"] - (-3)) < 0.5,
                   abs(slope.all[arm == "poly2"] - (-5)) < 0.5,
                   slope.all[arm == "interval"] < -5))
if (!all(chk)) {
  stop("ordem medida fora da teórica em: ",
       paste(res$arm[!chk], collapse = ", "))
}
cat("\nOK: ordens do viés conferidas (periódica, poly 1, poly 2, intervalo).\n")
