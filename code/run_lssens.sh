#!/bin/bash
# Low salinity sensitivity: nine full-resolution cases, four at a time.
# Each case is its own MATLAB process with one thread; the last runs alone.
cd "$(dirname "$0")"
M="/c/Program Files/MATLAB/R2026b/bin/matlab"
unset LSSENS_SMOKE
date +"start %F %T" > results/lssens_run.log
export LSSENS_THREADS=1
for wave in "0 1 2 3" "4 5 6 7"; do
  for k in $wave; do
    "$M" -batch "run_lowsal_sens($k)" > results/lssens_$k.log 2>&1 &
  done
  wait
  date +"wave [$wave] done %F %T" >> results/lssens_run.log
done
export LSSENS_THREADS=4
"$M" -batch "run_lowsal_sens(8)" > results/lssens_8.log 2>&1
date +"case 8 done %F %T" >> results/lssens_run.log
ls results/res_lssens_*.mat >> results/lssens_run.log 2>&1
