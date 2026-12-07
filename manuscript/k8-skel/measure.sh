#!/usr/bin/env bash
# E12.1: compila o esqueleto num modo (fixed, calib, full) e mede, em paginas fracionarias,
# onde comeca cada secao (zref-savepos), o tamanho de cada uma e o total de paginas.
# Uso: bash measure.sh <modo>     saida: measure-<modo>.txt e skel-<modo>.pdf
set -euo pipefail
cd "$(dirname "$0")"
mode=${1:-full}
job=skel-$mode
latexmk -pdf -silent -jobname="$job" \
  -pdflatex="pdflatex -interaction=nonstopmode -halt-on-error %O '\def\skelmode{$mode}\input{%S}'" \
  skel.tex > "$job.build.txt" 2>&1 || { echo "falhou: veja $job.build.txt e $job.log"; tail -20 "$job.log"; exit 1; }
# rodada extra para as posicoes assentarem
latexmk -pdf -silent -g -jobname="$job" \
  -pdflatex="pdflatex -interaction=nonstopmode -halt-on-error %O '\def\skelmode{$mode}\input{%S}'" \
  skel.tex >> "$job.build.txt" 2>&1
pages=$(pdfinfo "$job.pdf" | awk '/^Pages:/{print $2}')
top=$(grep -o 'SKEL-TOP=[0-9]*' "$job.log" | head -1 | cut -d= -f2)
th=$(grep -o 'SKEL-TEXTHEIGHT=[0-9]*' "$job.log" | head -1 | cut -d= -f2)
errs=$(grep -c '^!' "$job.log" || true)
undef=$(grep -c 'undefined' "$job.log" || true)
perl -e '
  my ($aux,$top,$th,$pages,$mode,$errs,$undef)=@ARGV;
  open my $fh, "<", $aux or die; my (%page,%y);
  while (<$fh>) {
    next unless /\\zref\@newlabel\{([^}]*)\}\{(.*)\}\s*$/;
    my ($l,$p)=($1,$2);
    if ($l =~ /^(.*)-pg$/) { my $k=$1; my ($pg)=$p=~/\\abspage\{(\d+)\}/; $page{$k}=$pg; }
    elsif ($p =~ /\\posy\{(-?\d+)\}/) { $y{$l}=$1; }
  }
  my @keys = sort { ($page{$a}+($top-$y{$a})/$th) <=> ($page{$b}+($top-$y{$b})/$th) } grep { defined $page{$_} && defined $y{$_} } keys %page;
  printf "modo %s: %d paginas no PDF; erros %d; avisos com undefined %d\n", $mode, $pages, $errs, $undef;
  printf "%-10s %6s %8s %8s\n", "marca", "pagina", "posicao", "ate a prox.";
  for my $i (0..$#keys) {
    my $k=$keys[$i]; my $f = $page{$k} - 1 + ($top-$y{$k})/$th;
    my $len = $i < $#keys ? ($page{$keys[$i+1]} - 1 + ($top-$y{$keys[$i+1]})/$th) - $f : $pages - $f;
    printf "%-10s %6d %8.2f %8.2f\n", $k, $page{$k}, $f, $len;
  }' "$job.aux" "$top" "$th" "$pages" "$mode" "$errs" "$undef" | tee "measure-$mode.txt"
# no modo floats: a altura de cada float com a legenda, em pontos e em paginas de texto
if [[ "$mode" == floats ]]; then
  grep -o 'SKEL-FLOAT=[0-9.]*pt' "$job.log" | cut -d= -f2 | tr -d pt \
    | awk -v th="$th" 'BEGIN{n=split("T1 F1 T2 T3 T4 T5 F2",f," ")} {printf "%s %8.1f pt %5.2f p\n", f[NR], $1, $1/(th/65536)}' | tee -a "measure-$mode.txt"
fi
