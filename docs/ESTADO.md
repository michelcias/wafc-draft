# Estado do trabalho

**Última atualização:** 2026-12-06.
**Fase:** 2, a resposta ao parecer interno ([`parecer-wafc.html`](parecer-wafc.html)).
O plano é o [`plano-fase2.md`](plano-fase2.md), ratificado (D83 a D90).
**Etapa corrente:** lote de 2026-12-05: L15 e E10.5 fechadas, L16 parcial;
E9.1a, E10.4a e E9.3a fechadas; E9.1b pronta à espera do aviso; cartões de
E10.3, E10.4 b a e e E10.7.
**Versão viva do manuscrito:** `k = 7` (`manuscript/ms_7.tex`, `supp_7.tex`,
`references_7.bib`; o texto em `manuscript/k7/`, uma seção por arquivo). É o
texto limpo da `k = 6`, com a rodada `colR1` aceita (D86), mais a `colR2`
em curso (E10.7, E10.3b): **73 e 114 páginas**, contra o teto de 40. As versões 1 a 6 ficam intactas.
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
  em 3 réplicas; o G2 está pronto para rodar (E9.2b).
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
| E9.2b, rodar o G2 | pronta: commit e aviso do autor; `wafc/cache/e92a/run-e92b.sh`, 2,8 h em 10 trab. | script | |
| E9.3a, `bam` com AR(1) | **fechada** em 2026-12-06 (AR(1) tira 0,8% e 0,7% do `gam.reml`; o quadro não muda) | sonnet/high | |
| E9.3b, marylebone periódica | **fechada** em 2026-12-06: `+cv` iguala o melhor spline (razão 1,0004, dif. 0,0025 ± 0,0056), `wd` e `hr` em 20/20, modal 16/20; `+cv1se` 1,019 e modal 11/20. **G3(b) passa, não forte** (D107 a D109) | sonnet/high | |
| E9.4v, viabilidade do G4 | **fechada** em 2026-12-06: `bs = "ad"` com `by` roda no `mgcv` 1.9-4, também no `bam` fREML (3,4 s contra 98 s do `gam`); `inhomogeneous`, 3 réplicas, razão WAFC/`ad` 0,968 (`n = 500`) e 0,924 (`n = 1000`), uma réplica acima de 1,05; trend filtering aditivo fora (D114); `k` como o `gam.reml` da produção (D115) | sonnet/high | |
| E9.4a, preparar o G4 | **fechada** em 2026-12-06: `bs`/`m` no `wafc_fit_gam` (padrão idêntico; junção do `gam.reml` 6/6); `gam.ad` e `gate4.yaml`; testes 193 → 196, 0 falhas; `PAIRING OK`; fumaça, réplica 1: razão WAFC/`gam.ad` 1,088 (`n = 500`) e 0,917 (`n = 1000`) (perguntas 104 e 105) | sonnet/high | |
| E9.4b, rodar o G4 | pronta: commit e aviso do autor; `wafc/cache/e94a/run-e94b.sh`, ~3 min em 10 trab.; depois `pair-g4.R` | script | |
| L15, citações do parecer | **fechada** em 2026-12-05 (pergunta 79) | | |
| L16, revistas e política de IA | parcial (2026-12-05); o resto é a L17 | | |
| L17, conferências no navegador | cartão (Claude in Chrome no A65-LIV; CAPTCHA é do autor) | sonnet/medium | |
| E10.3, frases sem número novo | proposta **fechada** em 2026-12-06 (8 pontos; blocos em `docs/handoff-E10.3.md`, que fica até a E12, D105) | opus/high | |
| E10.3b, aplicar a E10.3 na `k = 7` | **fechada** em 2026-12-06 (8 pontos e 5 escolhas em `colR2`; 27 trocas "constant term"; ms 71→73 p., supp 113→114 p.; perguntas 89 a 92, hoje D103 a D106) | sonnet/medium | |
| E10.4, auditoria das provas | **fechada** em 2026-12-06: `docs/auditoria-provas.md`, 3 erros (o `α` fixo, a constante do Lemma S5.3, o passo do Lemma S8.1), 11 lacunas, 44 imprecisões, com a ordem de leitura da E12.5 | | |
| E10.4k, Lemma S5.3 e (2.5) | **fechada** em 2026-12-06: o reparo B fica de pé (D102); o fator `2λ` confere nos 13 usos | | |
| E10.5, constantes em `p` e `q` | **fechada** em 2026-12-05 (Conjectura; D93) | | |
| E10.5b, o item do `08` e `s_n` | **fechada** em 2026-12-06 | | |
| E10.6, sensibilidade | **fechada** em 2026-12-06 (E10.6b): pareamento 0/900; a estrutura exata da `cv1se` não muda em nenhuma das 30 comparações; o `rmse_f` varia de −3,5% a +25%, e só o `db4` passa de 10% fora da `null` (+25% `smooth`, +19% `uneven`); frase do supp para a E12 (D113) | sonnet/medium | |
| E10.7, VCBART no supp | **fechada** em 2026-12-06 (tabela gerada, 27 linhas; supp 111 → 113 páginas; o ano do Deshpande à L17) | sonnet/low | |
| a rota | | autor | G1 a G4 |
| E11, E12, E7 | | | a rota |

## 4. Perguntas que pedem o autor

As de 101 a 103 viraram D116 a D118; as de 99 e 100, D114 e D115; as de 96 a 98, D111 a D113; as de 93 a 95, D107 a D109 (e D110, o `WaveBased`); as de 89 a 92, D103 a D106; as de 83 a 88, D97 a D102 (2026-12-06).
As de 78 a 82 e as herdadas 12, 13 e 14 viraram D91 a D96 (2026-12-06).
A próxima pergunta nova é a 106; a próxima decisão, D119.

- **104 (E9.4a):** o argumento `m` do `wafc_fit_gam` casa por
  correspondência parcial com o `method` do `wafc_competitor` (contornado
  no bloco do G4). Recomendação: corrigir no `competitors.R` (o `method`
  nomeado ou depois do `...`) num cartão curto de código antes da E11.2,
  que vai usar o `bs = "cc"`; não bloqueia o G4.
- **105 (E9.4a):** na busca de `k` do `gam.ad`, o `k = 5` sai sempre (a
  base da penalidade com `m = 5` não cabe) e, na réplica 1 de `n = 500`, o
  `k = 40` saiu por posto; os dois ficam no `gam_k.csv`. Recomendação:
  manter a regra da produção (candidato que não ajusta sai e fica
  registrado), como a D115 pede.

## 5. Próximo passo

1. **Em curso:** nada; as rodadas E9.2b (G2, 2,8 h) e E9.4b (G4, ~3 min)
   esperam o commit e o aviso do autor.
2. **Autor:** o commit, o aviso das duas rodadas, as perguntas 104 e
   105; a L17 (CAPTCHAs). O `renv.lock` já tem o `WaveBased` 2.10-1 (D112).
3. **Ao regerar tabela ou figura para a `k = 7`:** os geradores
   (`manuscript/tables/make-*.R`, `figures/make-*.R`) ainda escrevem
   `\color{colR1}` no float; trocar por `colR2` ou tirar (E12.3).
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
