# Desenho da E11.2c: a aplicação no regime de muitos blocos (D144, RV1 R2)

Congelado em 2026-12-07 às 06:59 (-03), antes de qualquer ajuste com a resposta. Nada abaixo muda depois
do primeiro ajuste; o que a leitura pedir de diferente vai ao handoff como desvio declarado.

Autoria das escolhas: o executor da E11.2c, a partir do ponto de partida da RV1 (R2), pelo mandato do
autor ao orquestrador (D144). A física é do autor: cada linha da §2 está aqui para ele rever, e a revisão
dele, se mudar a especificação, abre uma rodada nova com outro nome, nunca uma correção desta.

## 1. O modelo

Mesmos dados, mesma resposta e mesmas linhas da `marylebone.periodic` (Marylebone Road, MY1, 1998-01-01 a
2004-12-31, as horas de 2005 fora de todo ajuste). Base nova do compêndio: `marylebone.many`.

- Resposta: `no2 + o3` (oxidante total, ppb), como na periódica.
- Coeficientes (`x`, p = 3): `one` (fundo de oxidante, ppb), `nox` (NOx/100, a inclinação do oxidante em
  NOx, isto é, a fração primária de NO2 mais o que o canal local acrescenta), `ws` (velocidade do vento do
  ERA5, m/s, sem reescala).
- Moduladoras (`u`, q = 3), todas periódicas em [0, 1), sem reescala, a base periodizada:
  `wd` = direção/360 (como na periódica); `hr` = (hora GMT + 0,5)/24 (como na periódica);
  `doy` = (dia do ano − 1 + (hora GMT + 0,5)/24)/(dias do ano civil, 365 ou 366).
- Nove blocos `g_lm`, l em {one, nox, ws}, m em {wd, hr, doy}; o nível `c_l` de cada coeficiente fica
  sempre.
- Fora: o dia da semana. A razão física existe (a frota do fim de semana tem menos ônibus e caminhões, e a
  fração primária de NO2 muda), mas a moduladora tem 7 valores: o `wafc_design` limita o nível dela a
  2 (4 funções sobre 7 pontos), e um suave cíclico sobre um fator de 7 níveis é desenho ruim para os dois
  métodos; o efeito principal do fim de semana é no nível de NOx, que já é covariável. Três blocos a mais
  (`one`, `nox`, `ws` pelo dia) para isso não se pagam. Fica como pergunta ao autor (§8).
  [Corrigido às 07:01, antes do primeiro ajuste: a versão congelada dizia que o `J` era comum e que o dia
  da semana levaria o teto a 2 em todos os blocos; o teto é por moduladora (`wafc/R/design.R:578`). A
  escolha não muda.]

## 2. Cada bloco: a razão física e o que se espera (a priori)

| Bloco | Razão física, em uma linha | Espera |
|---|---|---|
| one:wd | massa de ar: o fundo regional de O3 depende da origem do ar (continental a leste, atlântico a oeste) | manter |
| one:hr | ciclo diário do fundo: fotoquímica e mistura do O3 de cima pela camada limite | manter |
| one:doy | ciclo anual do fundo de O3 no hemisfério norte (máximo de primavera, fotoquímica de verão) | manter |
| nox:wd | o cânion: com o vento cruzando a rua, o receptor do lado sul vê emissão fresca ou ar recirculado | fronteira (a S1 o zera sob `cv1se` na amostra inteira) |
| nox:hr | a frota muda ao longo do dia (ônibus e diesel pesado de madrugada e de manhã), e com ela a fração primária | manter, perto da fronteira (S1: norma 1,90 contra limiar 1,89) |
| nox:doy | a fração primária pode mudar com a temperatura (catalisadores de oxidação), efeito pequeno; o degrau de 2003 não é periódico e cobre todos os dias do ano | zerar |
| ws:wd | o cânion de Marylebone: o efeito da ventilação depende de o vento correr ao longo da rua ou cruzá-la (vórtice) | manter (o bloco que motiva o modelo) |
| ws:hr | estabilidade: à noite o vento quebra a inversão e traz O3 de cima; de dia a camada já está misturada | manter |
| ws:doy | estabilidade sazonal (inversões de inverno); pequeno, e em parte já no ws:hr | zerar |

A expectativa é registro, não critério: a leitura (§5) não depende de ela acertar.

## 3. As partições

As 21 da aplicação periódica: a amostra inteira (split 0) e as 20 partições por semana (30% das semanas
em teste, 10 folds por semana no treino), com a semente da `marylebone.periodic`, não a da base nova. As
linhas são as mesmas e os blocos (semanas) também, logo as partições são idênticas às da periódica, o que
dá a comparação pareada 9 × 4 blocos no mesmo teste. O script confere (`stopifnot`) que treino e teste de
cada split têm o tamanho e a resposta dos da periódica. A chave da base nova entra em `seeds.keys` (lista
só acrescida); o compêndio, se um dia rodar a base por conta própria, sorteia outras partições: ver §8.

## 4. Os métodos

