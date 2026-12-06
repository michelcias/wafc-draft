# Handoff E10.3: as frases que não dependem de número novo (proposta)

## 1. O que foi feito

Só este arquivo. Nada em `manuscript/`, no `notacao.md` nem no git. Os blocos
são para a `k = 7` viva, cor `colR2`; nenhum foi aplicado.

## 2. Conferência (ponto 4 e números usados nos pontos 7 e 8)

```
Rscript wafc/scripts/15-digest.R results/tables/core/summary.csv \
  --cells inhomogeneous,mixed --n 1000 --cols rmse_f_mean,rmse_f_median --ratio gam.reml
```

| célula, n = 1000 | wafc.cv1se | gam.reml | razão | oracle | wafc/oracle |
|---|---|---|---|---|---|
| inhomogeneous | 0.768 | 0.836 | 0.919 | 0.748 | 1.027 |
| mixed | 0.820 | 0.854 | 0.960 | 0.758 | 1.082 |

O erro do WAFC fica 8,1% e 4,0% abaixo do GAM (REML): o parecer tem razão,
é 8% e 4%. O "9%" é a razão inversa (0.836/0.768 = 1,089), convenção que o
resto do parágrafo não usa: "GAM (REML) by 20% and 9%" (smooth, uneven) é
1 − 0.131/0.165 e 1 − 0.224/0.247, o mesmo "abaixo" que dá 8%.

`--methods wafc.cv1se --cols chosen_mean` (core e scale): `J` médio na mixed
4.8, 6.14, 6.9, 7.94 em n = 250 a 2000; scale (p, q) = (6, 4), n = 1000: 6.24;
inhomogeneous n = 1000: 7.23. Aritmética: d = pq(2^J − 1); mixed, J = 6 dá
1008 e J = 7 dá 2032 colunas penalizadas (n = 1000); scale, J = 6 dá 1512.

## 3. Os oito pontos

### 1. "weaker conditions than" (`ms-1:59-62`)

Razão: não é inclusão de hipóteses, é outro regime (p, q fixos e Besov por
componente contra a dimensão alta e a bola ponderada de K&P). As outras
ocorrências de "weaker" ficam: `ms-3:541` é implicação verdadeira (a classe de
K&P implica a Assumption 5 nível a nível); `ms-3:645,650` comparam separações.

```tex
where it is minimax optimal. It holds \textcolor{gray}{\sout{under weaker conditions than theirs}} \textcolor{colR2}{in a different regime from theirs}: the number of covariates is fixed, a regime their high dimensional condition excludes, \textcolor{colR2}{each component is constrained level by level instead of through a weighted $\ell_\nu$ ball over all the coefficients,} and the effective smoothness of the components need only exceed $s/(2s+1)$, which is below one half, where theirs must exceed one half.
```

### 2. O cone (`ms-0:43-46`, `ms-1:78-81`, `ms-3:311-316`)

Razão: o que dispensa o cone é a cota inferior do menor autovalor (vale em toda
direção, `ms-3:228-235` já o diz); o perfilamento só transfere esse autovalor
ao bloco penalizado (`gtil ≥ lmin(Gramhat)`). A frase atual atribui tudo ao
perfilamento. `ms-3:228-242` fica como está.

```tex
% ms-0:43-46
estimator satisfies a nonasymptotic oracle inequality \textcolor{gray}{\sout{that needs no cone condition, because the unpenalized levels are profiled out,}} \textcolor{colR2}{in which the smallest eigenvalue of the design, passed to the penalized coordinates by profiling out the unpenalized constant terms, takes the place of a compatibility condition on a cone,} and that holds for any weights of bounded ratio; and, at a
```

```tex
% ms-1:78-81
(Proposition~\ref{prop:gram}); an oracle inequality \textcolor{gray}{\sout{that needs no cone condition, because the unpenalized levels are profiled out,}} \textcolor{colR2}{in which the smallest eigenvalue of that Gram matrix, passed to the penalized coordinates by profiling out the unpenalized constant terms, takes the place of a compatibility condition on a cone,} and that holds for any weights of bounded ratio, including those of the software
```

