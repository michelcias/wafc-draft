# Estado do trabalho

**Última atualização:** 2026-12-06.
**Fase:** 2, a resposta ao parecer interno ([`parecer-wafc.html`](parecer-wafc.html)).
O plano é o [`plano-fase2.md`](plano-fase2.md), ratificado (D83 a D90).
**Etapa corrente:** lote de 2026-12-05: L15 e E10.5 fechadas, L16 parcial;
E9.1a, E10.4a e E9.3a fechadas; E9.1b pronta à espera do aviso; cartões de
E10.3, E10.4 b a e e E10.7.
**Versão viva do manuscrito:** `k = 8` (`manuscript/ms_8.tex`, `supp_8.tex`, `references_8.bib`; o texto em `manuscript/k8/`, uma seção por arquivo; reescrita inteira pelo esqueleto da E12.1, D156, D158): **40 e 118 páginas**, no teto de 40 (a Tabela 3 virou o painel c da Tabela 1, D171). A revisão do autor contra a `k = 7` está em `manuscript/diff/ms_7-vs-8.pdf` (pergunta 128). As versões 1 a 7 ficam intactas.
**Cor da rodada corrente:** `colR2`.

Este arquivo é a cabeça: diz onde o trabalho está, não como chegou lá. Tem
teto de 150 linhas; o que deixa de ser corrente vai ao diário (§7).

---

## 1. Para começar

- **Orquestrador** (Opus, esforço médio; um por vez): este arquivo, os
  `docs/handoff-*.md` pendentes e, do plano, só a seção da tarefa em foco.
- **Executor:** [`TAREFA.md`](TAREFA.md) e o cartão (`docs/tarefas/<ID>.md`).
- As regras estão no [`instrucoes.md`](instrucoes.md), §7 e §8; as mensagens
  de abertura, no [`MENSAGENS.md`](MENSAGENS.md).

## 2. Onde o trabalho está

- **O método** (D44, D45): o block LASSO na forma balanceada seguido do
  limiar `cv1se`; `cv.wafc(x, u, y)` em `wafc/` (1 770 testes).
- **A teoria** (E1): o Theorem 1 é o Corolário 11 do `08-blocos.tex` (D47);
  taxa lenta sem condição de desenho; cota inferior que a faz ótima em
  `π ≥ 2`. O mapa dos resultados está em `numeracao-resultados.md`.
- **O estudo** (E4.4, D82): 26 200 unidades, 0 falhas, 647,9 h de
  processador; tabelas em `results/tables/{core,arms,scale}/`. O cache das
  unidades e os `curves.csv` estão só na desktop.
- **As aplicações** (E6.2): marylebone no corpo, beijing.heat no supp; 168
  unidades.
- **O parecer** (2026-11-16): rejeição provável na *Statistica Sinica* no
  estado da `k = 6`; as objeções M1 a M8 estão resumidas no plano, §1.
- **A fase 2:** quatro medições com critério fixado antes de rodar (G1, o
  limiar igualado; G2, componentes não periódicas; G3, a aplicação; G4, o
  concorrente adaptativo), depois a rota (plano §3), depois E11, E12 e E7.
  **Até aqui:** G1 não passa (D97); G3 passa, não forte (D107); a Rota A
  depende do G4; a viabilidade do G4 (E9.4v) dá o WAFC à frente do `gam.ad`
  em 3 réplicas; o G2 passa com o `wafc.poly2` como opção (D124); o G4 passa, 0,953 e 0,922 (D125); Rota A (D129).
- **O que orienta a fase:** `WaveBased::wbasis()` já tem
  `boundary = "interval"`; o cache guarda linhas, não ajustes, então método
  novo é rótulo novo nas mesmas réplicas; a estrutura só discrimina na
  `scale` e no `snr1`; nenhuma tarefa muda a configuração de um método já
  rodado.

## 3. Quadro da fase 2

Modelo e esforço como no plano, §4. "Pronta" quer dizer sem dependência
aberta e ainda sem cartão.

