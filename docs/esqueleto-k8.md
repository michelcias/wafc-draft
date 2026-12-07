# O esqueleto da `k = 8` e o orçamento de páginas (E12.1)

**Data:** 2026-12-07. **Cartão:** `docs/tarefas/E12.1.md` (opus/high). **Base:** RV1 §4.4, §4.5, §7;
D97, D124, D125, D129, D130, D137 a D155; `numeracao-resultados.md`; `alvo-revista.md` §3, §5, §7; a
estrutura da `k = 7` (`ms_7.aux`, `supp_7.aux`, cabeçalhos de `manuscript/k7/`).
**Esqueleto compilado:** `manuscript/k8-skel/` (classe da SS: o preâmbulo do `ms_7.tex`, 12pt, espaço
duplo). `bash make-skel.sh && bash measure.sh full` refaz tudo; `measure-full.txt` tem as posições.
Pela RV1 (mandato do autor), a aprovação deste plano fica como decisão proposta; o autor revê depois.

## 0. O que foi medido

| Medida | Valor | Como |
|---|---|---|
| Esqueleto completo | **38 páginas** (37,94) | `measure.sh full`, 0 erros, nenhum float grande demais |
| Preenchimento | 234 palavras por página | `measure.sh calib`: 3 000 palavras em 12,84 páginas |
| Prosa real da `k = 7` (§1, §4, §7, com matemática e citações) | ~220 palavras por página | `measure.sh calibk7`, mesma contagem nos dois PDFs (213 contra 225) |
| Rosto (título, resumo de 200 palavras, palavras-chave) | 1,17 | `measure-full.txt` |
| Enunciados do §2 (Proposição 1, Lema 1) com os cabeçalhos | ~1,0 | `measure.sh fixed` |
| Enunciados do §3 (Hipóteses 1 a 6, Teorema 1, Proposição 2, Teorema 2, Observação 1, Corolários 1 e 2) | ~5,6 (±0,2) | `measure.sh fixed` |
| Floats, altura com legenda | T1 0,88; F1 0,53; T2 0,73; T3 0,34; T4 0,73; T5 0,68; F2 0,82 (soma 4,71) | `measure.sh floats` |
| Fecho (Supplementary Materials, agradecimentos com as atribuições dos dados) | 1,15 | `measure-full.txt` |
| Referências (41 entradas, `chicago`) e afiliações | 5,63 (~7,3 entradas por página) | `measure-full.txt` |

Em espaço duplo as tabelas também são de espaço duplo: uma linha de tabela custa ~29 pt. Três painéis
de `n` na Tabela 1 passavam da página por 229 pt, dois por 14 pt; por isso a Tabela 1 ficou com um
painel completo em `n = 1000` e as razões ao `gam.reml` em 500, 1000 e 2000 (item 4).

## 1. Por seção: o que fica, de onde vem, o que sai, as páginas

Páginas medidas no esqueleto (a posição do cabeçalho seguinte; um float conta onde cai). Palavras:
as do preenchimento; a prosa real cabe em ~6% menos (220 contra 234 por página). A E12.2 confere
pela página compilada, não pelas palavras.

