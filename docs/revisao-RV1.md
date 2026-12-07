# RV1: revisão independente do caminho, do parecer até aqui

**Data:** 2026-12-07. **Cartão:** `docs/tarefas/RV1.md` (opus/max). **Leitura:** o parecer, o plano, o
`ESTADO.md`, as decisões D83 a D136, o diário de 2026-12 (o de 2026-11 não é citado por ele), o
`alvo-revista.md`, `ms-0`, `ms-1` e `ms-7` da `k = 7`, os blocos do diário das E11.1a, E11.1b, E11.2 e
E11.3a e o `desenho-E11.3.md`. Fora da lista, só por `grep` ou intervalo citado: as tabelas de resultados
(por `15-digest.R`), `wafc/cache/e91c/g1-table.csv`, `wafc/cache/e92c/g2.csv`, `ms_7.aux`, `ms_7.bbl`,
`aplicacao-candidatas.md` §18, `derivations/10-termo-polinomial.tex` e o cabeçalho da
`docs/auditoria-provas.md`. Os comandos estão no fim. É a leitura de um modelo: não substitui a E12.5.
As mudanças propostas são R1 a R9, numeradas por importância (§7).

---

## 1. Veredito

1. Com a Rota A como está planejada, o artigo responde bem às objeções de fato e de enquadramento (M3 pela
   tabela do G1, M5 pelo `poly`, M7 pelo `gam.ad` e pelo VCBART, os deslizes da M8) e mal às que derrubam na
   *Statistica Sinica*: a M1 (teoria incremental, que nada na fase 2 muda) e a M4 com a M6.
2. O que os números sustentam: predição 3% a 8% melhor que o `gam.reml` e 5% a 8% melhor que o `gam.ad` nas
   células não homogêneas em `n` de 500 e 1000; pior em `n = 2000` (1,015 e 1,060) e nas células `smooth` e
   `uneven` (1,10 a 1,26); estrutura igual à dos concorrentes com o mesmo limiar, salvo na `scale` com
   `cv1se` (0,600 contra 0,300); custo de 5 a 15 vezes menor que o do `gam.reml`, só com muitos blocos.
3. A aplicação periódica exerce `q = 2` (`wd` e `hr` mantidas em 20 de 20), mas empata (razão 1,0004),
   reproduz a forma do GAM (correlação 0,93) e custa 193 s contra 4,1 s por partição.
4. Estimativa, julgamento e não frequência: de 20% a 30% de aceitação final na SS com o caminho como está,
   contra menos de 15% que o parecer deu à `k = 6`.
5. O que mais a move: uma aplicação em que estrutura ou predição do WAFC difiram das do GAM com o mesmo
   limiar (hoje não há); um corpo de 40 páginas cujas frases o leitor confere nas tabelas; provas lidas por
   um humano antes da submissão.
6. O primeiro risco é de triagem: 73 páginas, cerca de 10 delas depois da Discussão (61 referências),
   contra 40 com as referências.
7. O segundo é a política de IA: a da IMS (reserva EJS) não deixa a IA escrever o artigo nem seções
   inteiras, a da Elsevier (CSDA) proíbe o uso direto do texto gerado, a da SS não foi lida, e a E12.2 põe
   modelos a escrever cada seção.
8. Recomendo manter a SS com regra de troca declarada e mudar o caminho em quatro pontos: perguntar à SS
   sobre IA agora (R1); dar à aplicação o regime de muitos blocos (R2); começar já a leitura humana (R3);
   abrir o artigo pelo problema e pela garantia, não por "predição e custo" (R4).
9. Saem a E11.4, bandas (R8), a P3 (R5) e a S8, LASSO coordenado (R6); a E11.6 fica restrita ao que vai ao
   corpo.
10. Na pergunta 116, `d = 2` pelos números, sem afirmar taxa para o WAFC com `poly`: o Corolário 17 é do
    LASSO coordenado, não do LASSO em blocos do método (`10-termo-polinomial.tex:1012-1019`) (R5).

## 2. Objeção por objeção

**M1, novidade teórica estreita.**
- *Respondido:* "weaker conditions" virou "a different regime", com o motivo (`ms-1-introduction.tex:59-62`);
  o cone atribuído à condição de desenho (`ms-0`, `ms-1:78`); `p` e `q` crescentes ficam como conjectura na
  Discussão (E10.5, D93); a cota inferior com várias moduladoras e covariáveis dependentes (Theorem S6.1,
  `ms-1:67-69`).
