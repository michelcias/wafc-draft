# Desenho E11.3: a validação cruzada do bloco sobre a Gram

Cartão: `docs/tarefas/E11.3a.md`. Reabre D37 sob D89 (Rota A, D129). Critério de aceite (D89, fixo):
a mesma escolha de `(J, λ, t)` e predição a 0,5% em 20 de 20 partições; meta de menos de 10 min por
ajuste em `n ≈ 60 000`. Scripts e números em `wafc/cache/e113a/` (não versionado); as tabelas saem de
`Rscript wafc/cache/e113a/summ.R`.

## 1. O perfil

Um `J` por vez, as 10 dobras fixas; `cv` é o `cv.wafc(J, threshold = "none")` (desenho, caminho
inteiro de 100 `λ`, 10 caminhos de dobra), `thr` os 10 ajustes do `wafc_threshold_folds`; `C` é o
tempo próprio do solver C do `grpreg` (`gdfit_gaussian`), `newXG` o preparo do `grpreg` em R
(padronização e a SVD de cada chunk), `out` o que fica fora do `grpreg`. Segundos de parede, um núcleo
de BLAS; a máquina estava com carga de 25 a 30 (E11.2 com 10 processos e uma suíte de testes) desde a
segunda medida, e os tempos absolutos dali em diante estão inflados de 5 a 10 vezes. A razão medida no
mesmo processo (§3) é o número que vale.

```
1. profile (seconds; C = self time of the grpreg C solver, out = cv outside grpreg)
 case     n J ncol design     cv      C newXG    out     thr  thrC peakMb iter
  app 39955 2   14  0.151   6.14   4.62  0.50  0.658   2.857  2.30    502  532
  app 39955 3   30  0.027  13.37  11.86  0.62  0.791  21.761 20.46    524  502
  app 39955 4   62  0.147 140.72 125.96  6.74  7.137  96.412 84.16    533  503
  syn  5000 4   93  0.186   1.83   1.02  0.20  0.528   0.795  0.44    261  200
  syn  5000 5  189  0.220   4.01   2.36  0.94  0.652   3.666  1.92    311  218
  syn  5000 6  381  0.457  10.97   7.26  2.86  0.593   3.313  1.74    339  237
  syn 20000 4   93  0.194   8.71   6.16  1.60  0.706   4.921  2.76    419  190
  syn 20000 5  189  0.463  16.48  12.38  3.22  0.720   7.879  4.76    537  205
  syn 20000 6  381  2.389 143.61 116.96 16.88  8.754  72.705 51.78    715  227
  syn 60000 4   93  0.573  26.65  19.60  5.08  1.594  13.042  8.94    705  176
  syn 60000 5  189  2.419 216.09 167.88 32.48 14.908 121.542 86.58   1120  187
  syn 60000 6  381  5.382 353.54 280.36 56.08 15.639 129.514 84.84   1686  205
app, whole grid J=2:4: cv 259.9s, thr folds 43.9s, J.min 3
```

Leitura:

- **O tempo é do motor.** Nos casos grandes (`n ≥ 20 000`, ou `J = 4` na aplicação), 90% ou mais do
  `cv` está dentro do `grpreg` (71% no menor caso, `n = 5 000`, `J = 4`), e disso de 75% a 95% no
  solver C; o resto é o `newXG` (a SVD por chunk, refeita em cada uma das 11 chamadas). O desenho
  (`wafc_design`) custa até 5,4 s; o que é nosso fora do motor fica abaixo de 10% nos casos grandes.
- **O limiar custa de 15% a 70% do `cv`** (os 10 ajustes de dobra do `wafc_threshold_folds`, cada um
  um caminho até `λ.min` no `Z` bruto da dobra), e é o mesmo motor: a aceleração tem de cobri-lo.
- **As iterações não crescem com `n`** (176 a 237 no núcleo, 502 a 532 na aplicação, por caminho):
  o custo cresce com `n` pelo custo de cada iteração, não pelo número delas.