| Tarefa | Estado | Execução | Espera |
|---|---|---|---|
| E8.1 a E8.4, infraestrutura | **fechadas** em 2026-11-16 | | |
| E9.1a, preparar o G1 | **fechada** em 2026-12-06 | | |
| E9.1b, E9.1c, rodar e ler o G1 | **fechadas** em 2026-12-06: reprodução 150/150; **G1 não passa** (D97) | | |
| E9.2j, junção com o `WaveBased` 2.10-1 | **fechada** em 2026-12-06: o 2.10-1 (biblioteca temporária) reproduz o 2.6-0 nos métodos de wavelet em ≤ 1e-14 relativo, com as mesmas escolhas discretas; a identidade estrita com a ref de outubro já não vale com o código de hoje (o `gam.reml` mudou pela D82), não pelo `WaveBased` (D111, D112: o 2.10-1 fixado no `renv.lock` em 2026-12-06) | sonnet/medium | |
| E9.2a, preparar o G2 | **fechada** em 2026-12-06: `boundary = "interval"` e `poly = d` como colunas livres por bloco; padrão idêntico (junção 58/58); testes 1932 → 2026, 0 falhas; ordem do viés −1/−3/−5/−8 como a teoria; pareamento OK; E9.2b projetada em 2,0 h em 10 trab. (D116 a D118) | opus/high | |
| E9.2d, a linha `wafc.poly2` (D117) | **fechada** em 2026-12-06: fumaça 14 unidades sem falha, `PAIRING OK`; a E9.2b passa a 1 740 unidades, 28,1 h de CPU, 2,8 h em 10 trab. | sonnet/medium | |
| ~~E9.2b~~, rodar o G2 | **fechada** em 2026-12-06 às 23h08, `exit=0`, 1740 unidades em 3h35 (lançada às 19h34 em paralelo à réplica 18 do G4, commit `4387f89`, WaveBased 2.10-1); a leitura E9.2c **fechada** às 23h55 (sem commit) | script | |
| E9.3a, `bam` com AR(1) | **fechada** em 2026-12-06 (AR(1) tira 0,8% e 0,7% do `gam.reml`; o quadro não muda) | sonnet/high | |
| E9.3b, marylebone periódica | **fechada** em 2026-12-06: `+cv` iguala o melhor spline (razão 1,0004, dif. 0,0025 ± 0,0056), `wd` e `hr` em 20/20, modal 16/20; `+cv1se` 1,019 e modal 11/20. **G3(b) passa, não forte** (D107 a D109) | sonnet/high | |
| E9.4v, viabilidade do G4 | **fechada** em 2026-12-06: `bs = "ad"` com `by` roda no `mgcv` 1.9-4, também no `bam` fREML (3,4 s contra 98 s do `gam`); `inhomogeneous`, 3 réplicas, razão WAFC/`ad` 0,968 (`n = 500`) e 0,924 (`n = 1000`), uma réplica acima de 1,05; trend filtering aditivo fora (D114); `k` como o `gam.reml` da produção (D115) | sonnet/high | |
| E9.4a, preparar o G4 | **fechada** em 2026-12-06: `bs`/`m` no `wafc_fit_gam` (padrão idêntico; junção do `gam.reml` 6/6); `gam.ad` e `gate4.yaml`; testes 193 → 196, 0 falhas; `PAIRING OK`; fumaça, réplica 1: razão WAFC/`gam.ad` 1,088 (`n = 500`) e 0,917 (`n = 1000`) (perguntas 104 e 105) | sonnet/high | |
| ~~E9.4b~~, rodar o G4 | **fechada** em 2026-12-06 às 23h35, `exit=0`, 59 de 60 unidades em 6h29: a réplica 18 de `n = 1000` passou de 6h26 (a mais lenta das outras, 31 min) e foi interrompida com o sim do autor, contada como falha do `gam.ad` (D123); a leitura E9.4c **fechada** às 23h55 (sem commit) | script | |
| L15, citações do parecer | **fechada** em 2026-12-05 (pergunta 79) | | |
| L16, revistas e política de IA | **fechada** com a L17 | | |
| L17, conferências no navegador | **fechada** em 2026-12-06: Oh, Naveau e Lee (2001) e Haris, Simon e Shojaie (2022, JMLR 23(70)) verificados e no `.bib`; o VCBART é *Bayesian Analysis* 21(1) 2026; células "autor" 6 → 2; 4 PDFs em `refs/` (D119 a D121) | sonnet/medium | |
| E10.3, frases sem número novo | proposta **fechada** em 2026-12-06 (8 pontos; blocos em `docs/handoff-E10.3.md`, que fica até a E12, D105) | opus/high | |
| E10.3b, aplicar a E10.3 na `k = 7` | **fechada** em 2026-12-06 (8 pontos e 5 escolhas em `colR2`; 27 trocas "constant term"; ms 71→73 p., supp 113→114 p.; perguntas 89 a 92, hoje D103 a D106) | sonnet/medium | |
| E10.4, auditoria das provas | **fechada** em 2026-12-06: `docs/auditoria-provas.md`, 3 erros (o `α` fixo, a constante do Lemma S5.3, o passo do Lemma S8.1), 11 lacunas, 44 imprecisões, com a ordem de leitura da E12.5 | | |
| E10.4k, Lemma S5.3 e (2.5) | **fechada** em 2026-12-06: o reparo B fica de pé (D102); o fator `2λ` confere nos 13 usos | | |
| E10.5, constantes em `p` e `q` | **fechada** em 2026-12-05 (Conjectura; D93) | | |
| E10.5b, o item do `08` e `s_n` | **fechada** em 2026-12-06 | | |
| E10.6, sensibilidade | **fechada** em 2026-12-06 (E10.6b): pareamento 0/900; a estrutura exata da `cv1se` não muda em nenhuma das 30 comparações; o `rmse_f` varia de −3,5% a +25%, e só o `db4` passa de 10% fora da `null` (+25% `smooth`, +19% `uneven`); frase do supp para a E12 (D113) | sonnet/medium | |
| E10.7, VCBART no supp | **fechada** em 2026-12-06 (tabela gerada, 27 linhas; supp 111 → 113 páginas; o ano do Deshpande à L17) | sonnet/low | |
| ~~E9.4m~~, o `m` e o `method` do `wafc_competitor` (D122) | **fechada** em 2026-12-06 (sem commit): guarda no `wafc_competitor`, `method` nomeado no compêndio; testes 0 falhas; equivalência do `gam.ad` com diferença 0 | código | |
| ~~E9.2e~~, diagnóstico da base do intervalo (pergunta 113) | **fechada** em 2026-12-07 às 00h50 (sem commit): sem defeito (o ajuste reproduz o cache com diferença 0); a perda é variância das 15 colunas de escala livres por bloco (`j0 = 4` no Daublet 8) | leitura | |
| ~~a rota~~ | **Rota A** (D129), 2026-12-07; a E11.5 sai (D130) | autor | |
| ~~E11.1a~~, a opção `poly` no produto (código, documentação, testes) | **fechada** em 2026-12-07 (sem commit): só documentação e `test-poly.R`; o limiar já trata o bloco inteiro; `poly = 0` idêntico; D131 | opus/high | |
| ~~E11.1b~~, o lema do termo polinomial (`derivations/10-termo-polinomial.tex`) | **fechada** em 2026-12-07: Lema 20 (peneira `2^{-J(2d+1)}`, exata) e Corolário 17 (taxa com `min(s', 3/2)` só para `d = 1`); `d ≥ 2` conjectura; D136, pergunta 116 | opus/xhigh | |
| ~~E11.1c~~, auditoria do lema em contexto novo, mais P1 e P2 e a numeração (D136) | **fechada** em 2026-12-07: P1 e P2 OK em 14 s; o Corolário 17 é do LASSO coordenado; as colunas livres ortogonalizadas `Q_J B_k` dariam a taxa para todo `d ≤ N − 1` (pergunta 127); D147 | opus/high | |
| ~~E11.1d~~, o `nonzero` só das colunas penalizadas e três arremates (D131) | **fechada** em 2026-12-07: suíte 0 falhas; `poly = 0` idêntico; D134 | sonnet/medium | |
| ~~E11.2b~~, o `fetch.R` e o `prepare.R --check` (D132) | **fechada** em 2026-12-07: digests conferem, `--check` idêntico nos dois `.rds`; D135 | sonnet/medium | |
| ~~E11.2~~, o Marylebone periódico no compêndio | **fechada** em 2026-12-07 (sem commit): reproduz o E9.3b a 1e-13; tabelas e figura em `wafc-studies/results/application/`; falta o `--check` de ponta a ponta (pergunta 114) | sonnet/high | |
| ~~E11.3a~~, velocidade em `n` grande: perfil e desenho (reabre D37, D89) | **fechada** em 2026-12-07: 90% a 96% do tempo no `grpreg`; a Gram reproduz a 1e-13 e é 55 a 168 vezes mais rápida; desenho em `docs/desenho-E11.3.md` (pergunta 115) | opus/high | |
| ~~RV1~~, revisão independente do caminho (parecer, plano, fase 2) | **fechada** em 2026-12-07: SS de 20% a 30% no caminho atual; R1 a R9 em `docs/revisao-RV1.md`; D137 a D145 pela RV1, mandato do autor | opus/max | |
| ~~E11.3b~~, o código do desenho aprovado (`fit-gram.R`, D133) | **fechada** em 2026-12-07: igual ao `grpreg` a 2e-11 e 11,8 vezes mais rápido; suíte 0 falhas; D89 passa em 20 de 20 partições (3,4 s contra 67,8 s por ajuste); D146 | sonnet/high | |
| ~~E11.4a, E11.4b~~, bandas | **saem** (D140): a lacuna na Discussão | | |
| ~~S1~~, o limiar do G1 (`gam.reml.thr`) na aplicação periódica (D143) | **fechada** em 2026-12-07: o GAM com o mesmo limiar guarda a mesma estrutura (amostra inteira idêntica; 15 de 20 partições); abre a E11.2c (D144); D148 | sonnet/medium | |
| ~~S2~~, o `gam.ad` em 3 réplicas com teto (D143) | **fechada** em 2026-12-07: 3,5 a 9,7 min por ajuste, nenhuma falha; razão WAFC/`gam.ad` 0,90 a 0,97; as três células entram na E11.6 (D151) | sonnet/medium | |
| ~~E11.3c~~, o resto do D89, D146, D136, D134 | **fechada** em 2026-12-07: `core` 20 de 20 nas cinco células (a Gram forçada é mais lenta em `n = 2 000`, como o `auto` prevê); `big` até 82,8 s; a conferência do §8 passa inteira | sonnet/high | |
| ~~E11.1e~~, sonda das colunas livres ortogonalizadas (pergunta 127) | **fechada** em 2026-12-07: constante de desenho livre de `J`, mas MSE 6% a 32% pior; ficam as de Legendre (D154) | opus/high | |
| ~~E11.1f~~, a edição do `10-termo-polinomial.tex` | **fechada** em 2026-12-07: auditoria aplicada, D147, D154; compila limpo; P1 e P2 OK; D155 | opus/high | |
| ~~E11.2c~~, a aplicação com nove blocos, desenho congelado antes do ajuste (D144) | **fechada** em 2026-12-07: estrutura diferente da do GAM com o mesmo limiar (`nox:doy`); 3,6% a 4,6% melhor que o de 4 blocos; vai ao corpo (D149) | opus/high | |
| ~~E11.2d~~, limiar sobre o `gam.cv`, `seed_from`, `knots` (D148, D150) | **fechada** em 2026-12-07: com `cv1se` o `gam.cv` limiarizado difere do WAFC, com `cv` coincide; a D149 fica com o relato inteiro (D153) | sonnet/medium | |
| E11.6, 100 réplicas no escopo da D141 e D151, a linha `poly` com Legendre (D154) | **fechada** (Reserva 13, 08h14 a 20h34): estrutura só na `scale` (+22 pontos), empate nas `snr1`; WAFC/`gam.ad` 0,92 a 0,97; G4 com 33 falhas em 500; D168, pergunta 129 | sonnet/high | |
| E11.7, o tempo da aplicação com a máquina ociosa (D152) | **fechada** (Reserva 03): WAFC 4,98 s contra 9,38 s do spline por validação cruzada, carga ≤ 1,07 | sonnet/medium | E11.6 |
| E11.8, o custo do `gam.ad` com a máquina ociosa (D125, D170) | **fechada**: `gam.ad`/WAFC 0,42 a 0,95 na `inhomogeneous`, 3,3 a 3,7 na `mixed`; D173 | sonnet/medium | E11.6 |
| ~~E12.1~~, o esqueleto do `k = 8` e o orçamento de páginas (RV1 §4.4) | **fechada** em 2026-12-07: 38 páginas na classe da SS, folga de 2; a SS fica (D142); D156 a D158 | opus/high | |
| ~~E12.2b~~, o §3 (Teoria), rascunho | **fechada** em 2026-12-07: 9,31 páginas (8,43 com o Corolário 2 ao supp, D159); total 38,4 de 40 | opus/high | |
| ~~E12.2a~~, o §2 (Modelo), rascunho | **fechada** em 2026-12-07: 4,00 páginas; total 39,1 de 40 com a D159; D160 | sonnet/high | |
| ~~E12.2c~~, o §4 (Computação), rascunho | **fechada** em 2026-12-07: 2,40 páginas; total 39,42 de 40 com a D159; D161 | sonnet/high | |
| ~~E12.2f~~, o supp S1 a S8, rascunho | **fechada** em 2026-12-07: 81 páginas, 0 erros, 0 indefinidos; D159 aplicada (corpo 39,42 de 40); D162 | sonnet/high | |
| ~~E12.2d~~, o §6 (Aplicação) e o fecho, rascunho | **fechada** em 2026-12-07: 18 de 18 números conferidos; total 39,63 de 40; o tempo espera a máquina ociosa (D152); D163 | opus/high | |
| ~~E12.2g1~~, o supp S10 (quatro blocos e Beijing) | **fechada** em 2026-12-07: Beijing 2,2% a 2,6% atrás do `gam.cv`; supp S1-S8 e S10 em 90 páginas, 0 erros; D165 a D167 | sonnet/high | |
| E12.2e, g2, h, i: §5; supp S9; resumo e §1; §7 (`docs/esqueleto-k8.md` §7) | e **fechada** (7,11 de 7,23 páginas, D169); g2 **fechada** (S9 com 27 páginas, supp com 119, D170); h **fechada** (1,17 e 2,88 páginas); i **fechada** (314 palavras, pergunta 130); com todos os rascunhos, 41 páginas (D171) | ver o esqueleto | E12.1; d: E11.3c; e: E11.6; f: E12.2b; g: d, e; h: a-e; i: todas |
| ~~E12.3a~~, números em macros nos rascunhos feitos | **fechada** em 2026-12-07: 30 macros, `check-numbers.R` OK, páginas iguais; D164 | sonnet/medium | |
| E12.3b, o resto (§5, S9, S10, resumo, §1, §7) e a conferência inteira | **fechada** (114 macros, nenhuma entrada fora do repositório, D172; o custo do `gam.ad` passa à E12.4) | sonnet/medium | E11.6, E12.2e, g, h, i |
| E12.4, compilação, páginas, passada de coerência | **fechada**: `ms_8` 40 páginas, `supp_8` 118, 0 erros e 0 indefinidos; sem cortes da D171; VCBART verificado; a D173 entrou na E12.4b, com a Tabela 3 como painel (c) da Tabela 1 | opus/medium | E12.2, E12.3 |
| E12.5, leitura das provas | | autor e coautor | E12.2 |
| E7, submissão (com a declaração da L16 e a D119) | | autor | E12 |