| Seção | Alvo RV1 | Medido | Prosa (palavras) | O que fica, de onde |
|---|---|---|---|---|
| Rosto e resumo | (fora) | 1,17 | 200 | `k7/ms-0-front.tex`, reescrito: resumo de ~200 palavras na ordem de R4 (problema, garantia, limiar, computação; predição qualificada) |
| 1 Introduction | 3 | 2,88 | 670 | `k7/ms-1-introduction.tex:1-128` reescrito por R4 (D137): o problema; o que existe (as 13 referências do item 5); o estimador convexo único com garantia; contribuições (1) teoria do desenho aditivo de produtos, cota inferior para `q ≥ 2` com dependência, regime `s/(2s+1) < s' ≤ 1/2`; (2) o limiar como dispositivo geral, provado para o WAFC e mostrado nos concorrentes; (3) a computação. Custo só com muitos blocos |
| 2 Model and wavelet approximation space | 4 | 3,36 | 390, 7 exibições | `ms-2-model.tex:4-62` (modelo, Proposição 1 em 47-55), `:63-119` (base, Lema 1 em 95-108), `:120-190` (estimador) |
| 3 Theory | 8 | 7,82 | 405, 5 exibições | Hipóteses 1-5 (`ms-3-theory.tex:7-49`), Teorema 1 (`:93-115`) com as leituras de `:116-161` em um parágrafo, Proposição 2 (`:204-224`), Teorema 2 (`:277-306`), Observação 1 (`rem:wide`, `:511-514`), Hipótese 6 e os dois corolários do limiar (`:616-645`, `:694-722`) |
| 4 Computation and tuning | 2,5 | 2,20 | 370, 3 exibições | 4.1 o programa e os motores (`ms-4-computation.tex:4-49`; o motor da Gram num parágrafo, D145; a §4.2 da `k = 7`, `:50-88`, num parágrafo); 4.2 `(J, λ)` e o limiar com as duas regras (`:89-177`, D137), e no fim o `poly = d`, `d = 2` pelos números do G2, Legendre (D124, D138, D154) |
| 5 Simulation | 7 | 7,23 | 920, 1 exibição | 5.1 desenho (`ms-5-simulation.tex:4-91`, com a `scale` e a `trend`); 5.2 métodos e medidas (`:92-198`, só os nomes e as regras; o resto ao supp); 5.3 resultados: Tabelas 1 a 3 e Figura 1 (itens 4 e 2) |
| 6 Application | 5 | ~4,5 | 410, 1 exibição | 6.1 dados, o modelo de nove blocos e a avaliação (`ms-6-application.tex:4-70` reescrito com `docs/desenho-E11.2c.md`); 6.2 estrutura (Tabela 4, Figura 2); 6.3 predição e custo (Tabela 5). Item 3 |
| 7 Discussion | 1,5 | ~1,9 | 300 | `ms-7-discussion.tex:1-42` reescrito: onde perde (`smooth`, `uneven`, `n = 2000`); limiar sem teoria da escolha da regra; `p` e `q` crescentes como conjectura; inferência e bandas numa frase (D140); a taxa com `poly` em aberto (D138) |
| Fecho | (em 6) | 1,15 | 120 + atribuições | `ms-8-back.tex`: o parágrafo do supp reescrito (sem o lasso coordenado, sem a Beijing no corpo); agradecimentos sem a frase da Beijing se ela sair; a declaração de IA da D95 numa frase aqui |
| Referências e afiliações | 6 | 5,63 | | 41 entradas (item 5) |
| **Total** | **37 + rosto** | **37,94** | | folga de 2,06 até 40 |

§6 e §7 medem juntas 6,47 porque a Figura 2 e a Tabela 5 caem depois do cabeçalho do §7; a divisão
da tabela é a do texto.

**Sai do corpo:**

| O quê (`k = 7`) | Para onde |
|---|---|
| Lema 2, o viés (`ms-3:166-203`) | supp S3, citado numa frase do §3.3 |
| Teorema 3 e Corolário 1, a taxa linear (`ms-3:346-422`) | supp S6, citados depois do Teorema 1 |
| Proposição 3, a taxa lenta, e o Lema 3 (`ms-3:423-584`, menos `rem:wide`) | supp S6 (RV1 §4.4) |
| A comparação com o lasso coordenado na leitura do Teorema 1 (`ms-3:146-149`) | sai (D139) |
| A §4.2, reescala e fronteira (`ms-4:50-88`) | um parágrafo; o resto ao supp S9 |
| Os detalhes de métodos da §5.2 (grades, nós por BIC, `bam`) | supp S9 |
| §6.3, o degrau de 2003, e o Marylebone com a data | sai do artigo (RV1 §4.4; o degrau é de Carslaw, 2005, e o GAM o reproduz) |
| §6.4, a Beijing | supp S10 (item 3) |
| Seção S8, o lasso coordenado | sai (D139); a opção fica no software |

## 2. Os resultados com a numeração nova

Corpo (por rótulo do LaTeX; conferido com o mapa de `numeracao-resultados.md` e o cabeçalho do `ms_7.tex`):

