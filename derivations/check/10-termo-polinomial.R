# E11.1c. Conferência numérica de 10-termo-polinomial.tex (E11.1b): P1 e P2
# do seu §"Conferência numérica". Roda da raiz do wafc-draft, sem rede e
# sem o WaveBased; o filtro é o Daublet 8 (Daubechies de fase extrema,
# N = 4, L = 8; D15), tirado do wavethresh. Termina com OK ou stop().
#
# P1  Lambda_r nos inteiros e K_r = sum_{tau=1}^{L-2} Lambda_r(tau)^2,
#     r = 0..3 (Lema 19(ii): K_r > 0). phi nos pontos diádicos de passo
#     2^-R é exata (autovetor nos inteiros, depois a equação de dois
#     escalões); Lambda_r é a regra do trapézio nessa grade, e o erro se lê
#     contra R - 1 e nos tau <= 0, onde Lambda_r é um momento nulo. Imprime
#     também a Gram Gamma dos vetores da emenda v~_a, nu_{d_P} e kappa_{d_P}.
# P2  muP_J e lambda_min(G_{J,d_P}) contra J, d_P = 1, 2 (Proposição 9(iii) e
#     (iv)), com uma conta que não usa o Lema 19: os coeficientes de escala
#     no nível fino K são amostras de P_k periodizado no centroide de
#     phi_{Kk}, e a DWT periodizada dá os de wavelet dos níveis j < K. A
#     matriz M (d_P x N_J) sai dos níveis j < J; muP_J = lambda_min(I - M M')
#     (a), e de novo pelos níveis J..K-1, ||Q_J rho||^2 (b); lambda_min(G)
#     é o autovalor da matriz (d + N_J) inteira; (a) perde por cancelamento
#     abaixo de 5e-5, e a inclinação e o previsto se leem em (b).
#     Previsto: inclinações -1 e -3 de log2 muP_J; lambda_min(G)/muP_J perto
#     de 1/2; e, para 2^J > L - 1, muP_J igual ao valor que o Lema 19(i) dá
#     com o Gamma de P1. Roda em cerca de 15 s.
#     Informativo (proposta da auditoria): lambda_min da Gram normalizada
#     das colunas Q_J P_k, que não deve depender de J.

local({
  if (!file.exists("wafc/R/design.R")) stop("rode da raiz do wafc-draft")
})
if (!requireNamespace("wavethresh", quietly = TRUE)) {
  stop("precisa do pacote wavethresh (só para o filtro).")
}
## os polinômios de Legendre do código (wafc/R/design.R), avaliados por
## eles mesmos: só a função, sem carregar o resto de wafc/R
local({
  ex <- parse("wafc/R/design.R")
  hit <- Filter(function(e) is.call(e) && identical(e[[1L]], as.name("<-")) &&
                  identical(e[[2L]], as.name("wafc_legendre")), as.list(ex))
  if (length(hit) != 1L) stop("wafc_legendre não encontrada em design.R")
  eval(hit[[1L]], envir = globalenv())
})

t0 <- Sys.time()
h <- wavethresh::filter.select(4, family = "DaubExPhase")$H
L <- length(h); N <- L / 2
if (L != 8L || abs(sum(h) - sqrt(2)) > 1e-12) stop("filtro inesperado")
g <- (-1)^(0:(L - 1)) * rev(h)       # psi = sqrt2 sum g_k phi(2x - k)

