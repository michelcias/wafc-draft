# E10.5. As constantes em `p` e `q` na cadeia do oráculo à taxa

Rastreio, passo a passo, de onde `p` e `q` entram nas constantes da cadeia que
leva ao Corolário 11 do `08-blocos.tex` (Theorem 1 do manuscrito,
`thm:main`, `manuscript/k7/ms-3-theory.tex:93`), e do que o enunciado admite
com `p = p_n`, `q = q_n` e `p_n q_n 2^{J_n} log(p_n q_n 2^{J_n})/n → 0`.
Notação: `docs/notacao.md`; `γ̃` e `R_J` são os símbolos locais do `08` e do
`03` (`γ̃ = λ_min(Σ̂_{B|A})`; `R_J = p B_X²(1 + q C_ψ 2^J)`). `|𝒮|` é o número
de blocos ativos, `𝒮 = {(ℓ,m) : ν_{ℓm} > 0}` (notacao §9); na sequência, `|𝒮|`
pode crescer com `n`, como `p` e `q`.

Leitura: “explícita” é dependência escrita na fórmula; “em ≲” é dependência
que o `08` absorve numa constante tratada como fixa, porque a Hipótese B
(`derivations/08-blocos.tex:526`) e a Hipótese 1 de E1.6
(`derivations/05-taxas.tex:178`) fixam `p` e `q`.

## 1. A cadeia, passo a passo

