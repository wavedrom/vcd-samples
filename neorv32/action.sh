#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

STOP_TIME="${STOP_TIME:-100us}"
NEORV32_REPO="${NEORV32_REPO:-https://github.com/stnolting/neorv32.git}"

# Install dependencies (only in GitHub Actions)
if [[ -n "$GITHUB_ACTIONS" ]]; then
  sudo apt-get update
  sudo apt-get install -y ghdl gtkwave brotli gzip
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

# Clone NEORV32 RTL if NEORV32_HOME is not provided
if [[ -n "$NEORV32_HOME" && -d "$NEORV32_HOME/rtl/core" ]]; then
  RTL_DIR="$NEORV32_HOME/rtl/core"
else
  git clone --depth 1 "$NEORV32_REPO" "$WORK_DIR/neorv32"
  RTL_DIR="$WORK_DIR/neorv32/rtl/core"
fi

BUILD_DIR="$WORK_DIR/build"
mkdir -p "$BUILD_DIR"

# Import NEORV32 RTL (replacing default IMEM image with our demo image) + testbench
find "$RTL_DIR" -type f -name '*.vhd' ! -name 'neorv32_imem_image.vhd' \
  -exec ghdl -i --std=08 --workdir="$BUILD_DIR" --ieee=standard --work=neorv32 {} +
ghdl -i --std=08 --workdir="$BUILD_DIR" --ieee=standard --work=neorv32 \
  "$SCRIPT_DIR/neorv32_imem_image.vhd" "$SCRIPT_DIR/tb.vhd"

# Elaborate testbench (inside BUILD_DIR so e~tb.o and tb stay temporary)
(cd "$BUILD_DIR" && ghdl -m --work=neorv32 --workdir="$BUILD_DIR" --std=08 tb)

GHDL_RUN_OPTS=(
  --work=neorv32
  --workdir="$BUILD_DIR"
  --std=08
  tb
  --max-stack-alloc=0
  --ieee-asserts=disable
  --assert-level=error
  "--stop-time=$STOP_TIME"
)

# 1) Generate VCD, Brotli-compressed VCD, and FST (via vcd2fst to preserve tb scope)
(cd "$BUILD_DIR" && ghdl -r "${GHDL_RUN_OPTS[@]}" --vcd="$WORK_DIR/dump.vcd")
brotli -q 9 -f -o dump.vcd.br "$WORK_DIR/dump.vcd"
vcd2fst "$WORK_DIR/dump.vcd" dump.fst

# 2) Generate GHW and Gzip-compressed GHW
(cd "$BUILD_DIR" && ghdl -r "${GHDL_RUN_OPTS[@]}" --wave="$WORK_DIR/dump.ghw")
gzip -9 -c "$WORK_DIR/dump.ghw" > dump.ghw.gz

ls -lh dump.vcd.br dump.fst dump.ghw.gz

# GitHub Actions: commit and push
if [[ "$GITHUB_EVENT_NAME" == "push" || "$GITHUB_EVENT_NAME" == "workflow_dispatch" ]]; then
  git config --local user.email "github-actions[bot]@users.noreply.github.com"
  git config --local user.name "github-actions[bot]"
  git add dump.vcd.br dump.fst dump.ghw.gz
  if ! git diff --staged --quiet; then
    git commit -m "Update NEORV32 traces from simulation [skip ci]"
    git pull --rebase
    git push
  fi
fi

# GitHub Actions: add summary
if [[ -n "$GITHUB_STEP_SUMMARY" ]]; then
  cat >> "$GITHUB_STEP_SUMMARY" <<EOF
## NEORV32 Pipeline Simulation Results

Simulation completed successfully!

### View Waveform

- [View NEORV32 (VCD Brotli)](https://wavedrom.live/?github=${GITHUB_REPOSITORY}/trunk/neorv32/dump.vcd.br&github=${GITHUB_REPOSITORY}/trunk/neorv32/dump.waveql&github=${GITHUB_REPOSITORY}/trunk/neorv32/demo.lst)
- [View NEORV32 (FST)](https://wavedrom.live/?github=${GITHUB_REPOSITORY}/trunk/neorv32/dump.fst&github=${GITHUB_REPOSITORY}/trunk/neorv32/dump.waveql&github=${GITHUB_REPOSITORY}/trunk/neorv32/demo.lst)
- [View NEORV32 (GHW Gzip)](https://wavedrom.live/?github=${GITHUB_REPOSITORY}/trunk/neorv32/dump.ghw.gz&github=${GITHUB_REPOSITORY}/trunk/neorv32/dump.waveql&github=${GITHUB_REPOSITORY}/trunk/neorv32/demo.lst)

EOF
fi