- *Aberto:* a substância é a mesma da `k = 6`: `p` e `q` fixos, Assouad num nível. O argumento teórico
  mais forte, e o menos usado, é o regime de regularidade efetiva entre `s/(2s+1)` e 1/2, coberto aqui e
  excluído no K&P (`ms-1:61-64`): é o que liga a teoria às funções não homogêneas da simulação (`s' = 1/2`).
- *O parecerista ainda escreveria:* "a careful but incremental extension of Klopp and Pensky". Na SS isso
  sozinho não rejeita se a aplicação convencer; na EJS pesa mais.

**M2, nenhum teorema cobre o procedimento usado.**
- *Respondido:* o `rem:wide` ancora o ajuste com mais colunas que observações no Theorem 2(i) e (iii)
  (D100(a)); as hipóteses que os experimentos violam estão ditas (D100(e)); o reparo B do `α` (D102, E10.4k).
- *Aberto:* `(J, λ)` por validação cruzada e o limiar `cv1se` seguem sem teoria (`ms-7-discussion.tex:30-33`).
  Achado desta revisão: a taxa da opção `poly` (Corolário 17 de `10-termo-polinomial.tex`, linhas 791-814) é a
  do LASSO coordenado de E1.6; o próprio arquivo diz que o LASSO em blocos não está coberto (linhas 1012-1019),
  e a cota inferior não foi refeita para a classe não periódica (1038-1040). "A taxa está provada para
  `d = 1`", dito do WAFC, reabre a M2 na fronteira.
- *O parecerista:* "the theoretical λ is 7 to 13 times the cross-validated one" (aceitável se dito) e "which
  result covers `poly`?" (resposta honesta: a aproximação, Lema 20, para todo `d`; a taxa do WAFC, nenhuma).

**M3, estrutura confundida com o limiar.**
- *Respondido:* o G1 (D97). Com o mesmo limiar, `bsgl` e `klopp` igualam o WAFC nas `snr1`; na `scale`
  com `cv1se`, WAFC 0,600 contra 0,300 (`gam.reml`, `bsgl`) e 0,233 (`klopp`), +30 pontos pareados, z 3,1;
  `wafc.raw` 0 em toda célula (`g1-table.csv`).
- *Aberto:* na mesma `scale`, com a regra `cv`, `bsgl` 0,767 e `klopp` 0,733 contra 0,733 do WAFC: a única
  vantagem de estrutura depende da regra declarada para a célula. O resumo da `k = 7` ainda diz "recovers the
  structure exactly in every replicate from n = 1000" sem a razão sinal-ruído e sem dizer que o limiar faz o
  mesmo nos concorrentes.
- *O parecerista:* "structure recovery is a property of the threshold" (o artigo deve dizê-lo antes dele) e
  "why `cv1se` in one cell and `cv` in the others?" (defesa: as duas regras em toda célula, R7).

**M4, ganho pequeno, numa faixa de `n`.**
- *Respondido:* o G4 (D125): WAFC/`gam.ad` 0,953 (vence 25 de 30) e 0,922 (29 de 29) na `inhomogeneous`;
  a predição fica qualificada por `n` (D129).
- *Aberto:* o quadro do núcleo não mudou: WAFC/`gam.reml` 0,993, 0,926, 0,919 e 1,015 (`inhomogeneous`);
  1,009, 0,970, 0,960 e 1,060 (`mixed`); 1,231, 1,242, 1,256 e 1,175 (`smooth`); 1,166, 1,107, 1,105 e
  1,131 (`uneven`). Em `n = 2000` o `gam.reml` escolhe `k = 240`, o topo, em 100% das réplicas; em
  `n = 1000` o 240 saiu da grade por não convergir em 30 de 98 réplicas e, quando convergia, era o escolhido
  em 66 de 98 (D82). Parte da vantagem em `n ≤ 1000` vem do teto de `k` do spline. O `gam.ad` não foi medido
  na `mixed` nem em `n = 2000`, e o resumo ainda diz "predicts better than penalized splines" sem qualificar.
- *O parecerista:* "the advantage shrinks with `n`, reverses at 2000, and the adaptive competitor appears in
  one cell". A primeira parte o artigo tem de dizer; a segunda se previne barato (§4.2).

