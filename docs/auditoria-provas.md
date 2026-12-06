# Auditoria das provas (E10.4): lista única

Junção das partes `docs/auditoria/E10.4a.md` a `E10.4e.md` (E10.4j). Cada dúvida aparece uma vez; as
repetidas viram uma linha com todas as ocorrências e a parte de origem entre colchetes.

Contagem. Nas partes: a 15 (1 erro, 5 lacunas, 9 imprecisões), b 8 (0, 2, 6), c 13 (0, 1, 12),
d 13 (1, 3, 9), e 21 (1, 4, 16); 70 ao todo (3 erros, 15 lacunas, 52 imprecisões). Fundidas: 12
ocorrências em 9 linhas. Na lista: 58 linhas das partes (3 erros, 11 lacunas, 44 imprecisões) e 2 das
conferências cruzadas (a) e (c), "conferido, certo"; a (b) entrou na lacuna L2.

Os três reparos de maior impacto:
1. E1, o `α` fixo trocado por `ε/4`: atinge todos os `O_p` dos Theorems 1 e 3 e dos Corollaries 1 a 3.
   O reparo B fica de pé com a folga do traço (C2), que vale para os blocos e para o lasso.
2. L2, a uniformidade do Corollary 3(ii) sob a Assumption 6: as provas a dão só para `Δ`.
3. L1, o posto de `A`: o Theorem 2 e a Proposition 3 precisam de enunciado condicional.

Ordem de leitura sugerida para a E12.5: (1) E1 e C2 com a convenção de `supp-S06-rates.tex:13-16`,
porque a escolha entre A, B e C (pergunta 85) muda o texto da S6, da S7 e da S8 e deve vir antes de
qualquer redação; (2) o Theorem 2 e a S5 (L1, E2, L5), base de tudo; (3) a S7 e os Corollaries 2 e 3
(L2, L7, L8); (4) a S8 (E3, L9 a L11); (5) as imprecisões, que são redação e podem ir por arquivo.

## Erros

E1. erro (b, c, e: lacuna; d: erro) · `ms-3-theory.tex:69-70` (α fixo em (3.1)); `supp-S06-rates.tex:13-16`, `:210`, `:452`, `:515`, `:666-667`, `:986-993`; `supp-S07-recovery-block-structure-thresholding.tex:193`; `supp-S08-coordinatewise-lasso.tex:871`, `:534` · As provas de `O_p` tomam `α = α' = α'' = ε/4`, mas `α` está no estimador ((3.1) e `λ_n`): prova-se `O_p` para uma família indexada por `ε`, não para o estimador fixo; com `α` fixo só `P(T_w) ≥ 1−α`. Atinge os Theorems 1 e 3, os Corollaries 1, 2(i)-(ii) e 3, a Proposition 3, as Propositions S6.1 e S6.2 e todos os `O_p` da S8; o Corollary 2(iii) fica certo. Reparo (pergunta 85 do `ESTADO.md`): (A) `α = α_n → 0` com `log(1/α_n) = O(log n)` em (3.1), sem mudar as taxas; (B) `α` fixo, com a folga da penalidade: a do traço (C2 abaixo; para o lasso, e: D2) ou a de `Λ` (b, c), que sozinha exige `log #𝒢_n → ∞`; (C) enfraquecer o Corollary 2(i)-(ii) para probabilidade `≥ 1−α−o(1)`. Decisão do autor. [b1, c1, d1, e lacuna 1]

E2. erro (só de constante) · `supp-S05-oracle-inequality.tex:197` (enunciado em `:183`) · Lemma S5.3: `sup abs(ψ^per_jk) ≤ 2^{j/2}‖ψ‖∞` é falso nos níveis com `2^j` menor que o suporte (as translações se sobrepõem); `R'_J` é falso para `J ∈ {1,2}` (N = 4, 6, 8) e `J ∈ {1,2,3}` (N = 10). Reparo: `R'_J → B_X²C_ψ2^J` com `C_ψ = sup 2^{-j}abs(ψ^per_jk)²` (a de `ms-3-theory.tex:215`), ou "para `2^J` maior que um múltiplo do suporte"; `P(s_max² ≤ 2B_X²C_U) → 1` fica intacta. [a1]

