# Auditoria E11.1c de `derivations/10-termo-polinomial.tex` (E11.1b)

Feita em 2026-12-07, em contexto novo, sem ter escrito a derivação (D136).
Lidos: o `10` inteiro; do `07`, os Lemas 11 e 12 (`lem:pontual`, `lem:ordem`);
do `02`, a Proposição 2; do `04`, o Teorema 1, os Lemas 4 a 6 e os Passos 1 a
6 da prova; `macros.tex`; `wafc_legendre`. Conferência:
`derivations/check/10-termo-polinomial.R` (P1 e P2, OK, 14 s).

Classes: **B** bloqueia o suplemento; **E12** corrigir antes da E12;
**C** cosmético.

## Veredito

Nenhum erro na matemática que sustenta os enunciados de ordem. Um erro de
constante (Proposição 10(v), **E12**), um erro de conta na Observação 5
(**E12**) e uma proposta substantiva que muda a leitura da Observação 5 e do
Corolário 17 para `d ≥ 2` (pergunta ao autor). Nada **B**.

## Os cinco pontos do cartão

**(a) Lema 19(ii): correto.** A potência truncada que anula todas as
wavelets nos inteiros põe a B-spline `M` em `V_0`. A identidade
`C(z²)((1+z)/2)^{N−r−1}𝓛(z) = C(z)` sai legitimamente: `φ̂` é inteira e não
nula, os dois lados são polinômios trigonométricos e coincidem fora de um
discreto, e dividir por `((1+z)/2)^{r+1}` é lícito no anel dos polinômios de
Laurent, que é domínio. Os expoentes extremos se somam porque os
coeficientes extremos se multiplicam. Daí `r = N − 1` e `𝓛` monômio, e então
`cos^{2N} + sin^{2N} = 1` em `π/2` dá `2^{1−N} = 1`, falso para `N ≥ 2`.
A P1 confirma: `K_r = 0,0476, 0,00513, 0,00208, 0,0121` (`r = 0..3`),
de 690 a 3300 vezes o erro de quadratura. Fica o `[VERIFICAR]` das seções
de Daubechies (1992).

**(b) Proposição 10(iv): correta.** `H` comuta com a projeção sobre `𝒟`
(as imagens de `Mᵀ` são invariantes por `MᵀM`), logo
`vᵀHv = ‖v_⊥‖² + v_∥ᵀHv_∥ ≥ ‖v_⊥‖² + μ_J‖v_∥‖²`, sem termo cruzado. A cota de
`‖v_S‖₁²` e o mínimo `κ_1c_U min{1/2, s_0μ_J/(2A_d²pqd)}` conferem. O Passo 5
do `04` usa `γ̃` para a predição e para `‖v‖₁` num único lugar, o Caso 1:
`‖v_S‖₁ ≤ √s_0 ‖B̃v‖_n/√γ̃`, no cone que o próprio caso produz. Como
`vᵀΣ̂_{B|A}v = ‖B̃v‖_n²`, a troca por `φ̂` é exata. O Caso 2 não usa `γ̃`,
salvo para `‖v‖₂`, que o arquivo exclui. Duas lacunas **C**:
- a finitude de `A_d` cita a Proposição 9(iv), mas precisa da cota
  **superior** uniforme `‖Q_Jρ‖² ≤ λ_max(Γ)‖c(ρ)‖²2^{−J}`. Ela está na
  identidade da prova de (iv), não no enunciado (que é sobre o mínimo);
- `φ²(S)` populacional não é definido. Fica implícito: a mesma
  expressão, com `Σ_{B|A}`.

**(c) Proposição 10(v): a constante `C_A` está errada (E12).** Na
expansão em três diferenças, o termo `x̂ᵀ(Σ̂_AA⁻¹ − Σ_AA⁻¹)ŷ` vale
`√m_A c_× · 2m_Aε/(κ_1c_U)² · √m_A(c_× + ε)`, com `m_A²` e não `m_A`. O certo é
```
C_A = 1 + m_A{(3c_× + 2ε)/(κ_1c_U) + 2 m_A c_×(c_× + ε)/(κ_1c_U)²}.
```
O contraexemplo usa `m_A = 50`, `κ_1c_U = 1`, `c_× = 0,5`,
`Δ_AA = ε·11ᵀ` e `ε = 0,9/(2m_A)`, com as duas Grams definidas positivas.
A diferença medida é 3,88; a cota impressa dá `C_Aε = 0,92`, e a
corrigida, 12,1. O teste é de dez linhas de R e não foi versionado, porque o
cartão não o pede. `C_A`
continua sem depender de `J` nem de `n`, de modo que o Corolário 17(ii) não
muda.

