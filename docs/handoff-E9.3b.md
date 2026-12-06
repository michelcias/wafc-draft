# Handoff E9.3b (passos 1 a 4 feitos; a rodada de 20 partições espera o aviso do autor)

## O que foi feito
- `wafc/scripts/17-app-periodic.R` (novo): modos `dry`, `fit <de> <até>
  [--workers W] [--methods a,b]`, `report`; cache por partição em
  `wafc/cache/e93b/split-<s>.csv`; `--final` recusado.
- `docs/aplicacao-candidatas.md`: seção nova com a especificação, os
  comandos e o `--dry`. **Numeração:** o cartão pede "12", mas a 12 já existe
  ("Estrutura, base por base"); entrou como **18**. Renumerar é com o
  orquestrador.
- O ajuste cíclico não existe em `wafc_fit_gam`: o script o obtém por
  substituição de texto do termo (`bs = 'cc'`, nós 0 e 1), sem editar
  `wafc/R/`. Proposta: um argumento `bs` no `wafc_fit_gam` (decisão do autor).

## O que a conferência mostrou
| conferência | resultado |
|---|---|
| `--dry`: linhas de 2005 nos dados e nas 20 partições | 0 e 0 |
| linhas / blocos (sem 2005) | 57 153 / 358 |
| treino / teste por partição | 39 731 a 40 461 / 16 692 a 17 422 |
| `wd` (1 505 valores) / `hr` (24 valores) | [0; 0,9986] / [0,0208; 0,9792] |
| ajuste cíclico de teste (3 000 linhas, k = 8) | `cyclic.smooth`, blocos 2 × 2 |

Comando: `Rscript wafc/scripts/17-app-periodic.R dry`.
`J` do WAFC de 2 a 4 (`2^J ≤ 16 < 24`); `k` do `gam` truncado em 23 na hora.

## Fumaça (passo 3), partição 1, 1 trabalhador, CPU livre (E9.1b acabou 04:36:00)
| método | rmse | tempo (s) | mantidos / `k` |
|---|---|---|---|
| wafc.cv1se (J = 3) | 13,978 | 36,3 | one:wd, one:hr |
| wafc.cv (J = 3) | 13,374 | 36,2 | os 4 blocos |
| gam.reml | 13,382 | 1,2 | k = 80,23 |
| gam.gcv | 13,386 | 2,7 | k = 80,23 |
| gam.cv | 13,381 | 4,9 | k = 20,20 |
| gam.ar1 | 13,536 | 0,3 | rho = 0,816 |

Todos finitos, sem erro; partição inteira 47,3 s (a busca do WAFC, 36 s, é
uma só para as duas linhas). `Rscript wafc/scripts/17-app-periodic.R fit 1 1`;
log em `wafc/cache/e93b/smoke.log`, linhas em `split-01.csv`.
**Custo projetado** (20 partições, a 47 s): 1 trabalhador ~16 min; 10
trabalhadores ~2 a 4 min (memória não medida). Passa de 15 min só em 1
trabalhador, então o comando fica aqui, sem rodar (a partição 1 já está em
cache e é pulada):

```bash
cd /home/michelcias/Documents/repo/wafc-draft && setsid nohup bash -c 'echo $$ > wafc/cache/e93b/run.pid; Rscript wafc/scripts/17-app-periodic.R fit 1 20 --workers 10 > wafc/cache/e93b/run.log 2>&1; echo "e93b end $(date -Is) exit=$?" >> wafc/cache/e93b/run.log' > /dev/null 2>&1 &
```

Depois: `Rscript wafc/scripts/17-app-periodic.R report`.

## O que entra no ESTADO
- E9.3b: script, `--dry` e fumaça prontos (47 s por partição; 20 partições ~16 min em 1 trabalhador, 2 a 4 min em 10); rodada à espera do aviso.
- Lição: o `wafc_fit_gam` não aceita `bs`; o cíclico vai por reescrita do termo.

## Perguntas em aberto
1. Numeração da seção (12 já existe; usei 18).
2. "Duas moduladoras mantidas": li como `wd` e `hr` ambas presentes em algum
   bloco mantido (não necessariamente no mesmo coeficiente). Confirmar.
3. "Estrutura estável": li como a estrutura (conjunto de blocos mantidos)
   mais frequente em 16 de 20 partições. Confirmar.