```tex
% ms-3:311-316
lasso by \citet{Lounici-Pontil-vandeGeer-Tsybakov-2011}. \textcolor{colR2}{The cone is avoided by the design condition itself: a lower bound on $\lmin(\Gramhat)$ controls the quadratic form in every direction, and the price is that it cannot hold when $p + d > n$.} The unpenalized \textcolor{gray}{\sout{levels}} \textcolor{colR2}{constant terms} are not placed inside the support, which would require a compatibility condition on a cone; they are profiled out, and the Schur complement transfers the full smallest eigenvalue of $\Gramhat$ to the residualized block,
```

### 3. "level(s)" num sentido só

`grep -n -i level manuscript/k7/ms-*.tex` (sem comentários): 67 linhas, em
cinco usos, não dois. Termo proposto para o segundo: **constant term**
(plural constant terms). Ao `notacao.md:58`: "`c_ℓ` | termo constante do
coeficiente `ℓ` (constant term) | não penalizado".

- R, nível de resolução, fica (27): 0:38, 0:47; 1:47, 1:96; 2:79, 134, 136,
  137, 138, 157, 182 (1º); 3:43, 188, 467, 525, 526, 543, 544, 566; 4:11, 13,
  82, 111; 5:136, 137, 160; 6:46.
- C, o `c_ℓ`, troca "level(s)" por "constant term(s)" (27; 0:45, 1:79 e 3:311
  já estão nos blocos do ponto 2):

Troca literal "level(s)" → "constant term(s)", sem outra mudança: 0:37,
1:45, 1:53, 2:30, 2:52, 2:53, 2:166, 2:182 (2º), 3:248, 3:260, 3:340, 3:343,
3:679, 4:101, 4:159, 5:10, 5:120, 5:135, 5:138. Com ajuste: 2:23 "is the
constant term of the $\cv$th coefficient"; 2:81 "carried by the constant term
$\lvl{\cv}$"; 4:37 "carries the constant term of the coefficient of the
constant covariate"; 4:44 "share the constant term with its own intercept";
4:45 "the constant term $\lvl{\cv}$ of the constant covariate".

Marca de cada troca, uniforme:
`\textcolor{gray}{\sout{levels}} \textcolor{colR2}{constant terms}`.

- P, nível do penalizador ou de confiança. Ficam "confidence level $\alpha$"
  (3:70) e "penalty level(s)" (4:22, 35, 39). Trocam: 3:329 e 3:475 "the
  deterministic level \eqref{eq:lambda}" → "the deterministic penalty
  \eqref{eq:lambda}"; 3:485 "with the level inflated to" → "with the penalty
  inflated to"; 3:627 "With $\alpha$ the level in" → "With $\alpha$ the
  confidence level in".
- T, o corte `η` da prova: 3:552 "exceeds a level $\eta$" e 3:559 "in the
  level $\eta$" → "cutoff".
- O, sentido comum: ficam 4:62, 6:54, 6:78. Troca 5:179 (é o sentido C):
  "because every method fixes the level of a component by its own convention"
  → "because every method centers the components by its own convention".

O supp tem 83 linhas com "level(s)", fora da lista desta tarefa.

### 4. "9\% and 4\%" (`ms-5:208-209`)

Razão: a tabela da §2 dá 8,1% e 4,0%.

```tex
accurate of the methods that do not know the structure: its error is \textcolor{gray}{\sout{9\%}} \textcolor{colR2}{8\%} and 4\% below that of GAM (REML), and smaller in 95\% and 82\% of the paired
```

### 5. "8\% better in Beijing" no resumo (`ms-0:61-63`)

Razão: D85; contra o `gam.cv` em blocos o spline fica 2,0% a 2,6% à frente
(E6.1b).