| `k = 8` | `k = 7` | Global | Rótulo |
|---|---|---|---|
| Hipóteses 1 a 5 | Assumptions 1 a 5 | (E1.6) | `ass:sample` a `ass:besov` |
| Hipótese 6 | Assumption 6 | Hipótese S com `ρ_n^G` | `ass:sep` |
| Proposição 1 | Proposition 1 | Proposição 1 | `prop:identif` |
| Lema 1 | Lemma 1 | Lema 1 | `lem:basis` |
| Teorema 1 | Theorem 1 | Corolário 11 (o do resumo) | `thm:main` |
| Proposição 2 | Proposition 2 | Proposição 3 | `prop:gram` |
| Teorema 2 | Theorem 2 | Teorema 3 | `thm:oracle` |
| Observação 1 | Remark 1 | (sem número) | `rem:wide` |
| Corolário 1 | Corollary 2 | Corolário 12 | `cor:threshold` |
| Corolário 2 | Corollary 3 | Corolário 13 | `cor:thrisk` |

Supp (provisória, pela ordem de aparição; a E12.2 do supp confere pelo `.aux`):

| Seção | Conteúdo, de onde | Resultados (`k = 8` ← `k = 7`, global) |
|---|---|---|
| S1 Notação | `supp-S01` | |
| S2 Identificação e base periodizada | `supp-S02` | provas da Proposição 1 e do Lema 1; Observações S2.1, S2.2 |
| S3 Aproximação | `supp-S03` mais o Lema 2 do corpo | Lema S3.1 ← Lemma 2 (Lema 2, Corolário 1); Lema S3.2 ← Lemma S3.1 (`lem:sup`); Proposição S3.1 (`prop:periodization`) |
| S4 A Gram | `supp-S04` | prova da Proposição 2; Observação S4.1 |
| S5 O oráculo | `supp-S05` | Proposição S5.1, Lemas S5.1 a S5.4, Corolário S5.1, como na `k = 7` (Proposição 7, Lema 14, Corolário 9) |
| S6 Taxas | `supp-S06` mais os enunciados que descem do §3 | Teorema S6.1 ← Theorem 3 (Teorema 4); Corolário S6.1 ← Corollary 1 (Corolário 10); Proposição S6.1 ← Proposition 3 (Corolário 14); Lema S6.1 ← Lemma 3 (Lema 15); Lemas S6.2, S6.3 ← S6.1, S6.2; Proposição S6.2 ← S6.1 (`prop:slow-ceiling`); Teorema S6.2 ← Theorem S6.1 (Teorema 5, a cota inferior); Lema S6.4 ← S6.3 (Lema 17); Proposição S6.3 ← S6.2 (`prop:truncated`, Corolário 15); prova do Teorema 1 |
| S7 Limiar | `supp-S07` | Lemas S7.1 e S7.2 (Lemas 13 e 16); provas dos Corolários 1 e 2 |
| S8 O termo polinomial (novo) | `derivations/10-termo-polinomial.tex`, notação local (D155), com as correções da E11.1c e da E11.1f e a frase da D154 | Lemas S8.1 a S8.3 ← Lemas 18, 19, 20 (o 20, `lem:aprox`, é o citado no corpo); Proposições S8.1, S8.2 ← Proposições 9, 10; Corolário S8.1 ← Corolário 17. Sem taxa para o WAFC com `poly` (D138) |
| S9 Simulação | `supp-S09` mais o que desce da §5.2 | as tabelas da `k = 7` (tamanhos, estrutura, braços, ajuste, VCBART), o painel `n = 500`, as linhas de 30 réplicas da D141, a comparação numérica do lasso coordenado (R6, uma frase no corpo no máximo) |
| S10 Aplicação | `supp-S10` | o modelo de quatro blocos em detalhe (as tabelas da `k = 7`), a Beijing (item 3) |

A S8 da `k = 7` (lasso coordenado: Teoremas S8.1 a S8.3, Corolários S8.1 a S8.3, Proposições S8.1,
S8.2, Lemas S8.1 a S8.3; páginas 64 a 86 do `supp_7`) sai inteira (D139). O supp perde ~23 páginas e
ganha o S8 novo; não tem teto (PDF único até 10 MB).

## 3. A aplicação

