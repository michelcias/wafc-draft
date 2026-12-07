#!/bin/bash
## ============================================================
## wafc/scripts/23-e116.sh -- the lines and cells that go to 100 replicates (E11.6)
## ============================================================
## Runs config/e116-{g1,g2,g4}.yaml of the compendium (decisions D141, D151).
## The replicates 1 to 30 of the gates are already under outputs/e116-*/units/
## (copied from wafc/cache/{e91b,e92b,e94b}/units) and are read, not refitted.
##
##   setsid nohup bash wafc/scripts/23-e116.sh > wafc-studies/outputs/e116.out 2>&1 &
##                                                   (from the root of wafc-draft)
##
## Two streams at once, 12 workers in all: G1 then G2 (8 workers), and G4
## (4 single-fit processes). Each gam.ad fit runs in its own R process with a
## cap of 30 min (D151); a fit killed at the cap leaves no unit and is a
## failure (D123, D126), recorded in outputs/e116-g4/status/. The replicate 18
## of inhomogeneous at n = 1000 is the failure of the gate (D126) and is not
## refitted. Each design is aggregated when it finishes and leaves the file
## outputs/e116-<g>/done. A stopped run is resumed by running this again.
## The PID of this script, leader of the process group, in outputs/e116.pid.
## ------------------------------------------------------------

set -u
W=${1:-8}
W4=${2:-4}
REPO=$(cd "$(dirname "$0")/../.." && pwd)
cd "$REPO/wafc-studies" || exit 1
O=outputs
L=$O/e116.log
echo $$ > "$O/e116.pid"
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 MKL_NUM_THREADS=1

mark() { echo "$* $(date -Iseconds)" >> "$L"; }

aggregate() {  # design, exit code of the fits
  Rscript scripts/02_aggregate.R --config=config/e116-$1.yaml > "$O/e116-$1/aggregate.log" 2>&1
  local code=$?
  mark "aggregate-$1 exit=$code"
  echo "fit=$2 aggregate=$code $(date -Iseconds)" > "$O/e116-$1/done"
}

design() {  # g1 or g2
  rm -f "$O/e116-$1/done"
  mark "fit-$1 start workers=$W"
  Rscript scripts/01_simulate.R --config=config/e116-$1.yaml --workers=$W > "$O/e116-$1/fit.log" 2>&1
  local code=$?
  mark "fit-$1 end exit=$code"
  aggregate $1 $code
}

## One gam.ad unit: cell n replicate.
gamad() {
  local cell=$1 n=$2 rep=$3
  local id=${cell}_n${n}_rep${rep}
  local unit=$(printf '%s/e116-g4/units/%s/n%s/gam.ad/rep%03d.rds' outputs "$cell" "$n" "$rep")
  [ -f "$unit" ] && return 0
  local t0=$(date +%s)
  timeout --kill-after=60 1800 Rscript scripts/01_simulate.R --config=config/e116-g4.yaml \
    --cells=$cell --sizes=$n --reps=$rep:$rep --workers=1 > outputs/e116-g4/status/$id.log 2>&1
  local code=$? status=done
  if [ ! -f "$unit" ]; then
    status=error
    { [ $code -eq 124 ] || [ $code -eq 137 ]; } && status=timeout
  fi
  echo "$cell,$n,$rep,$status,$code,$(($(date +%s) - t0))" > outputs/e116-g4/status/$id.csv
}
export -f gamad

g4() {
  rm -f "$O/e116-g4/done"
  mkdir -p "$O/e116-g4/status"
  mark "fit-g4 start processes=$W4"
  ## the costliest first
  for s in mixed:1000 mixed:500 inhomogeneous:1000 inhomogeneous:2000 inhomogeneous:500; do
    for r in $(seq 1 100); do
      [ "$s $r" = "inhomogeneous:1000 18" ] && continue
      echo "${s%:*} ${s#*:} $r"
    done
  done | xargs -P "$W4" -n 3 bash -c 'gamad "$@"' _
  local code=$?
  mark "fit-g4 end exit=$code"
  aggregate g4 $code
}

mark "e116 start commit=$(git -C "$REPO" rev-parse --short HEAD)"
g4 &
design g1
design g2
wait
mark "e116 end"