**M5, toda função de teste periódica.**
- *Respondido:* o G2 (D124). Na `trend`, o periódico fica em 4,22 e 4,13 do `gam.reml`, o `poly2` em 1,088
  e 1,142, o `poly1` em 1,297 e 1,340; na `trend.inhom`, 0,947 e 0,938 (`poly2`) e 0,946 e 0,933 (`poly1`)
  (`g2.csv`). A base do intervalo existe e perde por variância (E9.2e, D128). Opção no produto (E11.1a, D131).
- *Aberto:* a taxa do WAFC com `poly` (M2); o custo da opção nas células periódicas (até 1,062 do periódico na
  `smooth`, `n = 1000`).
- *O parecerista:* satisfeito com uma célula não periódica e o remédio; talvez peça a escolha por
  moduladora (cíclica ou não, como o `cc` e o `tp` do `mgcv`).

**M6, as aplicações não exercem o método.**
- *Respondido:* `gam.cv` e `gam.ar1` (D84, D92; o AR(1) tira 0,8% e 0,7% do `gam.reml`); o "8% better in
  Beijing" fora do resumo (D85); o Marylebone periódico (E9.3b, E11.2): `wd` e `hr` em 20 de 20, `+cv`
  13,646 contra 13,643 do `gam.reml` (diferença 0,0025 ± 0,0056), estrutura modal em 16 de 20.
- *Aberto:* é a objeção que mais resta. Empate na predição; o `nox:wd` do WAFC tem correlação 0,93 com o do
  GAM; 193 s contra 4,1 s por partição (`aplicacao-candidatas.md` §18); a regra padrão (`+cv1se`) fica 1,9%
  atrás e estável em 11 de 20, e o artigo usa a `+cv` (D107). A estrutura do GAM com o mesmo limiar não foi
  medida na aplicação, embora o G1 tenha mostrado que é esse o confronto que vale.
- *O parecerista:* "On the data, the WAFC reproduces the GAM at forty times its cost; what does it add?" É
  hoje a frase mais provável de um parecer da SS.

**M7, faltam os concorrentes localmente adaptativos.**
- *Respondido:* `gam.ad` (G4), VCBART no supp (E10.7, D101), trend filtering citado (D114), o rótulo do
  "Adaptive spline" corrigido (E10.3b).
- *Aberto e o que se escreveria:* o `gam.ad` numa célula e dois `n`; o pedido da `mixed` é previsível e barato.

**M8, custo, inferência e forma.**
- *Respondido:* "9%" virou 8% (E10.3b); "levels" (D100(b), D105); a sensibilidade (E10.6, D113: estrutura
  `cv1se` igual em 30 de 30, `rmse_f` de −3,5% a +25%); a auditoria (E10.4: 3 erros, 11 lacunas, 44
  imprecisões); a velocidade tem desenho e protótipo (E11.3a: 55 a 168 vezes, igual a 1e-13).
- *Aberto:* 73 e 114 páginas; a leitura humana das provas não começou (D90 a põe depois da E12.2); nenhuma
  medida de incerteza.
- *O parecerista:* a extensão é motivo de devolução na recepção; o resto é de revisão.

## 3. O caminho

### 3.1 O que o plano deixou de fora

- A conformidade do modo de escrita com a política de IA da revista e das reservas (R1).
- O regime de muitos blocos nos dados reais: a E11.5 saiu (D130) e a aplicação tem 4 blocos (R2).
- O confronto do G1 na aplicação: o mesmo limiar no GAM.
- A leitura humana das provas no caminho crítico (R3): hoje começa depois da E12.2.
- O alcance do Corolário 17 (coordenado, não blocos) na pergunta 116 (R5).
- O custo fixo das referências no teto: cerca de 10 das 73 páginas.

### 3.2 A sequência recomendada

Do estado de hoje (E11.1c e E11.3b em curso) à submissão; o custo entre colchetes.

0. **Já, sem computação, em paralelo.** (a) O autor pergunta à SS se e como aceita texto redigido com IA
   [um e-mail]; a resposta decide o modo da E12.2 e se a EJS serve de reserva (R1). (b) O coautor começa a
   E12.5 no `supp_7`, S4 a S7, na ordem da auditoria, o `α` primeiro [semanas, em paralelo] (R3). (c) O
   orquestrador passa à E11.1c o alcance do Corolário 17, para a auditoria dizer o que o artigo pode afirmar
   sobre `poly` [uma linha].