## 4. Perguntas que pedem o autor

As de 114 e 115 viraram D132 e D133; as de 109 a 113, D124 a D128 e a rota, D129 e D130 (2026-12-07); as de 104 e 105, D122 e D123; as de 106 a 108, D119 a D121; as de 101 a 103, D116 a D118; as de 99 e 100, D114 e D115; as de 96 a 98, D111 a D113; as de 93 a 95, D107 a D109 (e D110, o `WaveBased`); as de 89 a 92, D103 a D106; as de 83 a 88, D97 a D102 (2026-12-06).
As de 78 a 82 e as herdadas 12, 13 e 14 viraram D91 a D96 (2026-12-06).
A próxima pergunta nova é a 132; a próxima decisão, D174.

A 127 virou D154 (2026-12-07). As de 119 a 126 (RV1) e a 116 viraram D137 a D145 pela RV1, mandato do autor (2026-12-07).

- **117 (RV1 R1), a política de IA da *Statistica Sinica*.** Perguntar agora à revista se e como aceita
  texto redigido com IA; até a resposta, a E12.2 se desenha como "o autor escreve, os modelos rascunham e
  conferem". Reverte o "sem consulta prévia" da D95. Só o autor envia. Recomendação: sim.
- **118 (RV1 R3), a E12.5 e o coautor.** Começar já a leitura humana do `supp_7` S4 a S7, o reparo do `α`
  primeiro; o nome do coautor e a data. Recomendação: sim, nome e data agora.