- **Memória:** o pico (heap do R) vai de 260 Mb (`n = 5 000`) a 1,7 Gb (`n = 60 000`, `J = 6`); o
  `grpreg` guarda cópias de `X` (padronizada, ortonormalizada, a da dobra) e a matriz `n × L` dos
  preditores lineares de cada caminho.

## 2. Onde está o `n`

O solver do `grpreg` (`src/gdfit_gaussian.c` da 3.6.0, lido no tarball do cache do `renv`) só usa os
dados por `X_j' r`: em cada varredura, `z_g = X_g' r / n + a_g` e a atualização `r -= X_g δ_g` para os
grupos do conjunto ativo; nas varreduras dos conjuntos forte e restante, `‖X_g' r‖ / n`. Cada uma custa
`O(n K_g)`. Com `G = X'X` e `c = X'y`, `X_j' r = c_j − (G b)_j`, e mantendo `q = G b` a atualização
custa `O(P K_g)`. A razão do custo por iteração é `n / P`:

```
2. Gram against the design (doubles); work per sweep of the solver ~ n vs ncol
 case     n ncol   Gram        X n_over_ncol
  app 39955   14    196   559370        2854
  app 39955   30    900  1198650        1332
  app 39955   62   3844  2477210         644
  syn  5000   93   8649   465000          54
  syn  5000  189  35721   945000          26
  syn  5000  381 145161  1905000          13
  syn 20000   93   8649  1860000         215
  syn 20000  189  35721  3780000         106
  syn 20000  381 145161  7620000          52
  syn 60000   93   8649  5580000         645
  syn 60000  189  35721 11340000         317
  syn 60000  381 145161 22860000         157
```

A Gram de uma dobra sai da Gram inteira por subtração, `G_{−k} = G − Z_k' Z_k`: as 10 Grams de dobra
custam uma passada `O(n P²)` no total. Medido (um núcleo de OpenBLAS): `crossprod` de `60 000 × 381`
em 0,45 s, de `40 000 × 62` em 0,03 s; a célula `mixed` em `J = 8` (`P = 4 084`) custa 3,4 s em
`n = 6 000`, logo cerca de 34 s em `n = 60 000`. É o único termo do novo caminho que cresce com `n`,
além da predição das observações deixadas de fora (`O(n P L)`, 0,36 s em `60 000 × 381 × 100`).

## 3. O protótipo

`wafc/cache/e113a/gdgram.cpp` (C++ via `Rcpp::sourceCpp`) e `gdgram.R` (o mesmo laço em R puro):
a descida por grupo do `gdfit_gaussian` linha a linha, com `X_j' r` trocado por `c_j − q_j`. Mesma
regra de parada (`maxChange ≤ eps · sdy`, `sdy = ‖y_c‖ / √n`), mesmo filtro forte sequencial
(`ssr_glasso`), mesma tolerância `1e-8` das varreduras, mesmo teto de iterações acumulado no
caminho. `proto.R` refaz o `cv.grpreg` do `wafc_cv_block` sobre as Grams: o ajuste inteiro, cada dobra
com a Gram por subtração, a padronização e a ortonormalização feitas na Gram, a predição das deixadas
de fora, `cve` e `cvse`. Duas ortonormalizações por chunk: "exata", o `T` do próprio `newXG` (SVD dos
dados), que isola o solver; "eigen", `T = V diag(√n / d)` com `V, d²` da decomposição espectral do
bloco da Gram, que não toca os dados.

```
3. prototype: one J, cv.grpreg against the Gram pipeline (eigen T, C++ solver)
     n J   p cv.grpreg gram_total ratio gram_form solve predict dbeta_exact
 20000 6 380      85.8      1.202  71.4     0.626 0.203   0.116    0.00e+00
  5000 6 380      47.1      0.852  55.3     0.289 0.239   0.055    7.62e-14
 60000 6 380     151.1      0.902 167.5     0.596 0.082   0.131    0.00e+00
 dbeta_eigen lmin_same  cve_rel
    0.00e+00      TRUE 5.55e-16
    7.39e-14      TRUE 1.78e-15
    0.00e+00      TRUE 4.44e-16
```