1. **E11.3b e a conferência do D89** (em curso) [uma a duas sessões; rodada de cerca de 1 h]. Fica: tira a
   única objeção de custo que o próprio artigo confirma (193 s contra 4,1 s).
2. **Duas sondas antes de fechar o escopo da E11.6 e da E12.1** [um cartão sonnet/medium cada; minutos a
   2 h de rodada, com aviso]. (a) O limiar do G1 (`gam.reml.thr`, já no pacote) no `gam.reml` da aplicação
   periódica, nas 20 partições e na amostra inteira: o GAM com o mesmo limiar guarda os mesmos blocos?
   (cerca de 11 ajustes de 4 s por partição). (b) O `gam.ad` em 3 réplicas na `mixed` (`n` 500 e 1000) e na
   `inhomogeneous` em `n = 2000`, com teto de tempo por ajuste: o custo, e o número que um parecerista pediria.
3. **E11.2c, se a sonda 2(a) der a mesma estrutura no GAM** [especificação opus/high no cartão antes de
   qualquer ajuste; execução sonnet/high; 1 a 2 h de rodada com o motor da Gram]: o modelo maior de R2.
4. **E11.6** com o escopo da §4.2 [uma a duas noites da desktop, com aviso].
5. **E12.1** com o orçamento da §4.4, medindo antes o custo fixo (referências e floats) num esqueleto
   compilado [uma sessão opus/high; o autor aprova].
6. **E12.2** no modo que a resposta da SS permitir (R1) [semanas do autor].
7. **E12.3 e E12.4** como no plano: o número por macro e a passada de coerência previnem a classe de erro do
   "9% contra 8%".
8. **E12.5 fechada** (começou no passo 0), com o reparo do `α` aplicado.
9. **E7.**

Saem: a E11.4 (R8), a P3 (R5), a S8 (R6). Nada do que já fechou se refaz.

## 4. As decisões que vêm

### 4.1 O desenho da E11.3b

Já aprovado (D133) e em código: a pergunta do cartão chegou depois da decisão. Mantenho, e exijo: (i) a
conferência do D89 como no `desenho-E11.3.md` §8, sem afrouxar (as 20 partições, as cinco células em
`n = 2 000`, o braço de cerca de 60 000); (ii) na tabela da aplicação, o tempo com o motor que o `auto`
escolhe, e o motor dito; (iii) o tempo como resposta à M8, não como vantagem: com a Gram o WAFC chega a
segundos e o `gam.reml` já está em 4 s; (iv) se alguma partição divergir em `(J, λ, t)`, o artigo relata o
`grpreg` e menciona o motor como implementação, sem rodada de ajuste fino.

### 4.2 A E11.6: o que vai a 100 réplicas

| Linhas | Células e `n` | Vai a 100? | Por quê |
|---|---|---|---|
| `gam.reml.thr`, `bsgl.thr`, `klopp.thr`, `bsgl.mcp`, `wafc.raw` (G1) | `scale`, `inhomogeneous.snr1`, `mixed.snr1`; 1000 | sim | tabela de estrutura do corpo; a diferença pareada da `scale` é a única afirmação de estrutura do estimador; as duas regras saem dos mesmos ajustes |
| as mesmas | `inhomogeneous`, `mixed`; 1000 | não (30, supp) | controle; todos chegam a 0,83 a 1,00 com `cv1se` |
| `wafc` periódico, `wafc.poly`, `wafc.poly2`, `gam.reml`, `gam.gcv`, `oracle` (G2) | `trend`, `trend.inhom`; 500, 1000 | sim | linhas do corpo que respondem à M5 |
| `wafc.int`; `poly` nas células periódicas | as do G2 | não (30, supp) | D128; o custo da opção |
| `gam.ad` (G4) | `inhomogeneous`, `mixed`; 500, 1000 | sim, se a sonda 2(b) medir até uma noite | a M7 com a célula que um parecerista pediria; teto de tempo por ajuste, falha contada como na D123 e na D126 |
| `gam.ad` | `inhomogeneous`; 2000 | só se a sonda medir menos de cerca de 10 min por ajuste | senão o artigo diz que não rodou e por quê |
| `gam.ad` em `smooth` e `uneven`; GAM com limiar na `scale` em 2000; sensibilidade | | não | nenhuma afirmação depende deles; o GAM com limiar custa 10 ajustes por réplica, cada um da ordem dos 3 806 s da `mixed` em 2000 |

