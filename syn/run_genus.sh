#!/usr/bin/env bash
# Re-runnable Genus launch for fir_top. Removes only this script's outputs.
set -euo pipefail

SYN_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$SYN_DIR"

export PATH="/ECEnet/Apps1/linux/Cadence/DDI261/GENUS261/bin:/ECEnet/Apps1/linux/Cadence/DDI261/INNOVUS261/bin:${PATH:-}"

case ":${LM_LICENSE_FILE:-}:" in
    *5280@cadencelm.coe.neu.edu*) ;;
    *) export LM_LICENSE_FILE="5280@cadencelm.coe.neu.edu${LM_LICENSE_FILE:+:$LM_LICENSE_FILE}" ;;
esac

rm -rf out fv genus.log genus.cmd genus.logv genus.cmdv
mkdir -p out

exec genus -batch -files "$SYN_DIR/genus.tcl" -log "$SYN_DIR/out/genus"