E3. erro (a conclusão vale) · `supp-S08-coordinatewise-lasso.tex:508` · Lemma S8.1: `Σ_{ℓ<ℓ_ε}2^ℓ ≤ 2^{ℓ_ε}` é falso para `ℓ_ε` não inteiro (`ℓ_ε = 2,1`: 7 > 4,29). Reparo: convexidade em `g = ⌈ℓ_ε⌉−ℓ_ε`, as duas somas `≤ 2^{ℓ_ε}{2^g + r^g/(1−r)} ≤ A_{s,π}`; "the sum is" da cauda vira `≤`. A S6 não repete o passo (C1). [e erro]

## Lacunas

L1. lacuna · `ms-3-theory.tex:279`, `:287-288`, `:428`; `supp-S05-oracle-inequality.tex:97-104`, `:228-229`; `supp-S06-rates.tex:193`, `:211` · `A` é aleatória: o Lemma S5.2(i) condiciona em `(X,U)` e precisa de `M_A`, que só existe com posto `p`, e o enunciado do lema não pede o posto; com covariáveis discretas, `P(T_w) ≥ 1−α` incondicional fica indefinido. Na Proposition 3 e na S6.1 não há `κ_1, c_U`, e o posto não sai de `ESig` (nos Theorems 1 e 3 sai, `supp-S06-rates.tex:52`). Reparo: "conditionally on `(X,U)`, on `{rank A = p}`, `P(T_w | X,U) ≥ 1−α`", o posto no Lemma S5.2; na Proposition 3, "almost surely" ou "on an event of probability tending to one", intersectado na linha 211. [a2, b2]

L2. lacuna (conferência b) · `ms-3-theory.tex:700-710` (Corollary 3(ii)); `supp-S07-recovery-block-structure-thresholding.tex:230`; `supp-S08-coordinatewise-lasso.tex:828-855` · O Corollary 3(ii) usa a Assumption 6 (componentes que mudam com `n`) e as taxas de `Σ‖ĝ−g‖²` e `‖f̂−f_{J_n}‖_n²`, mas a uniformidade sobre a classe só é argumentada para `Δ` (S7:184-186; S8:850-855). A prova do Corollary S8.2 dá a uniformidade só em `Δ`: para `ΣΔ_b²` ela sai numa linha do display de `‖v‖₂²`, no mesmo evento; para `‖f̂−f‖_n` faltam dois eventos, `λ_max(Ĝ) ≤ Λ` (a prova só intersecta `λ_min ≥ γ/2`) e `‖P_Aε‖_n² ≤ σ²p/(nα'')` (a mesma falta de L10). Reparo: chunks, `ΣΔ_b² ≤ 2‖v‖² + 2pqC_g²(1−2^{−2s'})^{−1}2^{−2J_n s'}` com (S7.2) e `‖f̂−f_{J_n}‖_n` pelo Theorem 2(iii); lasso, no Corollary S8.2 trocar `{λ_min ≥ γ/2}` por `ESig`, juntar o evento de Markov e escrever as duas cotas, que só dependem das constantes da Assumption 5. [d2; conferência b]

L3. lacuna · `ms-3-theory.tex:336-338` · A pivotalidade de `λ0_G` vem de `Ψ̃_G ⪯ Q_G`, que só vale com `X_1 ≡ 1` entre as colunas de `A` (`supp-S05-oracle-inequality.tex:360-368`). Reparo: "when the constant covariate is among the columns of A". [a4]

L4. lacuna · `ms-3-theory.tex:239-242` · O limiar `pq > n^{1/2}` não tem razão (o requisito é `pq2^J log(pq2^J)/n → 0`, `:222`), e o fator `s_0²` de Bühlmann e van de Geer (Cor. 6.8) não foi conferido; pela §5 é conjectura. Reparo: dar a conta ou "if `pq2^J log(pq2^J)` were not `o(n)`"; conferir a referência. [a5]