Custo, por proporção das rodadas medidas (o cartão mede em 3 réplicas): o G1 nas três células, cerca de
40 h de CPU (a E9.1b, cinco células e 30 réplicas, projetou 32,3 h e rodou em 3 h 14 min em 10
trabalhadores; o `wafc.g1` não precisa repetir, a produção já tem 100); o G2 nas duas células, cerca de
30 h; o `gam.ad`, a medir.

### 4.3 As bandas (E11.4)

Não entram agora; a lacuna fica na Discussão, numa frase precisa, e a aplicação mostra a frequência de cada
bloco nas 20 partições como medida de estabilidade da estrutura (custo zero; os números existem). Razões:
(i) é um subitem da M8, e nenhum dos dois "o que mudaria o veredito" do parecer o cita; (ii) custa duas
tarefas, rodadas de cobertura e uma página de um corpo que já precisa perder 33; (iii) bootstrap depois de
seleção pelo LASSO não é consistente sem correção (Chatterjee e Lahiri, 2011 `[VERIFICAR]`), e uma banda
de cobertura medida sem explicação é alvo fácil. Volta numa revisão, se um parecerista pedir. A E11.4a deixa
de esperar a RV1: sai (R8).

### 4.4 O esqueleto da E12.1

| Seção | Hoje (`ms_7.aux`) | Alvo | O que fica |
|---|---|---|---|
| 1 Introdução | 6 (p. 2 a 7) | 3 | o problema, o que existe, as contribuições na ordem de R4 |
| 2 Modelo | 6 (p. 8 a 13) | 4 | modelo, identificação, base, desenho de produtos, estimador |
| 3 Teoria | 20 (p. 14 a 33) | 8 | hipóteses; a taxa principal; a Gram (Proposition 2); o oráculo (Theorem 2); o limiar e o risco do limiarizado; o `rem:wide`; a cota inferior citada |
| 4 Computação | 7 (p. 34 a 40) | 2,5 | o programa convexo; o motor da Gram num parágrafo; `(J, λ)` e o limiar com as duas regras; a opção `poly` |
| 5 Simulação | 12 (p. 41 a 52) | 7 | desenho em 1,5; uma tabela de predição (WAFC, oráculo, `gam.reml`, `gam.gcv`, `gam.ad`, `klopp`, `bsgl`); uma de estrutura (o G1, as duas regras); as linhas da `trend`; uma figura |
| 6 Aplicação | 9 (p. 53 a 61) | 5 | o Marylebone periódico (e o maior, se R2 passar); predição contra os quatro splines; frequência dos blocos; uma figura |
| 7 Discussão | 1 (p. 62) | 1,5 | onde perde (`smooth`, `uneven`, `n = 2000`); o que fica aberto (limiar sem teoria, `p` e `q` crescentes como conjectura, inferência, taxa com `poly`) |
| Referências e fecho | cerca de 10 | 6 | de 61 a cerca de 40 entradas |
| Total | 73 | 37 | folga de 3 para floats |

Saem do corpo: a taxa lenta (Proposition 3) para o supp; o LASSO coordenado do artigo (R6); a §4.2 vira um
parágrafo; os detalhes da §5.2 vão ao supp; a Beijing (§6.4) fica no supp com todos os splines, ou sai; o
Marylebone com a data como moduladora sai (o periódico o substitui; o degrau de 2003 é de Carslaw, 2005, e o
GAM o reproduz). A ordem dos argumentos é a de R4.

### 4.5 O alvo

Manter a SS (D5, D129), com regra de troca declarada antes da E12.2: troca-se se o esqueleto compilado não
couber em 40 páginas com as referências sem tirar do corpo o oráculo ou a aplicação, ou se a resposta da SS
sobre IA não for compatível com o modo de escrita que o autor sustenta. Reserva: a EJS, se a autoria do texto
cumprir a política da IMS (sem teto; valoriza a teoria; o suplemento cabe); senão a CSDA (Q1 em 2025, sem
teto, regra da Elsevier sobre texto gerado). JCGS (cerca de 35 páginas) e *Technometrics* (25) não cabem na
extensão nem no foco; *Statistics and Computing* é Q2 (D120) e fica fora da ordem Q1 (R9).

### 4.6 A pergunta 116 e a P3

