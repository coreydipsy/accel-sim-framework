#!/usr/bin/env bash
set -euo pipefail

echo "=== run_sm_sweep starting ==="
echo "PWD: $(pwd)"
echo "TIME: $(date)"
echo

# Basic sanity checks so it fails loudly if you're not in the repo root
for f in ./util/job_launching/run_simulations.py ./util/job_launching/monitor_func_test.py ./util/job_launching/get_stats.py; do
  if [[ ! -f "$f" ]]; then
    echo "ERROR: missing $f"
    echo "You are probably not in the accel-sim-framework repo root."
    exit 1
  fi
done
echo "Found util/job_launching scripts ✅"
echo

SM_COUNTS=(SM_60 SM_100 SM_120 SM_160 SM_200)
CFG_BASE="ECE511_TITANV-SASS"

declare -A TAGDIR=(
  ["ece511-rodinia-3.1"]="./hw_run/rodinia-3.1/11.0"
  ["ece511-parboil"]="./hw_run/parboil/11.0"
  ["ece511-polybench"]="./hw_run/polybench/11.0"
)

BENCHES=(ece511-rodinia-3.1 ece511-parboil ece511-polybench)

echo "SM_COUNTS: ${SM_COUNTS[*]}"
echo "BENCHES:   ${BENCHES[*]}"
echo

run_one() {
  local bench="$1"
  local sm="$2"

  local cfg="${CFG_BASE}-${sm}"
  local job="ece511-${bench#ece511-}-${sm}"         # e.g. ece511-rodinia-3.1-SM_60
  local tag="${TAGDIR[$bench]}"
  local out_csv="ece511_${bench#ece511-}-${sm}.stats.csv"

  echo "----------------------------"
  echo "SUBMIT bench=$bench sm=$sm"
  echo "cfg=$cfg"
  echo "tag=$tag"
  echo "job=$job"
  echo "Command:"
  echo "./util/job_launching/run_simulations.py -B $bench -C $cfg -T $tag -N $job"
  echo

  ./util/job_launching/run_simulations.py \
    -B "$bench" \
    -C "$cfg" \
    -T "$tag" \
    -N "$job"

  echo
  echo "Monitor:"
  echo "  ./util/job_launching/monitor_func_test.py -v -N $job"
  echo "After it finishes, stats:"
  echo "  ./util/job_launching/get_stats.py -C $cfg -B $bench > $out_csv"
  echo "----------------------------"
  echo
}

for sm in "${SM_COUNTS[@]}"; do
  echo
  echo "########################"
  echo "### SM sweep: $sm"
  echo "########################"

  for bench in "${BENCHES[@]}"; do
    run_one "$bench" "$sm"
    echo "Waiting for you... press Enter to submit the next job."
    read -r -p "Press Enter to continue..."
  done
done

echo "=== run_sm_sweep done (all jobs submitted) ==="