L5. lacuna · `supp-S05-oracle-inequality.tex:391-394` · Corollary S5.1 com `pen_w`: passar de `2max λ0_G` a `λ^𝒢_1` exige o evento do Lemma S5.2(ii), não mencionado. Reparo: `η_1` com `2max λ0_G`, ou "on the event of Lemma S5.2(ii)". [a3]

L6. lacuna (pequena) · `supp-S05-oracle-inequality.tex:309-311` · Média zero e variância `≤ σ²` dos erros sem razão. Reparo: "by the expansion of the moment generating function bound of Assumption 1 at t = 0". [a6]

L7. lacuna · `supp-S07-recovery-block-structure-thresholding.tex:219` · "depends on the components only through the constants of Assumption 5" sem apontar o display; o comparador do Theorem 1 depende das componentes. Reparo: citar a linha da prova do Theorem 1 na S6 e o Lemma 3. [d3]

L8. lacuna · `supp-S07-recovery-block-structure-thresholding.tex:188` · A ordem de `Δ̄^𝒢_n` omite o termo `64B²_{J_n}/(α'γ)`, e "≍" deve ser "`≤ cρ²` para todo `n ≥ 3`" (o Corollary 2(iii) afirma para todo `n`, `ms-3-theory.tex:633`). Reparo: uma oração pelo segundo display do Lemma 2; `sup_n` finito (d: C8). [d4]

L9. lacuna · `supp-S08-coordinatewise-lasso.tex:422` · O Corollary S8.3 supõe `2^J log d/n → 0` "implied by Proposition 2(ii)", mas usa `{λ_min(Ĝ) ≥ γ/2}`, que exige o requisito mais forte. Reparo: supor o requisito da Proposition 2(ii). [e]

L10. lacuna · `supp-S08-coordinatewise-lasso.tex:437` · "Intersect four events": falta o quinto, `{‖P_Aε‖_n² ≤ σ²p/(nα'')}`. Reparo: acrescentá-lo (vale também para L2). [e]

L11. lacuna · `supp-S08-coordinatewise-lasso.tex:549` (enunciado `:111`) · `P(s_max² > 2B_X²C_Uμ_J) ≤ 1/d` não vai a zero com `J_n` limitado, e a Proposition S8.1 com `λ_n^+` vale "for every sequence J_n". Reparo: Lemma S5.3 nas subsequências limitadas, ou exigir `J_n → ∞`; alinhar com a Proposition S8.2(i) (`:178`, `2^{J_n} ≤ n²`) e com I21. [e]

## Imprecisões: corpo (`ms-3`)