**(d) Observação 5: o mecanismo é do estimador, mas o estimador é o desta
parametrização.** Duas partes.
1. *O mecanismo é real (não é da prova).* O argumento é o viés de
   encolhimento do `ℓ_1` ao longo de uma direção quase nula do desenho
   perfilado. Nessa direção as coordenadas penalizadas carregam massa `ℓ_1`
   limitada, que a coluna livre pode absorver a custo `μ^{(a)}`. Mover-se
   `t` nessa direção baixa a penalidade em `λt⟨z,e_a⟩` e custa `μ^{(a)}t²`.
   O resultado é `min{λ²/μ^{(a)}, μ^{(a)}⟨θ*,e_a⟩²}`, como escrito. É o
   fenômeno conhecido do LASSO com desenho correlacionado (Dalalyan, Hebiri
   e Lederer, 2017, *Bernoulli* 23, 552–581, [VERIFICAR]). Segue sendo
   heurística: faltam as partes (a) a (c) que o próprio arquivo lista.
2. *Erro de conta (E12).* O texto diz que
   `max_x min{1 − x, max(1 − 3x, 3x)} = 3/4`, mas esse máximo vale 1, com
   `x → 0` (`0,9997` na grade). O termo de viés tem de entrar:
   `max_x min{1 − x, max(1 − 3x, 3x), 2s'_d x}`. Ele vale `3/4` só para
   `3/2 ≤ s'_d ≤ 9/2`; acima disso vale `2s'_d/(2s'_d + 3)` (`0,769` com
   `s'_d = 5`). Com `N = 4` (D15), `s'_d ≤ 4`, e o quadro do arquivo
   sobrevive. A condição "desde que `s'_d ≥ 3/2`" precisa de
   "e `s'_d ≤ 9/2`".
3. *Proposta (pergunta ao autor).* A perda é da escolha das colunas livres,
   não do "termo polinomial com `ℓ_1`". Basta trocar as colunas livres
   `P_k` por `q_k = Q_J B_k/‖Q_J B_k‖`, `k = 1..d`, com os Bernoulli.
   - *O que se mantém.* O espaço gerado com `W_J` é o mesmo
     (`𝒫⁰_d ⊕ W_J`), e com ele o viés `2^{−J(2d+1)}`. A integral continua
     zero.
   - *O que muda no desenho.* As `q_k` são ortogonais a `W_J`. Para
     `2^J > L − 1`, o Lema 19(i) dá `q_k ∝ ṽ_{k−1}` exatamente, de modo que
     a Gram do bloco é `diag(Γ̄_d, I)`, com `Γ̄_d` a Gram normalizada de
     `ṽ_0..ṽ_{d−1}`, que não depende de `J`. A P2 mede `0,4713` com `d = 2`,
     constante em `J = 3..9`.
   - *O que se ganha.* `λ_min(Σ) ≥ κ_1c_U λ_min(Γ̄_d)`, e `R_J ≍ 2^J`
     continua valendo, porque `‖Q_J B_k‖_∞ ≲ 2^{−J(k−1)}` e, normalizada,
     a coluna fica em `2^{J/2}`. O Teorema 1(ii) e o Teorema 2 de E1.6
     dariam então `(log n/n)^{2s'_d/(2s'_d+1)}` para todo `1 ≤ d ≤ N − 1`:
     `5/6` com `poly = 2` não periódica, e `8/9` sem perda na periódica.
   - *O que exige.* Com `d ≥ 3` a base tem de ser Bernoulli (ou
     triangular nela), não Legendre: `P_3` mistura `B_3` e `B_1`, e as `Q_J
     P_k` normalizadas degeneram.
   - *Onde mexe.* `wafc_legendre` e o desenho (subtrair
     `Π_J B_k = Σ M_{k,jk}ψ_{jk}`, uma matriz fixa por `(J, filtro)`), além
     do Corolário 17, da Observação 5 e da Parte 4 do `10`.

   É um esboço de prova, não prova.