O artigo oferece `poly = d`, com `d` do usuário, e recomenda `d = 2` para moduladoras não periódicas pelos
números: o `poly2` erra 16% e 15% menos que o `poly1` na `trend` (1,088 contra 1,297; 1,142 contra 1,340),
empata na `trend.inhom`, custa cerca de 1% a mais nas células não homogêneas periódicas (contra o periódico:
1,019 e 1,010 contra 1,010 e 1,007 na `inhomogeneous`; 1,030 e 1,015 contra 1,020 e 1,014 na `mixed`), ganha
na `smooth` periódica (1,028 e 1,062 contra 1,045 e 1,087) e leva até o dobro do tempo (290 contra 141 s na
`mixed`, `n = 1000`). Concordo com o orquestrador nisso. Discordo em dois pontos: (i) o artigo não pode dizer
que "a taxa está provada para `d = 1`" do WAFC, porque o Corolário 17 é do LASSO coordenado; o que entra é o
Lema 20 (aproximação de ordem exata `min(s, d + 1/2)`, para todo `d` e qualquer estimador) e uma frase dizendo
que a taxa do LASSO em blocos com `poly` está aberta; (ii) a P3 não roda: testa uma conjectura sobre o
estimador coordenado e não muda nada do que o artigo pode afirmar (R5).

### 4.7 As que vêm chegando

- A regra do limiar no artigo: as duas em toda tabela de estrutura e na aplicação (R7); a orientação de uso,
  `cv1se` por padrão e `cv` com sinal fraco, pelo número das `snr1` (0,62 e 0,47 contra 0,06 a 0,08).
- O destino da Beijing e do Marylebone com a data (§4.4).
- O resumo: as frases que o G1 e a M4 desmentem como estão (estrutura em toda réplica, predição melhor sem
  qualificar) e o custo, se entrar, só com muitos blocos.
- A E11.1c: se a auditoria achar erro no Lema 20, a opção `poly` entra só com os números.

## 5. Riscos

| Risco | O que derruba | Teste barato |
|---|---|---|
| Extensão e template | devolução na recepção (a SS confere na entrada) | o esqueleto compilado com referências e floats, antes da E12.2 |
| Política de IA | devolução ou problema ético, também nas reservas | um e-mail à SS agora (R1) |
| "A aplicação não acrescenta ao GAM" | rejeição pela M6 | a sonda 2(a), cerca de 15 min; R2 se der igual |
| Erro de prova achado tarde | revisão maior, ou a confiança no supp inteiro | a E12.5 começa já, o `α` primeiro (R3); a S8 fora (R6) |
| "Custo" afirmado em geral | o parecerista acha o contraexemplo nas tabelas do artigo | custo só com muitos blocos (R4) |
| Taxa do `poly` atribuída ao WAFC | um parecerista atento acha | a frase da §4.6 (R5); a E11.1c avisada |
| "A vantagem é o teto de `k` do spline" | a predição sai dos argumentos | o artigo diz o D82; a sonda 2(b) antecipa o `gam.ad` |
| Regra do limiar trocada entre células e aplicação | acusação de escolha a posteriori | as duas regras em toda tabela (R7), sem custo |
| A E11.3b diverge do `grpreg` em alguma partição | a resposta à M8 fica no protótipo | o recuo já está no desenho (§5 de lá); relata-se o `grpreg` |
| Coautor indisponível para a E12.5 | submissão sem leitura humana | confirmar nome e data agora |

## 6. O que o plano faz a mais

- **A E11.4 (bandas):** duas tarefas de opus e sonnet, rodadas de cobertura e uma página do corpo, por um
  subitem da M8 (§4.3).
- **A P3:** testa a conjectura do estimador coordenado (§4.6).
- **100 réplicas para toda linha nova:** só as do corpo precisam (§4.2).
- **A S8 (LASSO coordenado):** 908 das 3 209 linhas de prova do supp (S1 a S8), para uma opção que não é o
  método, e a parte com mais problemas na auditoria (E10.4e: 1 erro, 4 lacunas, 16 imprecisões).
- **O Marylebone com a data:** `q = 1` na prática (M6), e o periódico o substitui.
- **A granularidade da E12.2:** oito tarefas de redação por modelo. Se R1 puser o autor a escrever, o
  trabalho de modelo vira rascunho e conferência, mais barato e conforme às políticas lidas.

## 7. Mudanças propostas, da mais importante à menos

**R1. Consultar a SS sobre IA agora e decidir quem escreve a E12.2.**
- *Muda:* D95 ("sem consulta prévia à revista"), o momento da D119 (a política da SS "se lê antes da E7") e
  a E12.2 do plano (§4).