I1. `ms-3-theory.tex:301-304` · A esperança condicional e a triangular de (iii) estão "on the event `T_w`". Reparo: "(iii) always, ...". [a7]
I2. `ms-3-theory.tex:280` · "let the weights not depend on the responses" não é usada. Reparo: tirar, ou dizer onde se usa. [a8]
I3. `ms-3-theory.tex:341-342` · "of smaller order ... whenever `p ≲ #Ḡ log n`": com `≲` é no máximo a mesma ordem, e o `log n` só vale no regime da Seção 3.3. Reparo: "of no larger order ... (smaller if `p = o(...)`), in the regime of Section 3.3". [a10]
I4. `ms-3-theory.tex:211-214` · Sob independência as cotas só são atingidas se `κ`, `c_U`, `C_U` forem os autovalores extremos dos fatores. Reparo: "the extreme eigenvalues of `Σ` are products of those of the two factors". [a11]
I5. `ms-3-theory.tex:324`, `:338` · "Lemma S5.2" e "Remark S5.2" escritos à mão. Resolvida: `supp_7.aux` dá `lem:calib-blocks` = S5.2 e `rem:white` = S5.2; nada a fazer. [a14]
I6. `ms-3-theory.tex:504-507`; `supp-S06-rates.tex:1040-1042` · "no comparator does better than `λ^𝒢_1`": só se prova para o comparador truncado e para a cota. Reparo: "neither `β*` nor the truncated comparator does better". [c2]
I7. `ms-3-theory.tex:551` · "Theorem 2(iii)": a cota vem de (ii) e (iii). [c3]
I8. `ms-3-theory.tex:718`; `supp-S07-recovery-block-structure-thresholding.tex:140-141` · `4Λ/γ` é o dobro da cota do número de condição (`2Λ/γ`), e o display do Lemma S7.2(iii) tem `2λ_max/λ_min`. Reparo: reescrever as duas frases. [d7]
I9. `ms-3-theory.tex:690`, `:106`, `:648`; `supp-S08-coordinatewise-lasso.tex:72`; `supp-S07-recovery-block-structure-thresholding.tex:228` · `r_n` é taxa ao quadrado no Theorem 1, raiz no Corollary 3 e outra taxa na S8. Reparo: renomear (por exemplo `ρ_n`, como no Corollary S8.2). [d8, e]
I10. `ms-3-theory.tex:681` · "costs at most its norm": o custo é o quadrado. [d11]
I11. `ms-3-theory.tex:176`, `:206`; `supp-S06-rates.tex:213`, `:979`, `:1065` · O Lemma 2 e a Proposition 2(i) estão enunciados sob as Hipóteses 2 a 4 inteiras, e a Proposition 3 e a S6.2 só têm as metades de cima. Reparo: enunciar o Lemma 2 e a metade de cima da Proposition 2(i) só com `B_X`, `κ_2`, `C_U`. [b6, c7]
I12. `ms-3-theory.tex:302-303`; `supp-S05-oracle-inequality.tex:306-308`, `:318-320`; `supp-S08-coordinatewise-lasso.tex:395`, `:478` · A decomposição `f̂−f = (B̃v̄ − M_A b̄) + P_Aε` é ortogonal, e as constantes ficam frouxas (S5: `3·64, 60, 3 → 128, 34, 1`; S8: 4, 20, 24, 48, 120); em `:478` a prova do Lemma S8.3 cita a propriedade errada do Step 2. Opcional; decisão do autor (mexe na S6). [a12, e]
I13. `ms-3-theory.tex:626`; `supp-S07-recovery-block-structure-thresholding.tex:6`, `:28-29`, `:204` · `ν_min` sem valor com `𝒮` vazio. Reparo: `ν_min = ∞` (como `ms-3-theory.tex:614`), tirar a divisão de `:204`, e "when 𝒮 is nonempty" no limiar. [d6]

## Imprecisões: suplemento