`dbeta` nas linhas de `n = 20 000` e `60 000` não foi medido (sem os ajustes de referência por dobra,
terceiro argumento `0`); ali a igualdade se lê no ajuste inteiro (1,8e-14 e 2,8e-14, mesmas iterações) e no
`cve`. `ratio` compara o `cv.grpreg` com o caminho da Gram no mesmo processo, sob a mesma carga.

- **Mesmo ajuste:** coeficientes iguais aos do `grpreg` a 1e-13 no caminho inteiro e nas 10 dobras,
  as mesmas iterações por `λ` (237 de 237), o mesmo `λ.min`, os mesmos chunks ativos em `λ.min`, `cve`
  e `cvse` iguais a 1e-14 relativo. O critério do cartão (1e-6) fica com sete ordens de folga.
- **A ortonormalização pela Gram dá o mesmo ajuste.** A atualização de grupo é invariante a rotação
  dentro do chunk (`z ↦ Rz` preserva `‖z‖` e a direção), então o `T` espectral e o da SVD dão os mesmos
  iterados em aritmética exata; o único passo que depende da base é o teste de parada (máximo de
  coordenada), que pode mudar uma iteração num `λ`. Medido: igual a 7e-14, mesmas iterações.
- **R puro basta.** O laço em R leva 0,34 s por caminho em `P = 380` (C++: 0,02 s; `grpreg`: 5,7 s em
  `n = 5 000`) e o custo dele não depende de `n`.
  Na `mixed` em `J = 8` (`P = 4 083`, `n = 10 000`, a razão `n / P` mais baixa que o estudo tem):
  `n=10000 J=8 p=4083: grpreg path 74.05s (iter 310) | C++ 16.363s | R 18.365s | max|R - C++| 1.4e-13, iter equal TRUE`. Ali o laço custa `O(P)` por coordenada
  atualizada e passa a ser o termo dominante; é o caso a vigiar (§9).

## 4. O algoritmo (`wafc_fit_gram`)

Para um candidato `J`, com o desenho `Z` (`n × P`, com a coluna constante), `y`, as dobras, os chunks
de `wafc_block_groups` e os controles do `wafc_block_args` (`eps = thresh = 1e-4`, `max.iter`,
`nlambda`, `lambda.min` pela regra dos formais do `grpreg`, lida e não copiada):

1. **Uma passada nos dados.** Para cada dobra `k`: `H_k = Z_k' Z_k`, `h_k = Z_k' y_k`, as somas das
   colunas `s_k`, `Σ y_k`, `Σ y_k²`, `n_k`. A Gram inteira é a soma. `O(n P²)`, uma vez por `J`.
2. **Ajuste inteiro (o `fit` do `cv.grpreg`).** Na Gram: centrar (`G − n μ μ'`), escalar
   (`sd` com divisor `n`, como o `standardize.c`), descartar escala `≤ 1e-6` (a coluna constante),
   reordenar o grupo 0 para a frente como o `reorderG`, ortonormalizar cada chunk pelo espectro do seu
   bloco (descartando `d ≤ 1e-10`, como o `orthogonalize`), por blocos (`O(P Σ K_g²)`, nunca o
   produto denso `T' G T`). O `λ_max` do `setupLambda`: o resíduo de mínimos quadrados no grupo 0 e o
   máximo de `‖X̃_g' r‖ / (n m_g)`, tudo na Gram. Somar `1e-5` ao primeiro `λ` quando há grupo 0
   (sempre, no WAFC: os níveis não constantes e as colunas livres), o que liga o modo de `λ` dado do
   C e desliga o BEDPP. Descida (§3). Voltar à escala de `Z` (`unorthogonalize`, a ordem, o
   `unstandardize`).