- **Corpo: a de nove blocos** (D149), `x = {one, nox, ws}` por `u = {wd, hr, doy}`, as 20 partições e a
  amostra inteira da periódica. O §6.2 dá o relato inteiro da D153: (i) a regra que o desenho congelou
  (`cv1se`) decide, e nela o WAFC difere dos dois GAMs limiarizados (zera `nox:doy` e `ws:hr` na
  amostra inteira); (ii) com a regra `cv`, o `gam.cv` limiarizado chega à mesma estrutura do WAFC;
  (iii) o `nox:doy` é instável nos três (mantido em 9, 15 e 19 de 20 partições: WAFC, `gam.cv`,
  `gam.reml`); (iv) o limiar sobre o `gam.cv` é extensão declarada, fora do desenho (D150); (v) a
  expectativa física do cânion (`ws:wd`, `nox:wd`) saiu nos dois métodos (o autor revê a física,
  D149). Sem afirmar que o GAM não responde à pergunta. O §6.3: o WAFC de nove blocos empata com o
  melhor spline (`gam.cv` 13,08 contra 13,02 e 13,38) e prediz 3,6% e 4,6% melhor que o de quatro;
  tempo com a máquina ociosa e o motor dito (D152). Tabela 4: 9 blocos × (WAFC, `gam.reml`, `gam.cv`)
  × (`cv1se`, `cv`), com a amostra inteira marcada; Tabela 5: 10 linhas (nove e quatro blocos);
  Figura 2: os componentes mantidos, a largura da Figura 2 da `k = 7`.
- **A de quatro blocos como comparação:** duas linhas da Tabela 5 e uma frase no §6.3; o detalhe
  (as tabelas de predição, estrutura e ajuste da `k = 7`) no supp S10.
- **Beijing: no supp S10, não fora.** É a única aplicação em que o WAFC perde na predição (o `gam.cv`
  em blocos fica 2,0% a 2,6% à frente, D85); tirá-la depois de ver isso seria relato seletivo, e no supp
  ela não custa página ao corpo. Fica com os splines que já tem (D85) e o motor `grpreg` (D146); se a
  "todos os splines" da RV1 pedir o `gam.ad`, é uma rodada a mais (pergunta 2 do handoff).
- **O Marylebone com a data sai** do artigo (RV1 §4.4): o periódico o substitui, e o degrau de 2003 é
  de Carslaw (2005) e o GAM o reproduz. A configuração fica no compêndio.

## 4. A simulação

As tabelas do corpo saem da E11.6 (100 réplicas; D141, D151) e da produção E4.4; o esqueleto reserva
o espaço com as formas abaixo, medidas com números de 3 a 5 caracteres (`floats/`):

| Float | Forma | Altura | Fonte dos números |
|---|---|---|---|
| Tabela 1, predição | (a) `n = 1000`: 7 linhas (WAFC, `gam.reml`, `gam.gcv`, `gam.ad`, `klopp`, `bsgl`, oráculo) × 6 células (`smooth`, `uneven`, `inhomogeneous`, `mixed`, `scale`, `null`); (b) razão WAFC/`gam.reml` em `n` 500, 1000, 2000 | 0,88 | E4.4; `scale` e `gam.ad` da E11.6 (`gam.ad` só `inhomogeneous` e `mixed`) |
| Tabela 2, estrutura | o G1 com as duas regras (R7): 4 métodos × (`cv1se`, `cv`) e o WAFC sem limiar × 3 células (`scale`, `inhomogeneous.snr1`, `mixed.snr1`) × (exata, nulos mantidos) | 0,73 | E11.6 (D141) |
| Tabela 3, `trend` | 3 linhas (periódico, `poly = 2`, intervalo) × `trend` e `trend.inhom` × `n` 500 e 1000, razão ao `gam.reml` | 0,34 | E11.6 (D141) |
| Figura 1 | a da `k = 7` (`sim-components.pdf`) | 0,53 | E4.4 |

As medidas de 30 réplicas dos gates que fixam as formas: `wafc/cache/e91c/g1-table.csv` (5 células,
10 linhas de método; o corpo usa 3 células e 9 linhas) e `e92c/g2.csv`. O painel `n = 500` completo,
os braços e as linhas de 30 réplicas vão ao supp S9.

## 5. As referências: de 61 a 41

Ficam as 41 de `manuscript/k8-skel/refs-keep.txt`. Saem 20 (cálculo pelas chaves citadas em cada
arquivo de `k7/ms-*.tex`):