## ---------------------------------------------------------------- P1 ----
phi_grid <- function(R) {
  ## phi nos inteiros 0..L-1: autovetor de A[m, n] = sqrt2 h[2m - n]
  A <- matrix(0, L, L)
  for (m in 0:(L - 1)) for (n in 0:(L - 1)) {
    k <- 2 * m - n
    if (k >= 0 && k < L) A[m + 1, n + 1] <- sqrt(2) * h[k + 1]
  }
  e <- eigen(A)
  v <- Re(e$vectors[, which.min(abs(e$values - 1))])
  v <- v / sum(v)
  vals <- v                            # passo 1
  for (r in seq_len(R)) {              # passo 2^-r a partir do 2^-(r-1)
    M <- (L - 1) * 2^r
    x2 <- 0:M                          # phi(x2 / 2^r)
    new <- numeric(M + 1)
    for (k in 0:(L - 1)) {
      idx <- x2 * 2 / 2^r - k          # 2x - k, em unidades de 2^-(r-1)
      pos <- idx * 2^(r - 1)
      ok <- pos >= 0 & pos <= (L - 1) * 2^(r - 1)
      new[ok] <- new[ok] + sqrt(2) * h[k + 1] * vals[pos[ok] + 1]
    }
    vals <- new
  }
  vals
}
psi_grid <- function(R) {
  ph <- phi_grid(R + 1)                # psi(x) usa phi(2x - k)
  x <- (0:((L - 1) * 2^R)) / 2^R
  out <- numeric(length(x))
  for (k in 0:(L - 1)) {
    pos <- (2 * x - k) * 2^(R + 1)
    ok <- pos >= 0 & pos <= (L - 1) * 2^(R + 1)
    out[ok] <- out[ok] + sqrt(2) * g[k + 1] * ph[pos[ok] + 1]
  }
  list(x = x, y = out)
}
Lambda <- function(R, r, taus) {
  ps <- psi_grid(R); dx <- 2^-R
  sapply(taus, function(tau) {
    f <- ifelse(ps$x > tau, (ps$x - tau)^r, 0) * ps$y
    f[ps$x == tau] <- 0
    dx * (sum(f) - (f[1] + f[length(f)]) / 2)
  })
}
R <- 15
taus <- 0:(L - 1)
Lam <- sapply(0:(N - 1), function(r) Lambda(R, r, taus))       # L x N
Lam2 <- sapply(0:(N - 1), function(r) Lambda(R - 1, r, taus))
dimnames(Lam) <- list(paste0("tau=", taus), paste0("r=", 0:(N - 1)))
err_quad <- max(abs(Lam - Lam2))
err_mom <- max(abs(Lam[1, ]))                        # tau = 0: momento nulo
cat("P1  Daublet 8 (N = 4, L = 8); Lambda_r(tau), trapézio com passo 2^-",
    R, "\n", sep = "")
print(round(Lam, 6))
cat(sprintf("    erro: |R - (R-1)| <= %.1e; momentos nulos (tau = 0) <= %.1e\n",
            err_quad, err_mom))
inner <- 2:(L - 1)                                   # tau = 1..L-2
a <- Lam[inner, , drop = FALSE]
K <- colSums(a^2)
cat("    K_r =", sprintf("%.6f", K), "\n")
## erro de K_r: 2 ||a_r|| sqrt(L - 2) vezes o erro de cada Lambda_r(tau)
tolK <- 2 * sqrt(K) * sqrt(L - 2) * max(err_quad, err_mom)
cat("    K_r / (erro de K_r) =", sprintf("%.0f", K / tolK), "\n")
tol1 <- 10 * max(tolK)
if (any(K <= 10 * tolK)) stop("P1: algum K_r não se distingue de zero")
Gam <- matrix(0, N, N)                                 # Gram dos v~_a
for (i in 0:(N - 1)) for (j in 0:(N - 1)) {
  Gam[i + 1, j + 1] <- sum(a[, i + 1] * a[, j + 1]) / (1 - 2^-(i + j + 1))
}
nu <- sapply(1:(N - 1), function(d) min(eigen(Gam[1:d, 1:d, drop = FALSE],
                                               symmetric = TRUE)$values))
kap <- sapply(0:(N - 1), function(d) {
  if (d == 0) return(sqrt(Gam[1, 1]))
  G <- Gam[1:(d + 1), 1:(d + 1)]
  sqrt(G[d + 1, d + 1] - G[d + 1, 1:d] %*% solve(G[1:d, 1:d], G[1:d, d + 1]))
})
cat("    nu_{d_P} (d_P = 1..3)    =", sprintf("%.3e", nu), "\n")
cat("    kappa_{d_P} (d_P = 0..3) =", sprintf("%.3e", kap), "\n")
if (abs(kap[1]^2 - 2 * K[1]) > 1e-10) stop("P1: kappa_0^2 != 2 K_0")
if (any(nu <= 0) || any(kap <= tol1)) stop("P1: nu_{d_P} ou kappa_{d_P} nulo")
cat("    P1 OK: K_r > 0 para r = 0..3; nu_{d_P}, kappa_{d_P} > 0.\n\n")