| # | Resultado (08 / global / manuscrito) | Constantes | Dependência em `p`, `q`, `J`, `n` | Onde se lê |
|---|---|---|---|---|
| 0a | Proposição 3 de E1.4 (`prop:gram`; ms `prop:gram`, `ms-3-theory.tex:204`) | `γ = κ_1 c_U`, `κ_2 C_U`, `R_J`, `C_ψ` | `γ` e `κ_2 C_U` sem `p`, `q`, `J` explícitos; `R_J ≍ pq2^J`; prefator `2D`, `D = p(1+qN_J)`; expoente `−c n/R_J`, `c = γ²/{8(κ_2C_U+γ/3)}` | `derivations/03-desenho-produtos.tex:129`, `:140`, `:144`, `:259` |
| 0b | Proposição 7 (`prop:balanceada`; sem par no ms) | `\|𝒢\|`, `ϱ² ≤ 3` | `\|𝒢\| ≤ pq(1 + 2^J/b)` explícito; `ϱ` sem `p`, `q` | `derivations/08-blocos.tex:316` |
| 1 | Lema 14 (`lem:calib-blocos`; ms `eq:lambda`, `ms-3-theory.tex:75`, e `lem:calib-blocks` do supp S5) | `σ`, `B_X`, `C_U` (via `σ̂_max`), `Λ` (via `λ_max(Σ̂)`), `log(\|𝒢\|/α)` | `λ̄_{0,G}` tem `log(\|𝒢\|/α) = log(pq) + log(1 + 2^J/b) + log(1/α)`: explícita; a união sobre os pedaços (Hsu, Kakade e Zhang por pedaço) não custa mais nada | `derivations/08-blocos.tex:331`, `:347`, `:1089` |
| 2 | Ordem de `λ^𝒢_{n,1}` (`eq:ordem-lambda`) | `C_λ = 16{2B_X²C_U + Λ(1 + ½log(2pq/α))}` | `log(pq)` **em `C_λ`**, tratado como constante; vem de `\|𝒢_n\| ≤ 2pqn` | `derivations/08-blocos.tex:543`, `:1307` |
| 3 | O evento `𝒜_n` e `P(𝒜_n) → 1` | `σ̂_max² ≤ 2B_X²C_U` (Lema 6 de E1.5); `ℰ_Σ` (Prop. 3(iv)) | condição `pq2^J log(pq2^J)/n → 0`, explícita; o Lema 6 pede `2^J log d/n → 0`, implicada; `R'_J = B_X²‖ψ‖²_∞2^{J−1}` sem `p`, `q` | `derivations/08-blocos.tex:548`, `:1319`; `derivations/04-oraculo.tex:264` |
| 4 | Lema 4(iii) de E1.5 (`lem:perfil-blocos`) | `γ̃ ≥ λ_min(Σ̂) > γ/2` em `ℰ_Σ` | nenhuma: herda o `γ` do passo 0a | `derivations/08-blocos.tex:288`; `derivations/04-oraculo.tex:244` |
| 5 | Teorema 3 (`thm:oraculo-blocos`; ms Theorem 2, `thm:oracle`, `ms-3-theory.tex:277`) | `64`, `16`, `40`, `10`, `3`, `20`; `𝒲̄`; `γ̃` | constantes numéricas sem `p`, `q`; `p` explícito só em `E‖Π_A ε‖²_n ≤ σ²p/n` | `derivations/08-blocos.tex:410`, `:1171` |
| 6 | Corolário 9 (`cor:risco-ideal`; supp `cor:ideal`) | `120Λ'`, `82Λ'`, `η = 1,6 max_G(λw_G)²/(Λ'γ̃)`, `ϱ²` | nenhuma em `p`, `q`: a contagem passa ao `R_𝒢` | `derivations/08-blocos.tex:436`, `:1228` |
| 7 | Lema 15 (`lem:risco-pedacos`; ms `lem:weak`, `ms-3-theory.tex:523` por `grep`) | `A^𝒢_{s,π}`, `C_g^τ`, `b` | **`pq` explícito**: soma sobre os `pq` blocos; cada bloco nulo contribui `0`, de modo que a prova dá `\|𝒮\|` no lugar de `pq` (§2(a)) | `derivations/08-blocos.tex:496`, `:1250`, `:1297` |
| 8 | Corolário 1 de E1.3 (o viés `𝓑_J²`; ms `lem:bias`, `ms-3-theory.tex:166`) | `(pq)²B_X²C_UC_g²(1−2^{−2s'})^{−1}` | **`(pq)²` explícito**, por Cauchy–Schwarz sobre os blocos no `02` (não rastreado: o `02` está fora da lista); a cota com `κ_2C_U\|𝒮\|` está na §2(a) | `derivations/08-blocos.tex:248`; `derivations/04-oraculo.tex:200` |
| 9 | Teorema 4 (`thm:taxa-blocos`; ms `thm:sieve`, `ms-3-theory.tex:360`) | `384ϱ̄²C_λσ²/γ`; `𝓑²_{J_n}` | `pq` explícito no termo de estimação, porque a prova majora `𝒲(𝒢_0(θ*))` por `𝒲(𝒢_n)`, todos os pedaços; `(pq)²` no viés; `log(pq)` em `C_λ` | `derivations/08-blocos.tex:565`, `:1346`, `:1350` |
| 10 | Corolário 11 (`cor:adaptativa-blocos`; ms Theorem 1, `thm:main`) | `κ = 3,2ϱ̄²C_λσ²/(Λγ)`; `A^𝒢_{s,π}`; `120Λ`; `𝓑²_{J_n}` | `pq` explícito no `R_𝒢`; `log(pq)` em `κ`; `(pq)²` escondido em “O viés é `O(2^{−2J_n s'})`”; `p` em `σ²p/n`; condição de `𝒜_n` explícita | `derivations/08-blocos.tex:1385`, `:1399`, `:1405`, `:1409` |
| 11 | Corolário 14 (`cor:lenta-blocos`; ms Proposition 3, `prop:slow`, `ms-3-theory.tex:423`) | `‖θ*‖_{𝒢,1} ≤ pqC_g{…}`; `C_λ`; `𝓑²` | `pq` explícito na contagem (vale `\|𝒮\|` pela mesma razão do passo 7); só a metade superior da Prop. 3 entra | `derivations/08-blocos.tex:714` |
| 12 | Corolário 10 (`cor:componentes-blocos`; ms `cor:components`) | `2pqC_g²(1−2^{−2s'})^{−1}2^{−2J_n s'}` | `pq` explícito no viés por componente (vale `\|𝒮\|`) | `derivations/08-blocos.tex:1366` |

O que nenhum passo põe em `p`, `q`: as constantes numéricas do oráculo, a
de Hsu, Kakade e Zhang, `C_ψ` (só da família, `03`, D2), `A^𝒢_{s,π}`,
`ϱ̄` e as constantes de Markov do passo `O_p` (só `α'`, `α''`).

## 2. As três perguntas