```tex
splines and within 8\% of an estimator that knows the structure; on hourly air pollution data it predicts within 3\% of penalized splines in London\textcolor{gray}{\sout{ and 8\% better in Beijing}}.
```

### 6. O rótulo "Adaptive spline" (`ms-5:125-131` e tabelas)

Razão: "adaptive" e "stands in for their method" sugerem o método de Wang,
Jiang e Liu; a linha é uma inserção gulosa de nós por BIC. Rótulo proposto:
"Spline (BIC knots)", no texto "the spline with BIC knots". Tabelas: o rótulo
vem de `manuscript/tables/make-sim-main.R:9` e `make-sim-supp.R:12`
(`aspline = "Adaptive spline"`), que geram `sim-main_7`, `sim-sizes_7`,
`sim-structure_7`, `sim-arms_7`, `sim-tuning_7`; troca é no script e
regeração, fora desta tarefa.

```tex
\textcolor{gray}{\sout{The adaptive spline gives each block a cubic spline with its own knots, chosen from the data, in the spirit of \mbox{\citet{Wang-Jiang-Liu-2024}}, who choose the knots by dynamic programming in a model with a single modulator. Here the knots of a block, at most 12 among 40 candidates at quantiles of its modulator, are inserted one at a time by the Bayesian information criterion, inside a backfitting cycle over the blocks, so that this row stands in for their method and does not implement it.}} \textcolor{colR2}{The spline with BIC knots gives each block a cubic spline with its own knots, chosen from the data: the knots of a block, at most 12 among 40 candidates at quantiles of its modulator, are inserted one at a time by the Bayesian information criterion, inside a backfitting cycle over the blocks. It represents spline fits with data driven knots and is not the estimator of \citet{Wang-Jiang-Liu-2024}, who choose the knots by dynamic programming in a model with a single modulator; its errors are not evidence about that estimator.}
```

### 7. As hipóteses que os experimentos não satisfazem (`ms-3:1-60` × `ms-5:1-115`)

Contra o desenho: (a) `|X| ≤ B_X` (Assumption 2) falha em toda célula (X
gaussiana; hoje dito só no braço 3, `ms-5:71-73`); (b) a densidade limitada
(Assumption 3) falha no braço da cópula (já dito, `ms-5:60-62`); (c) no `J`
escolhido por validação cruzada a mixed (todo n) e o modelo maior têm mais
colunas que observações, então `lmin(Gramhat) = 0` e a Proposition 1(ii) e o
Theorem 2(ii) não se aplicam (§2 acima); (d) `J`, `λ` e o limiar vêm dos dados,
os teoremas os tomam fixos. A Besov **vale**: blocks e heavisine com saltos
estão em `B^1_{1,∞}`, `s' = 1/2 > s/(2s+1) = 1/3`, o que `ms-5:40-46` já diz;
o exemplo do cartão não se aplica. Lugar: novo parágrafo depois de `ms-5:77`.

```tex
\textcolor{colR2}{Not every assumption of Section~\ref{sec:theory} holds in the study, and the study is meant to show what happens outside them. The Gaussian covariates are unbounded in every cell, so that the bound $B_X$ of Assumption~\ref{ass:X} fails; the copula of the second arm violates Assumption~\ref{ass:U}; in the mixed cell at $n = 1000$ cross-validation chooses $J = 6.9$ on average, and already $J = 6$ gives $pq(2^{J}-1) = 1008$ penalized columns for 1000 observations, so that the empirical Gram matrix is singular and Proposition~\ref{prop:gram}(ii) does not apply, and in the larger model, where the mean is 6.24, $J = 6$ already gives 1512; and the resolution, the penalty and the threshold are chosen from the data, where the theorems take them fixed. Assumption~\ref{ass:besov} holds in every cell, with $\seff = 1/2$ where the components jump.}
```

