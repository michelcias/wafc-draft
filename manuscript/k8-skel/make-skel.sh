#!/usr/bin/env bash
# E12.1 (2026-12-07): gera as partes copiadas e o preenchimento do esqueleto da k = 8.
# Uso: bash make-skel.sh   (de qualquer pasta; trabalha em manuscript/k8-skel/)
# O que gera:
#   preamble.tex      o preambulo do ms_7.tex (do \documentclass ao \begin{document}, exclusive)
#   stmt/*.tex        os enunciados que ficam no corpo, copiados da k = 7 por intervalo de linha
#   back-ack.tex      os agradecimentos com as atribuicoes dos dados, sem a frase da Beijing
#   wordbank.txt      as palavras da prosa da k = 7 (secoes 1 a 7), na ordem, para o preenchimento
#   fill/*.tex        o preenchimento de cada subsecao: as palavras do budget.tsv, em paragrafos de
#                     ~130 palavras, frases de ~22, e as exibicoes de equacao do budget.tsv
#   nocite.tex        o \nocite das referencias que ficam no corpo (refs-keep.txt)
set -euo pipefail
cd "$(dirname "$0")"
K7=../k7
MS7=../ms_7.tex

# 1. preambulo: do \documentclass ate a linha antes de \begin{document}
a=$(grep -n '^\\documentclass' "$MS7" | cut -d: -f1)
b=$(grep -n '^\\begin{document}' "$MS7" | cut -d: -f1)
sed -n "${a},$((b-1))p" "$MS7" > preamble.tex

# 2. enunciados (arquivo, primeira e ultima linha) -> stmt/<nome>.tex
mkdir -p stmt fill
while read -r name file l1 l2 _; do
  [[ -z "$name" || "$name" == \#* ]] && continue
  { echo "% copiado de manuscript/k7/$file, linhas $l1 a $l2 (make-skel.sh)"; sed -n "${l1},${l2}p" "$K7/$file"; } > "stmt/$name.tex"
done <<'EOF'
# nome            arquivo da k = 7        linhas   (numero na k = 7 -> na k = 8)
prop-identif      ms-2-model.tex     47  55   # Proposition 1 -> Proposition 1
lem-basis         ms-2-model.tex     95 108   # Lemma 1 -> Lemma 1
ass-sample        ms-3-theory.tex     7  14   # Assumption 1
ass-X             ms-3-theory.tex    16  22   # Assumption 2
ass-U             ms-3-theory.tex    24  28   # Assumption 3
ass-basis         ms-3-theory.tex    30  35   # Assumption 4
ass-besov         ms-3-theory.tex    37  49   # Assumption 5
thm-main          ms-3-theory.tex    93 115   # Theorem 1 -> Theorem 1
prop-gram         ms-3-theory.tex   204 224   # Proposition 2 -> Proposition 2
thm-oracle        ms-3-theory.tex   277 306   # Theorem 2 -> Theorem 2
rem-wide          ms-3-theory.tex   511 514   # Remark 1 -> Remark 1
ass-sep           ms-3-theory.tex   616 622   # Assumption 6 -> Assumption 6
cor-threshold     ms-3-theory.tex   624 645   # Corollary 2 -> Corollary 1
cor-thrisk        ms-3-theory.tex   694 722   # Corollary 3 -> Corollary 2
EOF

# 3. agradecimentos: da linha do \section*{Acknowledgements} ao fim, sem a frase da Beijing
c=$(grep -n 'section\*{Acknowledgements}' "$K7/ms-8-back.tex" | cut -d: -f1)
sed -n "${c},\$p" "$K7/ms-8-back.tex" | perl -0777 -pe 's/Beijing Multi-Site.*?used\.\n//s' > back-ack.tex

# 4. banco de palavras: a prosa das secoes 1 a 7 da k = 7, sem comentarios nem matematica
for f in ms-1-introduction ms-2-model ms-3-theory ms-4-computation ms-5-simulation ms-6-application ms-7-discussion; do
  sed 's/%.*$//' "$K7/$f.tex"
done | perl -0777 -pe 's/\\begin\{(equation|align)\*?\}.*?\\end\{\1\*?\}//gs; s/\\\[.*?\\\]//gs; s/\$[^\$]*\$//g; s/\\[a-zA-Z]+\*?(\[[^\]]*\])?//g; s/[{}]//g' \
  | tr -s '[:space:]' '\n' | grep -E '^[A-Za-z][A-Za-z-]*[.,;:]?$' | tr -d '.,;:' > wordbank.txt

# 5. preenchimento: budget.tsv tem  id  palavras  exibicoes
nb=$(wc -l < wordbank.txt)
pos=1
while read -r id words disp; do
  [[ -z "$id" || "$id" == \#* ]] && continue
  awk -v n="$words" -v d="$disp" -v start="$pos" -v nb="$nb" '
    NR==FNR { w[NR]=$0; next }
    END {
      printf "%% preenchimento: %d palavras, %d exibicoes (make-skel.sh, budget.tsv)\n", n, d
      every = (d > 0) ? int(n/(d+1)) : n+1
      k = start
      for (i = 1; i <= n; i++) {
        word = w[k]; k = (k % nb) + 1
        if (i % 22 == 1) word = toupper(substr(word,1,1)) substr(word,2)
        printf "%s", word
        if (i % 22 == 0 || i == n) printf "."
        if (d > 0 && i % every == 0 && i < n) {
          printf "\n\\[\n  \\normn{\\widehat{f}-f}^{2} \\le C \\sum_{\\cv,\\md}\\min\\{\\pen^{2}, \\lVert \\btheta_{\\cv\\md} \\rVert^{2}\\} + \\frac{\\sigma^{2}\\log n}{n}\n\\]\n"
        } else if (i % 130 == 0 && i < n) printf "\n\n"
        else printf " "
      }
      printf "\n"
    }' wordbank.txt /dev/null > "fill/$id.tex"
  pos=$(( (pos + words - 1) % nb + 1 ))
done < budget.tsv

# 6. referencias que ficam no corpo
{ echo "% gerado por make-skel.sh de refs-keep.txt"; printf '\\nocite{%s}\n' "$(grep -v '^#' refs-keep.txt | awk '{print $1}' | paste -sd, -)"; } > nocite.tex
echo "make-skel: $(ls stmt | wc -l) enunciados, $(ls fill | wc -l) preenchimentos, $(grep -vc '^#' refs-keep.txt) referencias, banco de $nb palavras"