3. **Dobras.** Como o `cv.grpreg`: cada dobra ajusta a matriz já transformada do ajuste inteiro,
   `X̃ = (Z − 1μ') D⁻¹ T`, nas linhas de treino. Na Gram:
   `X̃_{−k}' X̃_{−k} = A' (G_{−k} − s_{−k} μ' − μ s_{−k}' + n_{−k} μ μ') A`, `A = D⁻¹ T`, com
   `G_{−k} = G − H_k`. Depois a mesma padronização e ortonormalização do passo 2 (as do `newXG` da
   dobra), o caminho com os `λ` do ajuste inteiro (mais `1e-5` no primeiro, de novo, como o `grpreg`
   faz na dobra) e `lam.max = −1`. A predição das deixadas de fora é `[1, Z_k A'] β`: `O(n_k P L)`.
4. **Saída.** Uma lista com a forma do `cv.grpreg` que o `wafc_cv_block` lê (`cve`, `cvse` com o
   desvio-padrão das perdas individuais `/ √n`, `lambda`, `Y` quando `mae`, `fold`, e `fit` com
   `beta`, `lambda`, `iter`, `group.multiplier`): `wafc_block_new` e `wafc_kp_conv` não mudam.
5. **Limiar.** Os ajustes de dobra do `wafc_threshold_folds` chamam `wafc()` em bloco no `Z` bruto da
   dobra com um prefixo do caminho: o mesmo `wafc_fit_gram` em modo de um só ajuste (passo 2 com
   `lambda` dado), a Gram da dobra formada ali (`O(n_k P²)` por dobra) ou guardada pelo `cv.wafc`
   (ver §6).

A condição de parada é a do motor atual por construção (o laço é o do C), e é isso que segura a escolha
de `λ`: com outra parada, o `cve` muda na quarta casa e o `which.min` pode andar.

## 5. A interface

- `wafc/R/fit-gram.R` (novo): `wafc_fit_gram(design, y, foldid = NULL, lambda, nlambda,
  lambda.min.ratio, block.size, thresh, maxit, returnY)`, interno; sem `foldid` devolve o ajuste único
  na forma do `grpreg`, com `foldid` a forma do `cv.grpreg`. O laço `wafc_gd_gram()` em R puro.
- Escolha do motor: um controle `engine = c("auto", "grpreg", "gram")` lido de `dots[["fit"]]` (passa
  por `cv.wafc(...)` e `wafc(...)` como os outros controles), com
  `getOption("wafc.engine", "auto")` de reserva. `"auto"` usa a Gram quando `n ≥ 5 000` e
  `n ≥ 10 P` (limiar a fixar na E11.3b pela medida; abaixo disso o ganho é pequeno e o `grpreg` é a
  referência), e recai no `grpreg` quando não há grupo 0, quando um chunk perde posto (`d ≤ 1e-10`) ou
  quando a Gram não cabe (`P² · 8` acima de um teto, 2 Gb).
- `wafc_block_fit` e `wafc_cv_block` ganham só o desvio para o novo motor; o objeto devolvido é o
  mesmo. O `conv` registra o motor usado.

## 6. Memória

A Gram tem `P²` e o desenho `n P`: com `n = 60 000`, `P = 381` são 1,2 Mb contra 183 Mb; na `mixed`
em `J = 8` são 133 Mb contra 1,96 Gb. O novo caminho guarda `G`, a Gram de uma dobra por vez e `A`
(bloco-diagonal); nenhuma cópia de `X`, nenhuma matriz `n × L` além da das perdas `E` (`n × L`, a
mesma do `cv.grpreg`, necessária para o `cvse`). Guardar as 10 `H_k` para o limiar custa `10 P²`
(12 Mb em `P = 381`, 1,3 Gb na `mixed`): guardar só quando `10 P² · 8` estiver abaixo de 256 Mb, senão
refazer `H_k` no ajuste de dobra do limiar.

## 7. O que muda nos testes

Novo `wafc/tests/test-fit-gram.R`:

1. O laço contra o `grpreg` com o mesmo `T` (o do `newXG`): `beta` a 1e-10 e `iter` idêntico, nas
   cinco células do núcleo em `n = 500`, com `boundary = "interval"` e `poly = 2` (colunas livres no
   grupo 0), e com `max.iter` pequeno (o caminho truncado, `NA` nos `λ` saturados).
2. `cv.wafc(engine = "gram")` contra `engine = "grpreg"`, mesmas dobras: `J.min`, `lambda.min` e
   `lambda.1se` idênticos, `cvm` a 1e-8 relativo, `mse` e `mae`, e o limiar (`t` e blocos mantidos)
   idêntico.
3. Os recuos: sem grupo 0 (só a coluna constante em `x`), chunk de posto incompleto e Gram acima do
   teto caem no `grpreg` e dizem isso no `conv`.
4. Os testes atuais do `cv.wafc` rodam como estão (o padrão em `n` pequeno continua `grpreg`).

## 8. A conferência pelo D89

Um script `wafc/scripts/NN-gram-check.R` (rodada longa, com o aviso do autor): as 20 partições do
Marylebone periódico (`17-app-periodic.R`, `J = 2:4`) com os dois motores, e as cinco células do
núcleo em `n = 2 000` (20 réplicas), mais um braço de tempo em `n ≈ 60 000` (o Marylebone com 2005
fora tem 57 153 linhas, a amostra inteira sem partição; e o sintético do núcleo em `J = 4:6`). Passa se,
nas 20 de 20: o mesmo `J.min`, o mesmo `lambda.min` (o mesmo índice do caminho), o mesmo `t` e os mesmos
blocos mantidos nos dois limiares, e o RMSE de teste a 0,5% (relativo). E se o ajuste inteiro
(`cv.wafc` mais o limiar) em `n ≈ 60 000` ficar abaixo de 10 min.

## 9. Custo da E11.3b e projeção

Projeção em `n = 60 000`, um `J`, pelas parcelas medidas (§2, §3): a Gram (0,2 a 0,45 s), as
subtrações e transformações por dobra (cerca de 0,5 s), a predição (0,13 s), e o laço: 0,1 s em C++ ou
cerca de 4 s em R puro (11 caminhos de 0,34 s em `P = 380`). Os 10 caminhos do limiar somam outro tanto
(mais 10 Grams de dobra, se não guardadas). Logo, no núcleo em `J = 4:6` e na aplicação (`P ≤ 62`),
o `cv.wafc` inteiro com o limiar fica em segundos a dezenas de segundos, contra 10 min sob carga hoje
(353,5 + 129,5 s só em `J = 6`). O caso que não fica barato é `P` grande: a `mixed` em `J = 8` em
`n = 60 000` custaria cerca de 34 s de Gram e 21 caminhos de 16 a 18 s (o laço é `O(P)` por
coordenada), cerca de 7 min nesse `J`, contra cerca de 6 × 74 s por caminho no `grpreg`. Ainda abaixo
da meta, mas é o termo a vigiar; se for preciso, o remédio é o do modo de covariância do `glmnet`:
manter `q = G b` só nas colunas do conjunto forte e calcular as demais nas varreduras.

A meta do D89 (menos de 10 min por ajuste em `n ≈ 60 000`) fica alcançada com folga no núcleo e na
aplicação pela projeção; a medida que vale é a da conferência (§8).

**Recomendação: seguir para a E11.3b.**

E11.3b (sonnet/high): `fit-gram.R` (cerca de 300 linhas: as somas por dobra, a padronização e a
ortonormalização na Gram, o `setupLambda`, o laço, a volta de escala, a forma do `cv.grpreg`), os
desvios em `wafc_block_fit` e `wafc_cv_block`, `test-fit-gram.R`, o script de conferência. Uma a duas
sessões; a conferência é rodada de script (as 20 partições custam hoje cerca de 1 h com o `grpreg`, que
é o braço de referência).