I14. `supp-S05-oracle-inequality.tex:354-355` · "`W̄` becomes `q_max W̄` in parts (ii) and (iii)": é (ii) e `eq:oracle-min-blocks`, e (i) muda de norma. [a9]
I15. `supp-S05-oracle-inequality.tex:23`, `:39-42` · `ϱ² ≤ 3`; o sup é 2. Opcional. [a13]
I16. `supp-S05-oracle-inequality.tex:140-142`; `supp-S06-rates.tex:662`, `:676`, `:682`, `:708`, `:714` · Referências externas não vistas na fonte: Hsu, Kakade e Zhang (2012, Thm 2.1, matriz quadrada ou `m×n`), Donoho e Johnstone (1998, Thm 5), Cai (1999, Thm 4), Klopp e Pensky (2015, Thm 1, eqs. 3.6, 3.7, 3.14), Tsybakov (2009, Thm 2.12(iv)), Lounici et al. (2011, Assumption 3.1, Lemma 3.1); `[VERIFICAR]` até a conferência. [a15, c13]
I17. `supp-S06-rates.tex:141-143` · "attained" só se `b` divide `2^j`. Reparo: "up to a factor at most `2^{ϑ_π}`". [b3]
I18. `supp-S06-rates.tex:396`, `:433`; `supp-S08-coordinatewise-lasso.tex:541`, `:577` · `≍` onde a prova dá só `≲`. [b4, e]
I19. `supp-S06-rates.tex:119`; `supp-S07-recovery-block-structure-thresholding.tex:233` · O evento é `ESig` da S1, não "Proposition 2(ii) with t = γ/2" nem "the proofs of Theorems 3 and S8.2". [b5, d10]
I20. `supp-S06-rates.tex:407` · Falta conferir `2^{J_n} ≤ n²` em (iii)(a). [b7]
I21. `supp-S06-rates.tex:991-993`, `:968-970` · "for every sequence `J_n`" com `λ^{𝒢+}`. Reparo: "with `2^{J_n} ≤ n²`"; ver L11. [c4]
I22. `supp-S06-rates.tex:994` · (ii) não diz que `𝒢` é a partição da Seção 2.3 com parâmetro `b`. [c5]
I23. `supp-S06-rates.tex:1004-1005`, `:1124` · Em `s = 1/2`, `π = 1` a Hipótese 5 exclui o par. Reparo: "if `s = 1/2` and `π > 1`". [c6]
I24. `supp-S06-rates.tex:729`, `:701`, `:805` (e `supp-S01-notation-objects.tex:8`) · `Σ = E(ZZᵀ)` é `n×n`. Reparo na S1: `E(Z_1 Z_1ᵀ)`. [c8, a pergunta 4]
I25. `supp-S06-rates.tex:677-679` · O que fica acima é a taxa provada para o lasso, não o seu risco. [c9]
I26. `supp-S06-rates.tex:590-593` · `ℱ(s,π,C_g)` sem `s' > 0`. Reparo: restringir. [c10]
I27. `supp-S06-rates.tex:1153-1154` · A razão só serve para `η = 1`. Reparo: "because `η ≥ 1` and ...". [c11]
I28. `supp-S06-rates.tex:610` · Sugestão: `min(B_X², κ_2)` em `ζ_n²` e `r_low²`. [c12]
I29. `supp-S06-rates.tex:487`; `supp-S07-recovery-block-structure-thresholding.tex:171`; `supp-S08-coordinatewise-lasso.tex:738`, `:846` · `(x+y)² ≤ 2x²+2y²` onde Pitágoras dá igualdade (S7: 256, 32, 1). Inócuo. [b8, d5, e]
I30. `supp-S07-recovery-block-structure-thresholding.tex:183` · O Corollary 2(iii) se prova nesse e no parágrafo seguinte. [d9]
I31. `supp-S07-recovery-block-structure-thresholding.tex:84` · `f̂` não definido no Lemma S7.2(iii). [d12]
I32. `supp-S07-recovery-block-structure-thresholding.tex:53` · "does not extend below": "at or below". [d13]
I33. `supp-S08-coordinatewise-lasso.tex:414` · O cone volta só no primeiro caso do Step 5. [e]
I34. `supp-S08-coordinatewise-lasso.tex:27` · `λ_0` é aleatório: "on `{λ ≥ 2λ_0}`, `P(𝒯 | X,U) ≥ 1−α`". [e]
I35. `supp-S08-coordinatewise-lasso.tex:113` · Falta "and `2^{J_n}J_n/n → 0`". [e]
I36. `supp-S08-coordinatewise-lasso.tex:772` · Intersectar `𝒯`, `ESig` e o evento do Lemma S5.3. [e]
I37. `supp-S08-coordinatewise-lasso.tex:231` · `π(s+1/2) > 1` equivale a `s' > 0`, já na Assumption 5. [e]
I38. `supp-S08-coordinatewise-lasso.tex:495` · `π = ∞` não se lê na Markov; uma frase (`A = 2`). [e]
I39. `supp-S08-coordinatewise-lasso.tex:720`, `:429` · `L_n` indefinido; constante de `≲` depende de `α`. [e]
I40. `supp-S08-coordinatewise-lasso.tex:757` · "verbatim": remeter a `:806-809`. [e]
I41. `supp-S08-coordinatewise-lasso.tex:257` · O máximo da janela é sempre o segundo termo. [e]
I42. `supp-S08-coordinatewise-lasso.tex:86` · "only while" afirma necessidade sem prova. [e]
I43. `supp-S08-coordinatewise-lasso.tex:466` · `eq:oracle-min` também exige `γ̃ > 0`. [e]
I44. `supp-S08-coordinatewise-lasso.tex:4` · Nota editorial "[k = 4: ...]" no texto da revista. [e]