- `wafc`, como no compêndio: `cv.wafc` com o LASSO por blocos, `J` em {2, 3, 4} (a `hr` tem 24 valores),
  `(J, λ)` por validação cruzada nos folds por semana, e o limiar nas normas dos blocos com as duas
  regras: `wafc.cv1se` (a estrutura que o artigo lê) e `wafc.cv` (o preditor). Motor pelo `auto` (D89,
  D145; com n ≈ 40 000 e 9 × 16 colunas, o `auto` toma a Gram); o motor e o tempo ficam no registro.
- `gam.reml` com o limiar do G1 (`gam.reml.thr`): o ajuste do compêndio (`bam`, fREML, `bs = "cc"`, `knots`
  em [0, 1] nas três moduladoras, `k` comum por moduladora na grade {5, 10, 20, 40, 80}, cortada em 23 na
  `hr`) e o limiar pelas mesmas funções da S1 (`wafc_gthr_prepare`, `wafc_threshold_generic`, regras
  `cv1se` e `cv`), com os `knots` cíclicos nos reajustes por fold (o desvio declarado da S1, D148).
- Os splines da tabela de predição: `gam.reml`, `gam.gcv`, `gam.cv`, `gam.ar1`, como na periódica.
- Referência pareada, sem ajuste novo: as linhas `wafc.cv1se`, `wafc.cv` e `gam.reml` da periódica
  (4 blocos), lidas dos units do compêndio nas mesmas 20 partições.

## 5. O critério de leitura (congelado)

Por bloco e por método × regra (WAFC e GAM com o limiar; `cv1se` e `cv`), a frequência `f` com que o bloco
é mantido nas 20 partições, e o estado na amostra inteira.

1. Estado de um bloco num método: mantido estável se `f ≥ 0,90`; zerado estável se `f ≤ 0,10`; instável
   no resto.
2. Estrutura não trivial (de um método, numa regra): ao menos um bloco zerado estável e ao menos um mantido
   estável.
3. WAFC × GAM numa regra:
   - mesma estrutura: `|f_wafc − f_gam| ≤ 0,15` em todos os nove blocos e a amostra inteira idêntica;
   - estrutura diferente: algum bloco com `|f_wafc − f_gam| ≥ 0,25`, ou um bloco estável num método com
     estado oposto na amostra inteira do outro;
   - próxima: o resto.
   A regra que decide é a `cv1se` (a estrutura que o artigo lê); a `cv` se relata.
4. Predição: RMSE de teste médio nas 20 partições por linha; razão pareada de cada linha contra o melhor
   dos quatro splines em cada partição (como a tabela de predição) e do WAFC de 9 blocos contra o de 4,
   mesma regra. Ganho se a razão média é < 0,995 e a linha vence em ≥ 15 de 20; empate se a razão média
   está em [0,995, 1,005]; perda no resto.

## 6. A frase que cada resultado autoriza

- A. Estrutura não trivial no WAFC (`cv1se`) e diferente da do GAM com o mesmo limiar: "In a nine-block
  model of the oxidant at Marylebone Road, the WAFC keeps <mantidos> and sets <zerados> to zero in at
  least 18 of 20 partitions, while a cyclic spline with the same threshold <o que o GAM faz>." O modelo de
  9 blocos é candidato ao corpo (decisão do autor), com a predição da §5.4 ao lado.
- B. Estrutura não trivial e a mesma do GAM com o limiar (o empate da S1, de novo): "With nine blocks, the
  threshold selects the same structure on the wavelet and on the spline fit; the selection is a property of
  the threshold, and the WAFC reaches it in <t> s against <t> s." Pela R2, o corpo fica com o modelo de 4
  blocos; o de 9 vai ao suplemento ou sai.
- C. Estrutura trivial (todos os blocos mantidos estáveis, ou nenhum zerado estável) em ambos: "With about
  40 000 hours, every one of the nine modulations is supported by the data." Não há seleção a relatar; o
  corpo fica com o de 4 blocos.
- Em qualquer caso, a frase da predição pelo §5.4: "The nine-block WAFC predicts <x>% better / as well as
  / <x>% worse than the four-block model and than the best spline."

## 7. Execução

`wafc/scripts/21-app-many.R`, no molde do `19` (S1) e do `18` (D89): unidade = (split, método), com
`gthr` o limiar do GAM; cache em `wafc/cache/e112c/`; `pid` e `done`; `report` com a tabela da §5 e as
classes do critério calculadas pelo script. Uma partição medida antes; a rodada das 21 em segundo plano
(`setsid nohup`, `OPENBLAS_NUM_THREADS=1`, até 6 núcleos), autorizada pela D144 até 3 h.

## 8. Perguntas ao autor (não bloqueiam a rodada)

1. A física da §2, bloco a bloco; em especial `ws:wd` como o bloco que motiva o modelo.
2. O dia da semana fora (§1): entra se o autor quiser a fração primária pelo dia da semana, com 12 blocos.
3. A semente: a base nova usa a da periódica pelo script. Para o compêndio reproduzir a E11.2c sozinho,
   falta uma opção `seed_from` em `R/application.R` (fora da lista desta tarefa).