Com o parágrafo, a oração de `ms-5:71-73` ("Gaussian covariates are not
bounded, in this arm as in every cell, so that the design lies outside the
bound $B_X$ of Assumption~\ref{ass:X};") fica redundante: tachar e começar
"What the third arm exercises is the eigenvalue condition".

### 8. O remark da taxa lenta (depois de `ms-3:479`): pergunta com bloco

A premissa do cartão não vale como está: a Proposition 3 exige
`pq 2^{J_n} log(pq 2^{J_n})/n → 0` (`ms-3:431`), o que faz `d/n → 0`; ela não
cobre `d > n`. Cobre o Theorem 2(i) com (iii), sem condição de desenho nem de
dimensão (`ms-3:291,301`). Conta: de (i), `‖B̃v̄‖² ≤ 6λ‖θ̄‖ + 4‖b̄‖²`; de
(iii) ao quadrado, `≤ 3(‖B̃v̄‖² + 4‖b̄‖² + ‖P_A ε‖²)`. O bloco diz isso.

```tex
{\color{colR2}
\begin{remark}[More columns than observations]
\label{rem:wide}
Theorem~\ref{thm:oracle}(i) and (iii) place no restriction on the number of columns: for every $n$ and $J$, with $\pen \ge \pen_{w}$ and on the event $\Tw$, $\normn{\widehat{f}-f}^{2} \le 18\pen\nGw{\thbar} + 24\normn{\bbar}^{2} + 3\normn{\PA\bveps}^{2}$ for every comparator, also when $p + d > n$ and $\Gramhat$ is singular. This is the situation of the mixed cell of Section~\ref{sec:simulation}, where already $J = 6$ gives $d = 1008$ penalized columns for $n = 1000$. Proposition~\ref{prop:slow} turns the bound into a rate with the deterministic penalty \eqref{eq:lambda}, which needs $\lmaxx(\Gramhat) \le \Lambda$; its condition $pq2^{J_n}\log(pq2^{J_n})/n \to 0$, which makes $d/n$ tend to zero, enters there and not through a lower bound on $\Gramhat$.
\end{remark}
}
```

## 4. O que entra no ESTADO

- E10.3 fechada como proposta: oito pontos, sete com bloco, o 8 com bloco
  condicionado à pergunta 1; "9%" é 8% por `15-digest.R` (0.919 e 0.960).
- Lição: no `J` que a validação cruzada escolhe, a mixed e o modelo maior têm
  `d > n`; a Proposition 1(ii) e o Theorem 2(ii) não cobrem esses ajustes.

## 5. Perguntas em aberto

1. Ponto 8: aceitar o remark ancorado no Theorem 2(i)+(iii), ou o autor quer
   a taxa lenta com `d > n`? Esta exigiria trocar a condição
   `pq2^J log/n → 0` por uma por bloco (`2^J log n/n → 0`, com `λ_w` calibrado
   por pedaço): **conjectura**, sem prova; seria cartão de `wafc-prova`. A
   frase "enters there" do bloco pede conferência contra a prova da
   Proposition S6 [VERIFICAR].
2. Ponto 3: "constant term" ou "intercept" (este colide com o intercepto do
   solver em `ms-4:37,44`)? Marcar as 27 trocas uma a uma ou aplicar por
   script sem marcação, pela exceção de uniformização (`instrucoes.md` §3)?
   A varredura das 83 linhas do supp é cartão à parte.
3. Ponto 5: D85 tira o número do resumo; o corpo (`ms-6:136-138`, "8% below
   that of the better spline") fica sem a ressalva do `gam.cv`?
4. Ponto 2: o título do Remark S5 em `supp-S05:323` ("Why there is no cone
   condition") deve acompanhar a atribuição nova? Não lido aqui.
5. Ponto 7: o desvio do erro tirado do `f` da amostra torna as observações
   não independentes (Assumption 1); entra na frase ou é detalhe do supp?
6. `git status --short manuscript/` mostra também `M manuscript/supp_7.pdf`,
   além dos três da E10.7; não é desta tarefa (compilação da E10.7?).