- **128 (D158), a marcação da `k = 8`.** A `k = 8` é reescrita por inteiro (D156), então os rascunhos da E12.2
  não levam a marcação de cor contra a `k = 7`; a revisão sai de um `latexdiff` do `ms_7` contra o `ms_8` na
  E12.4. Recomendação: aceitar; a marcação de cor volta da `k = 9` em diante, para as mudanças pontuais.
- **129 (E11.6), a `mixed` 500 do `gam.ad`.** Nas 17 réplicas sem candidato `k > 5` falho, a razão WAFC/`gam.ad`
  é 1,021 (o `gam.ad` à frente); nas 70 com falha, 0,929; nas outras quatro combinações fica abaixo de 1 dos dois
  jeitos. Recomendação: dizê-lo numa frase no S9 e numa oração do §5 (D123: o concorrente não se mostra pior que é);
  a E12.2e e a E12.2g2 seguem a recomendação até a resposta.
- **130 (E12.2i), a conjectura de `p` e `q` crescentes na §7.** O rascunho diz "a taxa do Theorem 1 vezes o fator `pq` da
  cota inferior" sob `pq 2^{J_n} log(pq 2^{J_n})/n → 0`; a `k = 7` só dizia o que faltaria para a prova. Recomendação: voltar à
  forma da `k = 7`, porque a nova afirma uma taxa sem derivação; a E12.4 aplica a recomendação até a resposta.