**(e) Lema 20(iv): correto.** `E_{J,d}(g)² = min_ρ ‖Q_J(g − ρ)‖²` vale com
igualdade: `g − ρ ⊥ 1`, e projetar em `W_J` é projetar em `V_J`. A parte
interior de `Q_J(g − ρ)` não depende de `ρ`, porque `Q_Jρ` é nulo no
interior para `2^J > L − 1`. `ρ ↦ y` é bijeção pelo Lema 18. O resto
`O(2^{−J})` dentro da norma também não depende de `ρ`. A distância a um
subespaço fixo de dimensão finita é 1-Lipschitz, e o limite passa. O
`+O(2^{−J})` fora da norma é o quadrado da parte interior reescalada
(`O(2^{−J/2})` em norma), coerente com o texto.

## Os demais resultados

| Resultado | Veredito | Achado | Classe |
|---|---|---|---|
| Lema 18 | correto | conferido, inclusive `P_1 = 2√3B_1`, `P_2 = 6√5B_2` | — |
| Lema 19(i), (iii) | correto | — | — |
| Observação 1 | correto | a Haar (`L − 2 = 0`) é o caso de exceção, como dito | — |
| Proposição 9(i)–(iv) | correto | (ii) se apoia no Lema 1(ii) e na Proposição 1(b) de E1.2, fora da lista de leitura; P2: inclinações −1,000 e −2,999, `λ_min(G)/μ_J` de 0,519 (`J = 3`) a 0,500, `μ_J` = o previsto pelo Lema 19(i) a `1,5·10⁻³` | — |
| Observação 2 | correto | Ostrowski aplicado a `DΓD` com `S = D` não separa as ordens; aplicado a `Γ^{1/2}D²Γ^{1/2}` (semelhante a `DΓD`), dá o que se afirma. Dizer qual | C |
| Lema 20(i), (ii) | correto | — | — |
| Lema 20(iii) | correto com lacuna herdada | os interiores herdam o esboço da Proposição 2 de E1.3, como o arquivo diz | — |
| Observação 3 | correto com imprecisão | com `d > m + 1`, `π_g` pede `δ_a` com `a > m`, que não existem para `g ∈ C^s`; vale com `π'` de (ii), que é o que a prova usa | C |
| Proposição 10(i) | correto | — | — |
| Proposição 10(ii) | correto com lacuna | o Lema 4 pede o posto **amostral** de `A^{(d)}`, `p(1+qd)`. Ele vale no evento `λ_min(Σ̂_AA) ≥ κ_1c_U/2` de (v); dizer isso. A constante de `‖θ*‖₁` do enunciado omite a dos níveis com `2^j ≤ L − 1`, que a prova tem. Os Lemas 5 e 6 "veem" `B̃ = M_A B`, que mudou; valem porque `‖B̃_a‖_n ≤ ‖B_a‖_n` | C |
| Proposição 10(iii) | correto com lacuna | na Proposição 3(iv) de E1.4, além de `γ`, troca-se `κ_2C_U` por `2κ_2C_U` (`λ_max(Σ)`, Observação 2) | C |
| Proposição 10(iv), (v) | ver (b), (c) | erro de `C_A` | E12 |
| (eq:eps-n) | correto | o `≍` esconde o termo `M_J log/n` do Bernstein, desprezível sob a condição dada | — |
| Corolário 17(i)–(iii) | correto | conferi as condições `s'_d > d − 1/2` e `s'_d > d`, os balanços e o quadro (1/2, 3/4, 5/8, 8/9; 8/9, 8/9, 8/11) | — |
| Observação 4, Parte 4 | correto | 3, 9, 15, 93 colunas; 0,003 a 0,372; fator 6,2 a 10,3 | — |
| Observação 5 | ver (d) | | E12 |

## Notação

Colisões com `docs/notacao.md` (registradas no §12 de lá):
- `μ_J`, que já é o fator de inflação da calibração (§10, D52). Trocar;
- `d`, que é o número de colunas penalizadas no E1.5 (`log(2d/α)`);
- `ν_d` e `κ_d` contra `ν_{ℓm}` (§9) e `κ_{1,2}` (§4);
- `K_r` contra `K = |𝒦|`, `M` contra `M = |𝒞|`, e `C_A` contra `c_A`.

Dentro do próprio arquivo:
- `φ̂` é ao mesmo tempo a transformada de Fourier (Lema 19) e a
  compatibilidade (Proposição 10);
- `M` é ao mesmo tempo a B-spline e a matriz;
- `π_g` convive com a integrabilidade `π`, e `a_r` com o índice fino `r`
  de Besov, ambos no Lema 20(iii).

Todas **C**, mas `μ_J` e `d` precisam ser trocados antes de o `10` ir ao
supp.