- *Entra:* o autor pergunta à SS agora; até a resposta, a E12.2 se desenha como "o autor escreve; os modelos
  rascunham, conferem números, notação e coerência".
- *Ganho:* tira um risco binário e tardio que vale também para as reservas: a IMS não deixa a IA escrever o
  artigo nem seções inteiras; a Elsevier proíbe o uso direto do texto gerado (`alvo-revista.md` §7).
- *Custo:* um e-mail; semanas de redação do autor.
- *Risco de mudar:* uma E12 mais lenta. *De não mudar:* descobrir na E7, com o texto pronto, que ele não
  serve à revista nem à reserva.

**R2. A aplicação no regime de muitos blocos.**
- *Muda:* o efeito da D130. A E11.5 saiu por depender de linhas que passassem o G1, mas a `scale` é onde o
  G1 passou (+30, z 3,1) e onde o WAFC prediz melhor que todos (1,431 contra 1,497 do `gam.reml` e 1,568 do
  `klopp`, `g1-table.csv`), e a aplicação do corpo tem 4 blocos.
- *Entra:* se a sonda 2(a) mostrar a mesma estrutura no GAM com o mesmo limiar, uma E11.2c: um modelo
  pré-especificado com mais blocos, nos mesmos dados e com a mesma resposta (por exemplo, `{1, nox, ws}` por
  `{wd, hr, dia do ano}`, nove blocos de moduladoras periódicas; o cânion de Marylebone motiva `ws` modulado
  por `wd`, e a física é do autor); especificação, partições e critério no cartão antes de qualquer ajuste;
  o GAM com o mesmo limiar ao lado; relata-se o que der.
- *Ganho:* é a única mudança ao alcance que pode produzir o que o parecer diz que mudaria o veredito (uma
  aplicação "em que a seleção de estrutura responda a uma pergunta que o GAM não responde"). Na minha leitura,
  é o que mais move a chance na SS.
- *Custo:* uma sessão opus/high (especificação), uma sonnet/high (execução), 1 a 2 h de rodada com a Gram;
  uma a duas páginas no lugar de outras.
- *Risco de mudar:* caminho de bifurcações, contido pela pré-especificação e pelo relato; pode empatar de
  novo, e então o corpo fica com o modelo de 4 blocos. *De não mudar:* a M6 fica como está.

**R3. A leitura humana das provas começa já.**
- *Muda:* D90 (depois da E12.2).
- *Entra:* o coautor lê o `supp_7`, S4 a S7, agora, na ordem da `auditoria-provas.md` (o `α` primeiro, que
  muda S6, S7 e S8).
- *Ganho:* a E12.5 sai do caminho crítico; o que o coautor achar entra na redação, não depois dela.
- *Custo:* reler trechos renumerados depois da E12.
- *Risco de mudar:* baixo. *De não mudar:* um erro achado depois da E12.2 refaz texto, ou a submissão sai
  sem a leitura que o parecer pediu (correção 7).

**R4. A abertura do artigo.**
- *Muda:* "o artigo abre por predição e custo" (D97, D129).
- *Entra:* abre pelo problema (várias moduladoras, coeficientes não homogêneos, que moduladora age em que
  coeficiente) e pelo estimador convexo único com garantia; contribuições: (1) a teoria do desenho aditivo de
  produtos, com a cota inferior para `q ≥ 2` com dependência e o regime `s/(2s+1) < s' ≤ 1/2`; (2) o limiar
  como dispositivo geral, provado para o WAFC e mostrado nos concorrentes (o G1 como resultado); (3) a
  computação. A predição entra qualificada por célula e `n`; o custo, só com muitos blocos (`mixed`: 79
  contra 430 s em 1000 e 246 contra 3 806 s em 2000; `scale`: 78 contra 440 s).
- *Ganho:* nenhuma frase da primeira página que as tabelas desmintam: com poucos blocos o WAFC é mais lento
  (`inhomogeneous`: 56 contra 47 s em 1000; aplicação: 193 contra 4,1 s), e a predição perde em `n = 2000` e
  nas células `smooth` e `uneven`.
- *Custo:* nenhum; a E12.1 não foi escrita.
- *Risco de mudar:* o artigo parece mais teórico, o que a SS aceita. *De não mudar:* o parecerista acha o
  contraexemplo da frase de abertura nas tabelas do próprio artigo.

