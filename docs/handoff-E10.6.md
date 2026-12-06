# Handoff E10.6: sensibilidade do WAFC à base e ao pedaço (preparar)

## 1. O que foi feito
- `wafc-studies/config/sens.yaml` (novo): 5 células do `core` (definições idênticas), `n = 1000`, 30 réplicas, 6 métodos.
- `wafc-studies/R/methods.R`: bloco novo no fim ("Sensitivity of the WAFC..."), `sens_method()`; nada acima mudou.
  Linhas novas, cada método dá `<m>.cv1se` e `<m>.cv`:
  `wafc.db4`, `wafc.db6`, `wafc.db10` (Daublets 4, 6, 10), `wafc.sym8` (Symmlets 8),
  `wafc.b4`, `wafc.b14` (pedaço 4 e 14; o padrão é `ceiling(log n)` = 7).
- `wafc/cache/e106/`: `check-pairing.R/.log`, `smoke/`, `smoke.log`, `run-e106.sh`.
- Pedaço: o `wafc()` TEM `block.size` (passa pelo `cv.wafc` via `...`); a variante é de fato rodável. Padrão 7 → 4 e 14.
- Base: a variante troca a tabela (`wtable`) e passa `family`, `filter.size`, `prec.wavelet` ao `cv.wafc` (sem isso a `wafc` recusa a tabela). Os argumentos de `wtable`/`wbasis` são `filter.size` e `prec.wavelet` (ponto), conferidos por chamada: Daublets 4, 6, 10 e Symmlets 8 constroem.

## 2. Conferência
| Item | Resultado |
|---|---|
| Pareamento (`check-pairing.log`) | PAIRING OK: 5 células, definição igual ao `core`, 0/30 réplicas diferentes, `tuning` igual ao do `wafc` nos 6 métodos |
| Fumaça (1 réplica × 5 células × 6 métodos = 30 unidades, 10 trabalhadores) | 0 falhas, 0 erros de linha, 60 linhas; 3,7 min de parede |
| Tempo por unidade (s, média; máx.) | b14 68 (110); b4 70 (92); db10 67 (94); db4 77 (91); db6 67 (92); sym8 68 (94) |
| Por célula (s, média) | mixed 96; inhom. 78; null 75; smooth 55; uneven 45 |

Comando: `cd wafc-studies && Rscript ../wafc/cache/e106/check-pairing.R` e
`Rscript scripts/01_simulate.R --config=config/sens.yaml --out=../wafc/cache/e106/smoke --workers=10 --reps=1`.

**Custo projetado** (900 unidades × ~70 s ≈ 17,4 h de CPU): ≈ **1,8 h de parede em 10 trabalhadores**, mais a cauda (o `mixed` é o mais lento, ~96 s). Só a réplica 1 mediu; a variação entre réplicas não foi medida.

Rodada, só com o aviso do autor, da raiz do `wafc-draft`:
```bash
mkdir -p wafc/cache/e106/run
setsid nohup bash wafc/cache/e106/run-e106.sh 10 > wafc/cache/e106/run/run.out 2>&1 < /dev/null &
```
PID em `wafc/cache/e106/run/run.pid`; marcas `e106 start` (com o commit) e `e106 end ... exit=` em `run/run.log`; retomável.

## 3. Para o ESTADO
- E10.6 preparada: `sens.yaml` + 6 métodos, pareamento OK, fumaça limpa, ~1,8 h em 10 trabalhadores; falta a rodada (aviso do autor).
- Lição: variante de base precisa de `family`/`filter.size` no `cv.wafc`, não só da tabela.

## 4. Perguntas em aberto
1. Daublets 4 e 6 usam tabela de interpolação, e o `wtable` avisa que ela não é recomendada para filtros curtos (baixa regularidade). A fumaça rodou assim (aviso suprimido). Trocar por avaliação exata nessas duas?
2. Pedaço: 4 e 14 (metade e dobro de 7, com 3,5 arredondado para 4). Serve?
3. Os testes do compêndio: não há pasta `tests/` em `wafc-studies/`, então nenhum teste de configuração foi rodado; o `check-pairing.R` é a conferência.
4. A rodada não escreve em `results/`; a tabela sai de `scripts/02_aggregate.R` sobre `wafc/cache/e106/run` (não testado aqui).