## Conferências cruzadas

C1. conferido, certo (conferência a) · `supp-S06-rates.tex:92-94`, `:112` · A S6 soma os níveis `≤ x` por `2^{⌊x⌋+1}η/b ≤ 2h`, verdadeiro para `x` não inteiro, e o caso `π ≥ 2` (`:112`, "the same computation") herda o mesmo passo; o passo falso de `supp-S08-coordinatewise-lasso.tex:508` não se repete. A constante 2 é necessária: `max Σ_{ℓ≤x}/h = 1,9985`.

C2. conferido, certo (conferência c) · `supp-S05-oracle-inequality.tex:104-110`; `ms-3-theory.tex:282-284`; `supp-S06-rates.tex:13-16`, `:66-68` · Sim, a penalidade por blocos tem folga para manter `α` fixo. `λ0_G = σn^{−1/2}[{tr Ψ̃_G}^{1/2} + {2‖Ψ̃_G‖ log(#𝒢/α)}^{1/2}]` com `tr Ψ̃_G ≤ #G s_max²`; `λ̄_G` usa `2B_X²C_U` e `Λ`. Duas folgas: (1) a de `Λ` (b, c) exige `log #𝒢_n → ∞` e falha se `J_n → ∞` devagar (`2^{J_n} ≤ b_n` dá `#𝒢_n = pq`; razão 0,949 em `n = 10¹²`); (2) a do traço, fator 2 contra `1+δ` (Lemma S5.3 com `t = δB_X²C_U`, como em e: D2), basta quando `min_G #G → ∞`, o que a convenção da S6 garante (`min #G ≥ min(b_n, 2^{J_n}) − 1`, `b_n = ⌈log n⌉`, `J_n → ∞`): `λ0_G(ε/4) ≤ λ̄_G(α)` assim que `(√2 − √(1+δ))B_X(C_U min #G)^{1/2} ≥ {2Λ log(4α/ε)}^{1/2}`. Acima do teto, a folga análoga em `Λμ` e em `smax-ceiling` (e). Consequência para E1: o reparo B na S6 e na S7 deve usar a folga do traço, com a de `Λ` como reforço.

Conferência numérica: `Rscript /tmp/claude-1000/s/474787230424/scratchpad/e104j-check.R` (R base). (a): 20 000 sorteios por caso, 0 violações da cota da S6, `max total/cota = 0,935 (π ≤ 2)` e `0,930 (π ≥ 2)`. (c): `B_X = C_U = κ_2 = 1`, `γ = 0,5`, `α = 0,05`, `ε = 0,02`, `δ = 0,5`, `pq = 4`; razão `λ̄_G(α)/λ0_G(ε/4)` só com `Λ`: 0,93 a 0,98 (`J_n` da taxa, `n = 10³` a `10¹²`) e 0,92 a 0,95 (`J_n` lento); só com o traço: `≥ 1` a partir de `n = 10⁶` (taxa) e `10⁸` (lento); com as duas: `≥ 1` a partir de `n = 10⁴` (taxa) e `10⁶` (lento).

## Fora das partes

Pergunta 1 da parte a: (3.1) coincide com o Lemma S5.2(ii)-(iii) (`ms-3-theory.tex:79-81` contra `supp-S05-oracle-inequality.tex:104-117`), conferido aqui; a regra da partição foi lida pela parte b (`ms-2-model.tex:132-165`, I17); a forma do objetivo (2.5), com o fator `2λ` de que dependem o Lemma S5.1 e o Step 1, nenhuma parte conferiu.