**R5. A pergunta 116 sem taxa atribuída ao WAFC, e sem a P3.**
- *Muda:* a recomendação do orquestrador no `ESTADO.md` (pergunta 116) e a P3 da D136.
- *Entra:* como na §4.6.
- *Ganho:* nenhuma afirmação falsa sobre o que a teoria cobre. *Custo:* uma frase.
- *Risco de mudar:* nenhum. *De não mudar:* a M2 reaparece na fronteira, agora com uma frase errada.

**R6. O LASSO coordenado sai do artigo.**
- *Muda:* a estrutura do suplemento; a opção continua no software (D43).
- *Entra:* no máximo uma frase no corpo; a comparação numérica que já existe (na `scale`, `lasso.cv1se`
  1,609 e estrutura 0,47 contra 1,458 e 0,65 do WAFC).
- *Ganho:* o supp perde cerca de um quarto das provas; menos leitura para o coautor e o parecerista; somem
  o erro E3 e as lacunas da E10.4e; um estimador só na mensagem.
- *Custo:* um resultado secundário; a taxa do `poly`, que é do coordenado, fica sem onde morar, o que é
  coerente com R5.
- *Risco de mudar:* "por que blocos?" responde-se com os números. *De não mudar:* um erro numa seção
  secundária contamina a confiança no suplemento inteiro.

**R7. As duas regras do limiar em toda tabela de estrutura e na aplicação.**
- *Muda:* a leitura por célula do G1 (plano §2) e a "linha da aplicação" (D107), como apresentação.
- *Entra:* `cv` e `cv1se` lado a lado para todo método; a orientação de uso pelo sinal.
- *Ganho:* tira a acusação de regra escolhida por célula. *Custo:* nenhum (mesmos ajustes).
- *Risco de mudar:* a vantagem de estrutura fica visivelmente restrita ao `cv1se`, que é o caso. *De não
  mudar:* o parecerista a acha sozinho.

**R8. A E11.4 sai do caminho.**
- *Muda:* a E11.4 do plano (§4) e a dependência da E11.6 nela (D130).
- *Entra:* como na §4.3.
- *Ganho:* duas tarefas, rodadas de cobertura e uma página. *Custo:* um parecerista pode pedir bandas.
- *Risco de mudar:* o pedido vem na revisão, e responde-se então, com tempo. *De não mudar:* semanas e uma
  página por um subitem, com risco de crítica à validade do bootstrap.

**R9. O alvo com regra de troca e reserva condicionada.**
- *Muda:* a reserva incondicional da D129 (EJS).
- *Entra:* como na §4.5.
- *Ganho:* a troca, se vier, antes da redação e não depois. *Custo:* nenhum.
- *Risco de mudar:* nenhum. *De não mudar:* a reserva pode ser inviável pelo modo de escrita.

## Conferências

```
Rscript wafc/scripts/15-digest.R results/tables/core/summary.csv --cells inhomogeneous,mixed \
  --methods wafc.cv1se,wafc.cv,oracle,gam.reml,gam.gcv --cols rmse_f_mean,chosen_mean,top_fraction --ratio gam.reml
Rscript wafc/scripts/15-digest.R results/tables/core/summary.csv --cells smooth,uneven \
  --methods wafc.cv1se,oracle --cols rmse_f_mean,chosen_mean --ratio gam.reml
Rscript wafc/scripts/15-digest.R results/tables/core/summary.csv --cells inhomogeneous,mixed,smooth \
  --n 1000,2000 --methods wafc.cv1se,gam.reml,bsgl,klopp --cols time_median,exact_support,rmse_f_mean
Rscript wafc/scripts/15-digest.R results/tables/scale/summary.csv --cols rmse_f_mean,exact_support,time_median
grep -E '^"?scale' wafc/cache/e91c/g1-table.csv
Rscript -e 'd <- read.csv("wafc/cache/e92c/g2.csv"); print(d[grepl("poly", d$method),
  c("method","cell","n","ratio","vsper","time")], row.names = FALSE)'
grep -c bibitem manuscript/ms_7.bbl                       # 61
grep -E 'newlabel\{sec:' manuscript/ms_7.aux              # páginas de início das seções
wc -l manuscript/k7/supp-S0*.tex                          # S1 a S8: 3 209 linhas; S8: 908
sed -n '84,106p;791,814p;1009,1040p' derivations/10-termo-polinomial.tex
```