- **131 (E12.4b), o espaço das tabelas do corpo.** Para caber em 40 páginas, a Tabela 1 (com a antiga Tabela 3 como painel c)
  ficou em espaço simples; as outras tabelas seguem em espaço duplo. Recomendação: espaço simples em todas as tabelas do corpo,
  por coerência (libera folga); a D163 (f) já deixava a forma das tabelas com o autor.

## 5. Próximo passo

1. **A E12 está fechada** (2026-12-07): `ms_8` 40 páginas, `supp_8` 118, 0 erros. Com o autor: as perguntas 117, 118 e 128 a 131; a revisão do texto da `k = 8` (RV1 R1; o `latexdiff` em `manuscript/diff/`); a E12.5 (leitura humana das provas) e a E7 (submissão).
2. **D123 lembrada ao autor** na leitura do G4 (pergunta 110). O `renv.lock` já tem o `WaveBased` 2.10-1 (D112).
3. **Os geradores da `k = 8`** estão em `manuscript/k8/tables/` e `k8/figures/` e leem só `results/` (D172); os da `k = 7` ficam como estão.
4. **Sem bloquear, herdadas da fase 1:** as perguntas 12, 13, 14, 21, 27,
   32, 35, 36 e 39, em `estado/perguntas.md`.

## 6. O que não reabrir

