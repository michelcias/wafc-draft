# RV1: revisão independente do caminho, do parecer até aqui
modelo: opus   esforço: max (pedido do autor em 2026-12-07)   máquina: desktop (só leitura)
quando: depois de fecharem E11.1a, E11.1b, E11.2 e E11.3a, e antes das decisões do autor (aprovar o
desenho da E11.3b, o aviso da E11.6, o esqueleto da E12.1, a versão `k = 8`). Roda sozinha, ou ao lado
só da E11.1c (auditoria do lema), que não muda nenhuma dessas decisões. A E11.4a espera esta revisão.
objetivo: o autor quer um olhar independente, que não é o do orquestrador. Partindo do parecer
(`docs/parecer-wafc.html`) e do plano feito em cima dele (`docs/plano-fase2.md`), e de tudo o que a fase 2
mediu e decidiu, responder: (1) qual o melhor caminho daqui à submissão; (2) qual a melhor recomendação
para cada decisão que vem (as quatro acima, e as que você vir chegando); (3) o que o plano deixou de fora
ou está fazendo a mais. O critério de tudo é a qualidade do trabalho e a chance de publicação, no alvo
(*Statistica Sinica*, D5, D129) ou, se a revisão concluir assim, noutro.
postura: você é um segundo parecerista que também conhece o processo. Não defenda o que foi feito nem o
que o orquestrador recomendou: as recomendações dele estão no `ESTADO.md` e nas decisões, e você pode
discordar de qualquer uma, com a razão. A prioridade é o critério (qualidade do trabalho e chance de
publicação), acima de qualquer decisão já tomada: o autor autorizou (2026-12-07) que a revisão proponha
mudar decisões dele, inclusive ratificadas (a rota, os vereditos dos gates, o alvo, o corte da E11.5), e a
própria estrutura do trabalho (do artigo, do plano, da divisão corpo e suplemento, até a tese central),
quando o critério pedir. Para cada mudança proposta: a decisão ou a parte que muda, o que entra no lugar,
o ganho esperado no critério, o custo e o risco de mudar contra o de não mudar.
lê (nesta ordem; o resto do repositório só por `grep` pontual, citado no relatório):
1. `docs/parecer-wafc.html` inteiro (o parecer: objeções M1 a M8 e o que pediu).
2. `docs/plano-fase2.md` inteiro (a leitura do parecer, os quatro gates com o critério, a rota, as tarefas).
3. `docs/ESTADO.md` inteiro (onde está, o quadro, o que não reabrir).
4. `docs/estado/decisoes.md` de D83 em diante (as decisões da fase 2: `sed -n "/^| D83 /,\$p"`).
5. `docs/estado/diario-2026-12.md` inteiro (o que cada etapa mediu) e, de `docs/estado/diario-2026-11.md`, só
   os blocos que o 2026-12 citar.
6. `docs/alvo-revista.md` (alvo, reservas, política de IA, D119, D120).
7. `manuscript/k7/ms-0-front.tex`, `ms-1-introduction.tex` e `ms-7-discussion.tex` (como o artigo se vende
   hoje); das outras seções, só o que precisar conferir.
8. Os handoffs ou blocos do diário das E11.1a, E11.1b, E11.2 e E11.3a, que já estarão integrados quando
   esta tarefa abrir, e `docs/desenho-E11.3.md`.
escreve: `docs/revisao-RV1.md` (novo) e `docs/handoff-RV1.md`.
o relatório (`docs/revisao-RV1.md`), em português, direto, com números e referências ao que leu:
1. Veredito em 10 linhas: o artigo, como vai ficar com a Rota A, responde ao parecer? Qual a chance na
   *Statistica Sinica* e o que mais a move.
2. Objeção por objeção (M1 a M8): o que a fase 2 respondeu, com o número que responde; o que ficou
   aberto; o que um parecerista ainda escreveria.
3. O caminho: a sequência de tarefas que você recomenda daqui à submissão (pode cortar, juntar, reordenar
   ou acrescentar tarefa do plano), com o custo e o porquê de cada mudança.
4. As decisões que vêm, uma por uma, com a recomendação e a razão: aprovar ou não o desenho da E11.3b (o
   que exigir do desenho); a E11.6 (que células e linhas vão às 100 réplicas, o que não vale o custo); as
   bandas (E11.4: entrar ou deixar a lacuna na Discussão); o esqueleto da E12.1 (o que fica no corpo das 40
   páginas, a ordem dos argumentos depois de G1 não passar, D97, D129); o alvo (manter a *Statistica
   Sinica* ou não, e a ordem das reservas).
   E a pergunta 116 do `ESTADO.md`: o `poly2` (que o G2 aprovou, D124) ou o `poly1` (o único que o lema
   da E11.1b, `derivations/10-termo-polinomial.tex`, sustenta em taxa) como a opção do artigo, e se a
   conferência P3 (rodada) vale o custo.
5. Riscos: o que, se der errado, derruba a submissão; e o teste barato que o antecipa.
6. O que o plano faz a mais (custo sem efeito na aceitação).
7. As mudanças de decisão ou de estrutura que você propõe (pode ser nenhuma), cada uma no formato da
   postura, da mais importante para a menos.
handoff: os itens 1, 4 e 7 em forma de lista curta, e as perguntas ao autor, numeradas a partir da que o
`ESTADO.md` indicar como próxima, cada uma com a recomendação.
não faz: commit, push, `git add`, download, rodada, ajuste, edição de qualquer arquivo fora dos dois da
lista (nem do `ESTADO.md`, das decisões, do plano ou do manuscrito).
handoff: `docs/handoff-RV1.md`