| Saem do corpo para o supp (14) | Por quê |
|---|---|
| Chen-UCI-2017, Zhang-Guo-Dong-He-Xu-Chen-2017, Liang-Zou-Guo-Li-Zhang-Zhang-Huang-Chen-2015 | a Beijing vai ao supp |
| Defra-2005 | fatores de conversão, detalhe de dados |
| Daubechies-Lagarias-1991, Simon-Tibshirani-2012, Triebel-1983, Montoril-Chang-Vidakovic-2019, Liang-Cohen-SolonHeinsfeld-Pestilli-McDonald-2024 | detalhes da §4 (cascata, padronização, a §4.2, o sparse group lasso) |
| friedman2010regularization | `glmnet`, só o lasso coordenado (D139); fica na comparação numérica do S9 |
| Ruppert-2002, Pya-Wood-2016, Wang-Jiang-Liu-2024, Wood-Goude-Shaw-2015 | detalhes de métodos da §5.2 |

| Saem do artigo (6), proposta | Por quê |
|---|---|
| Cai-Fan-Yao-2000, Liu-Yang-2010, Antoniadis-Fan-2001, Zhang-Wong-2003, Haris-Simon-Shojaie-2018, Antoniadis-Gijbels-LambertLacroix-2014 | a revisão da §1 passa de 6 a 3 páginas; ficam o modelo de coeficiente variável (Hastie e Tibshirani; Fan e Zhang), o aditivo (Xue e Yang; Xue e Liang), as wavelets e o `ℓ_1` (Tibshirani; Donoho e Johnstone 1994, 1998), as wavelets em coeficientes variáveis (Zhou e You; Montoril e outros 2018), em aditivos (Sardy e Tseng; Amato e outros; Sardy e Ma) e as penalidades em grupo sobre splines (Wei, Huang e Li; Ma e outros 2015), e Klopp e Pensky |

Pode entrar uma (VCBART, se o corpo o citar na M7); com ela, 42. Cada entrada custa ~0,14 página.

## 6. A regra de troca da D142

**O número:** o esqueleto compila em **38 páginas** com as 41 referências, o rosto e o fecho, com o
oráculo (Teorema 2) e a aplicação de nove blocos no corpo. **Veredito: a parte de páginas não troca a
revista; a SS fica.** A parte de IA continua aberta até a resposta da revista (pergunta 117).
A folga é de 2 páginas, não as 3 da RV1: o rosto (1,2) e o fecho (1,15) não estavam na conta, e as
referências custam 5,6. Se a E12.2 passar do orçamento, cortam-se nesta ordem: o Corolário 2 ao supp
(~0,8 página, citado numa frase), a Tabela 3 como painel da Tabela 1 (~0,3), a Figura 1 ao supp (~0,5).

## 7. O modo de escrita da E12.2 até a resposta sobre IA

Até a resposta da SS (pergunta 117), vale a RV1 R1: **o autor escreve; os modelos rascunham, conferem
números, notação e coerência.** Cada cartão da E12.2 entrega um rascunho da seção (`.tex`, marcado
como rascunho) e uma lista de conferência (números contra tabela, rótulos, notação, frases contra
R4 e D153), lendo só a sua seção da `k = 7`, este esqueleto e as tabelas; o texto final é do autor.
A divisão segue o plano (`plano-fase2.md:259-266`), com a ordem pelas dependências:

| Cartão | Seções | Execução | Depende | Orçamento |
|---|---|---|---|---|
| E12.2a | §2 | sonnet/high | E12.1 | 3,4 |
| E12.2b | §3 | opus/high | E12.1 | 7,8 |
| E12.2c | §4 | sonnet/high | E12.1 | 2,2 |
| E12.2d | §6 e fecho | opus/high | E11.3c (tempo ocioso, D152) | 4,5 + 1,15 |
| E12.2e | §5 | sonnet/high | E11.6 | 7,2 |
| E12.2f | supp S1 a S8 (renumeração, enunciados que descem, S8 nova) | sonnet/high | E12.2b | sem teto |
| E12.2g | supp S9 e S10 | sonnet/high | E12.2d, E12.2e | sem teto |
| E12.2h | resumo e §1 | opus/high | E12.2a a E12.2e | 1,2 + 2,9 |
| E12.2i | §7 | opus/medium | as outras | 1,5 |

A E12.3 (números como macros) corre ao lado da E12.2e; a E12.4 compila e conta depois de cada cartão,
contra a coluna "Orçamento" e o total de 38.