**(a) A soma sobre os blocos no risco ideal custa `pq`, `|𝒮|` ou nada?**
Como está escrito, `pq` (passo 7, `derivations/08-blocos.tex:1297`). A prova,
porém, dá `|𝒮|`: num bloco com `g_{ℓm} = 0` todos os `θ*_G` são nulos e
`min(‖θ*_G‖², η) = 0`, inclusive no pedaço grosso, que só custa `η` “se
houver” coeficiente (`:1250`). Logo, sem mudar a prova,

    R_𝒢(θ*; η) ≤ |𝒮| { A^𝒢_{s,π} C_g^τ (η/b)^{2s/(2s+1)} b^{(2/π−1)_+/(2s+1)} + η }.

O viés é o outro lugar onde a soma sobre blocos entra, e ali custa `(pq)²`
(passo 8). A Proposição 3(iii) dá `|𝒮|`: com `r_{ℓm} = g_{ℓm} − Π_J g_{ℓm}`
(combinação das `ψ_{jk}`, `j ≥ J`, de integral nula),

    E‖𝐛‖²_n = E{ h(U)' E(XX'|U) h(U) } ≤ κ_2 Σ_ℓ E{Σ_m r_{ℓm}(U_m)}²
            ≤ κ_2 C_U Σ_{ℓ,m} ‖r_{ℓm}‖²_{L_2} ≤ κ_2 C_U |𝒮| C_g² (1 − 2^{−2s'})^{−1} 2^{−2Js'},

com `h_ℓ(u) = Σ_m r_{ℓm}(u_m)`; a segunda desigualdade é a de
`derivations/03-desenho-produtos.tex:199` (ortonormalidade em
`L_2([0,1]^q, du)` entre coordenadas, mais `p_U ≤ C_U`), e a terceira é a
cauda de Besov por nível, a mesma de `:1459` no `08`. O mesmo vale para o
viés por componente do Corolário 10 (`2|𝒮|C_g²…`). Com as duas trocas, a
dependência do Corolário 11 em `p`, `q` passa a `|𝒮|` (e `p` no termo dos
níveis). Nenhuma das duas foi conferida numericamente.

**(b) A união sobre os grupos dá `log(pq·#pedaços)` ou mais?** Exatamente
`log(|𝒢|/α)` com `|𝒢| ≤ pq(1 + 2^J/b)` (`derivations/08-blocos.tex:1089`,
`:316`): o log do número total de pedaços, nada mais; a cauda de Hsu, Kakade
e Zhang não depende da dimensão além de `tr Ψ̃_G` e `‖Ψ̃_G‖_op`. E a condição
do cartão o absorve: `pq2^J log(pq2^J)/n → 0` dá `pq2^J < n` para `n`
grande, logo `|𝒢_n| ≤ pq2^J(2^{−J} + 1/b) ≤ pq2^J < n` e
`log(|𝒢_n|/α) ≤ b_n + log(1/α)`. A conta de `derivations/08-blocos.tex:1303`
dá então

    (λ^𝒢_{n,1})² ≤ 16 σ² { (2B_X²C_U + Λ) b_n + Λ log(1/α) } / n,

que é `C_λ` com `2pq` trocado por `1`: uniforme em `p` e `q`. O `log(pq)` só
volta se `pq` passar de `n`, onde o `ℰ_Σ` já falhou. O item “`p` crescente”
de `derivations/08-blocos.tex:1772` (“`log|𝒢|` deixa de ser `O(b_n)`”) é,
portanto, conservador nesse regime.

**(c) O autovalor mínimo da Gram do produto se degrada com `p` ou `q`?**
Na Proposição 3, não explicitamente: `γ = κ_1 c_U` e `Λ = κ_2C_U + γ/2`
(`derivations/03-desenho-produtos.tex:140`) não têm `p`, `q` nem `J`, e
`P(ℰ_Σ) → 1` só pede `pq2^J log(pq2^J)/n → 0` (`:154`, `:259`). A
dependência está nas hipóteses, que fixam `κ_1`, `κ_2`, `c_U`, `C_U` como
constantes de objetos `p × p` e `q`-dimensionais (a própria `03` avisa, em
`:283`). Três casos, derivados aqui e não conferidos:

1. *`c_U`, `C_U` com `U` de coordenadas independentes e marginais não
   uniformes.* A cota conjunta é o produto das marginais: com
   `p_m(u) = 1/2 + u`, `c_U = 2^{−q}` e `C_U = (3/2)^q`. A cota
   `λ_min(Σ_Ψ) ≥ c_U` (`:129`) cai exponencialmente em `q`. O `λ_min(Σ_Ψ)`
   verdadeiro cai como `1/q`, não exponencialmente: com `δ = ‖Π_J(p_m − 1)‖`,
   a direção `h_m = tφ`, `φ = Π_J(p_m−1)/δ`, `a_0 = −qtδ` dá a razão de
   Rayleigh `≤ C/(1 + qδ²)`; e, por baixo, `λ_min(Σ_Ψ) ≥ min{1/8, c/2,
   c/(1 + 4qδ̄²)}`, com `c` a menor cota marginal e `δ̄ = max_m‖p_m − 1‖`. O
   culpado é a centralização de Lebesgue (D22): a constante fica quase no
   espaço de `Σ_m h_m(U_m)`. O complemento de Schur depois de tirar as
   colunas de `𝐀` não vê isso: `min_c E{Σ_ℓ X_ℓ(c_ℓ + h_ℓ(U))}² ≥
   κ_1 Σ_ℓ Var h_ℓ(U) ≥ κ_1 c Σ_{ℓ,m}‖h_{ℓm}‖²`, sem `q`. Mas a cadeia usa
   `γ̃ ≥ λ_min(Σ̂)` (passo 4) e o `ℰ_Σ` da Gram inteira, e paga a cota cheia.
2. *`κ_2` com `X` não centrada.* `X_1 ≡ 1`, `X_ℓ = μ + η_ℓ` independentes de
   variância `v`: `λ_max(E XX') ≍ pμ²` e `λ_min(E XX') ≍ v/(pμ²)`. `Λ` entra
   na calibração (passo 1) e em `120Λ`; `κ_1` entra em `γ`. O termo principal
   do Corolário 11 escala como `Λ γ^{−2s/(2s+1)}` (o `Λ` de `η` se cancela
   com o de `C_λ`), isto é como `p^{1+2s/(2s+1)}` neste exemplo. Com
   `X_ℓ`, `ℓ ≥ 2`, centradas, `κ_1` e `κ_2` não dependem de `p`. A
   Observação 2 (`derivations/08-blocos.tex:458`), com a calibração pivotal,
   tira `Λ` do passo 1, mas não de `120Λ`.
3. *`κ_1` com `X` correlacionadas.* Não há mecanismo novo: `κ_1` é o
   `λ_min(E(XX'|U))` da Hipótese, e cai com `p` se a correlação o fizer.

Resposta: com as constantes da Hipótese fixas, não se degrada; mas fixá-las
com `q` crescente exige uma lei conjunta de `U` com densidade limitada em
`[0,1]^q` uniformemente, o que exclui o caso produto não uniforme, e com `p`
crescente exige `E(XX'|U)` bem condicionada uniformemente, o que a
centralização das `X_ℓ` dá e o desenho não centrado não dá.

## 3. Conclusão

**Conjectura (Corolário 11 com `p_n`, `q_n`).** Sob as Hipóteses 1 a 5 do
manuscrito com `σ`, `B_X`, `c_U`, `C_U`, `κ_1`, `κ_2`, `C_g`, `s`, `π`,
`ϱ̄` e `α` fixos, `p = p_n`, `q = q_n`, `|𝒮| = |𝒮_n| ≥ 1`, `s' > s/(2s+1)`,
`J_n = ⌈c log_2 n⌉` na janela `s/((2s+1)s') ≤ c < 1` e

    p_n q_n 2^{J_n} log(p_n q_n 2^{J_n}) / n → 0   (isto é, p_n q_n = o(n^{1−c}/log n)),

vale, com `r_n = n^{−2s/(2s+1)}(log n)^{(2/π−1)_+/(2s+1)}`,

    ‖f̂ − f‖²_n = O_p( |𝒮_n| r_n + p_n/n ),
    Σ_{ℓ,m} ‖ĝ_{ℓm} − g_{ℓm}‖²_{L_2[0,1]} = O_p( |𝒮_n| r_n ).

Sem `log(p_n q_n)` na taxa: a condição põe `d < n`, e o `log` da união cabe em
`b_n` (§2(b)). O que a cadeia sustenta **como está escrita**, lendo cada
constante, é mais fraco: `O_p(p_nq_n r_n + (p_nq_n)² n^{−2cs'} + p_n/n)`,
que só dá `O_p(p_nq_n r_n)` com `c` acima do canto da janela e
`p_nq_n ≲ n^{2cs' − 2s/(2s+1)}`.

O que falta para deixar de ser conjectura:

1. *Lema 15 com `|𝒮|`* (passo 7): reescrever a última linha da prova; é uma
   frase.
2. *Viés com `κ_2C_U|𝒮|`* (passo 8): escrever a conta da §2(a), que troca a
   cota do Corolário 1 de E1.3; é preciso ler o `02` para ver se o `(pq)²`
   não é usado em outro lugar (a versão em norma do sup, por exemplo).
3. *Hipótese B com `p_n`, `q_n`* (passos 2 e 3): `C_λ` com `log(1/α)` no
   lugar de `log(2pq/α)`, usando `|𝒢_n| < n`; e `P(𝒜_n) → 1` sob a condição
   do cartão, que já é a da Prop. 3(iv) e do Lema 6 com `p`, `q` livres.
4. *Os termos dos níveis*: `σ²p_n/n` em `f̂` e no `ĉ`; o `ĉ` do Corolário 10
   passa com `‖ĉ − 𝐜‖²_2 = O_p(|𝒮_n|r_n + p_n/n)`.
5. *Opcional, para (c)*: um `γ` do complemento de Schur com concentração
   própria, que trocaria `c_U` conjunta por cotas marginais com `U` de
   coordenadas independentes.

O que um `derivations/check/08b-constantes-pq.R` deveria medir (só a
especificação; forma densa, `n ≤ 200` e `J ≤ 3` primeiro, como em
`instrucoes.md` §5):

- **A.** `R_𝒢(θ*; η)` exato, numa grade de `η`, para `θ*` de Besov com
  `|𝒮| ∈ {1, 2}` blocos ativos entre `pq ∈ {2, 4, 8, 16}`, contra a cota com
  `|𝒮|` e a com `pq`: a razão à primeira deve ficar `≤ 1` e constante em `pq`.
- **B.** `E‖𝐛‖²_n` por Monte Carlo (`n` grande, `J ∈ {2, 3, 4}`), com
  `|𝒮|` fixo e `pq` crescente, contra `κ_2C_U|𝒮|C_g²(1−2^{−2s'})^{−1}2^{−2Js'}`
  e contra `𝓑_J²`: deve ser plano em `pq` e abaixo da primeira.
- **C.** `λ_min(Σ_Ψ)` por quadratura e `λ_min(Σ̂)`, `γ̃` por réplica, em
  `q ∈ {1, …, 6}` com marginais `1/2 + u` independentes: `λ_min(Σ_Ψ)·q`
  aproximadamente constante, `γ̃` plano em `q`, `c_U = 2^{−q}` muito abaixo
  dos dois.
- **D.** `κ_1`, `κ_2` e `γ̃` em `p ∈ {2, 4, 8}` com `X_ℓ = μ + η_ℓ`, `μ ∈ {0,
  1/2}`: plano com `μ = 0`, `κ_1 ≍ 1/p` e `κ_2 ≍ p` com `μ = 1/2`.
- **E.** A calibração: `max_G ‖(B̃'ε/n)_G‖_2/λ̄_{0,G}` e a cobertura de `ℰ`
  em 200 réplicas, com `pq` de `2` a `n/2^J`, e `(λ^𝒢_{n,1})²n/(σ²b_n)`
  contra `16{2B_X²C_U + Λ(1 + ½log(1/α))}`: deve ficar abaixo, plano em `pq`.
- **F.** (rodada, não conferência) `‖f̂ − f‖²_n/(|𝒮_n|r_n)` pelo
  `wafc_kp_groups(balanced = TRUE)` em `n ∈ {250, 500, 1000}`, com
  `p_nq_n ≍ n^{1/4}` e `|𝒮_n|` fixo e crescente: a razão deve ficar limitada;
  custo a medir antes, com o aviso do autor.