## ---------------------------------------------------------------- P2 ----
dwt_per <- function(x) {          # níveis K-1, ..., 0: lista de detalhes
  det <- list(); a <- x
  while (length(a) > 1L) {
    n <- length(a); m <- n / 2; base <- 2 * (0:(m - 1))
    aa <- numeric(m); dd <- numeric(m)
    for (k in 0:(L - 1)) {
      v <- a[(base + k) %% n + 1]
      aa <- aa + h[k + 1] * v; dd <- dd + g[k + 1] * v
    }
    det[[as.character(log2(m))]] <- dd
    a <- aa
  }
  det
}
mu1 <- sum((0:(L - 1)) * h) / sqrt(2)            # centroide de phi
Kf <- 20
x <- (((0:(2^Kf - 1)) + mu1) / 2^Kf) %% 1
Jg <- 3:9
res <- NULL
for (d in 1:2) {
  P <- wafc_legendre(x, d)
  co <- lapply(seq_len(d), function(k) dwt_per(2^(-Kf / 2) * P[, k]))
  for (J in Jg) {
    lev_lo <- as.character(0:(J - 1)); lev_hi <- as.character(J:(Kf - 1))
    Mm <- t(sapply(seq_len(d), function(k) unlist(co[[k]][lev_lo])))
    if (d == 1) Mm <- matrix(Mm, nrow = 1)
    muA <- min(eigen(diag(d) - Mm %*% t(Mm), symmetric = TRUE)$values)
    Tq <- matrix(0, d, d)
    for (k in seq_len(d)) for (l in seq_len(d)) {
      Tq[k, l] <- sum(unlist(co[[k]][lev_hi]) * unlist(co[[l]][lev_hi]))
    }
    muB <- min(eigen(Tq, symmetric = TRUE)$values)
    NJ <- ncol(Mm)
    G <- rbind(cbind(diag(d), Mm), cbind(t(Mm), diag(NJ)))
    lG <- min(eigen(G, symmetric = TRUE, only.values = TRUE)$values)
    ## o previsto pelo Lema 19(i): Q_J P_k = -sum_a c_a(P_k) 2^-J(a+1/2) v~_a,
    ## c(P_1) = (2 sqrt3, 0), c(P_2) = (0, 12 sqrt5)
    Cm <- diag(c(2 * sqrt(3), 12 * sqrt(5)))[1:d, 1:d, drop = FALSE]
    Dm <- diag(2^(-J * ((0:(d - 1)) + 1 / 2)), d)
    pred <- min(eigen(Cm %*% Dm %*% Gam[1:d, 1:d, drop = FALSE] %*% Dm %*% Cm,
                      symmetric = TRUE)$values)
    Tn <- Tq / sqrt(outer(diag(Tq), diag(Tq)))
    res <- rbind(res, data.frame(dP = d, J = J, muA = muA, muB = muB,
                                 lminG = lG, ratio = lG / muA,
                                 prev = muB / pred,
                                 normQ = min(eigen(Tn, symmetric = TRUE)$values)))
  }
}
cat("P2  muP_J por (a) níveis < J e (b) níveis J..", Kf - 1,
    "; prev = (b) / Lema 19(i) com Gamma de P1;\n", sep = "")
cat("    normQ = lambda_min da Gram normalizada de Q_J P_k (informativo)\n")
print(transform(res, muA = signif(muA, 5), muB = signif(muB, 5),
                lminG = signif(lminG, 5), ratio = round(ratio, 4),
                prev = round(prev, 5), normQ = round(normQ, 5)),
      row.names = FALSE)
sl <- sapply(1:2, function(d) {
  r <- res[res$dP == d & res$J >= 4, ]
  unname(coef(lm(log2(muB) ~ J, data = r))[2])
})
cat(sprintf("    inclinação de log2 muP_J por (b) (J = 4..9): d_P = 1: %.3f; d_P = 2: %.3f\n",
            sl[1], sl[2]))
big <- res$J >= 3                       # 2^J > L - 1 = 7
fail <- c(
  if (abs(sl[1] + 1) > 0.05) "inclinação d_P = 1",
  if (abs(sl[2] + 3) > 0.1) "inclinação d_P = 2",
  if (any(abs(res$ratio - 0.5) > 0.05)) "razão lambda_min(G)/muP_J",
  if (any(abs(res$prev[big] - 1) > 1e-2)) "muP_J contra o Lema 19(i)",
  ## (a) perde por cancelamento quando muP_J < 5e-5 (1 - ||M'b||^2, com
  ## ||M'b||^2 ~ 1 lido com erro absoluto ~1e-8); compara-se onde vale
  if (any(abs(res$muA / res$muB - 1)[res$muB > 5e-5] > 1e-2)) "(a) contra (b)"
)
if (length(fail)) stop("P2 diverge em: ", paste(fail, collapse = "; "))
cat("    P2 OK: inclinações -1 e -3, razão perto de 1/2, muP_J = o previsto.\n")
cat(sprintf("\nOK: P1 e P2 conferidos (%.0f s).\n",
            as.numeric(difftime(Sys.time(), t0, units = "secs"))))