- **Pasta dentro do `wafc-draft`, `WaveBased` ou repositório próprio para o
  código.** Respondido em D4, D7 e D61: o método em `wafc/` aqui até o fim,
  o compêndio na pasta `wafc-studies/`.
- **Se a restrição de identificabilidade precisa de multiplicador ou
  centralização numérica.** Não precisa no caso periódico com `j0 = 0` (D2).
  Volta na E9.2a, e só lá, porque a base do intervalo muda a função de
  escala.
- **Os critérios dos quatro gates** (D83): fixados antes de rodar.
- O resto está na tabela de decisões, D1 a D90.

## 7. Arquivo

Consulta por `grep` do identificador e leitura do trecho; nunca inteiro.

| O que | Onde |
|---|---|
| decisões, D1 em diante (tabela viva: decisão nova entra ao fim) | `estado/decisoes.md` |
| o que cada etapa fechada mediu, um bloco por etapa | `estado/diario-2026-09.md`, `-10.md`, `-11.md`, `-12.md` |
| perguntas fechadas da fase 1 (1 a 69) | `estado/perguntas.md` |
| etapas fechadas da fase 1, em tabela | `estado/etapas-fechadas.md` |
| a cabeça e o protocolo antigos, o histórico de sessões (congelados) | `estado/cabeca-antiga.md`, `tarefa-antiga.md`, `historico.md` |
