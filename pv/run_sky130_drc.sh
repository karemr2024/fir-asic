#!/usr/bin/env bash
# Physical verification of the streamed SKY130 layout with the open-source
# KLayout decks shipped in the sky130A PDK.
#
# Runs the full sign-off runset (front-end, back-end and off-grid rule groups)
# and the metal pattern-density macro, then prints a violation count per run.
# Safe to re-run: every output file is overwritten in place.
#
#   ./run_sky130_drc.sh <layout.gds> [top_cell]
#
# The GDS and the PDK are deliberately kept outside this repository, so both
# paths are taken from the environment and defaulted for this machine.
set -euo pipefail

KLAYOUT="${KLAYOUT:-/Applications/klayout.app/Contents/MacOS/klayout}"
PDK_KLAYOUT="${PDK_KLAYOUT:-$HOME/.ciel/sky130A/libs.tech/klayout}"
OUT_DIR="${OUT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/out}"
THREADS="${THREADS:-8}"

DRC_DECK="$PDK_KLAYOUT/drc/sky130A_mr.drc"
DENSITY_DECK="$PDK_KLAYOUT/drc/met_min_ca_density.lydrc"

gds="${1:-${GDS:-}}"
if [ -z "$gds" ]; then
    echo "usage: $0 <layout.gds> [top_cell]" >&2
    exit 2
fi
top="${2:-${TOP:-$(basename "$gds" .gds)}}"

for f in "$KLAYOUT" "$DRC_DECK" "$DENSITY_DECK" "$gds"; do
    [ -e "$f" ] || { echo "missing: $f" >&2; exit 1; }
done

mkdir -p "$OUT_DIR"
echo "layout   : $gds"
echo "top cell : $top"
echo "output   : $OUT_DIR"

# Rule groups default to false in sky130A_mr.drc, so each one is requested
# explicitly. Without -rd feol=true the runset only checks metal and vias.
run_drc() {
    local name=$1; shift
    echo
    echo "== $name"
    "$KLAYOUT" -b -r "$DRC_DECK" \
        -rd "input=$gds" \
        -rd "top_cell=$top" \
        -rd "report=$OUT_DIR/sky130_drc_$name.lyrdb" \
        -rd "thr=$THREADS" \
        "$@" > "$OUT_DIR/sky130_drc_$name.log" 2>&1
}

run_drc full -rd feol=true -rd beol=true -rd offgrid=true
run_drc feol -rd feol=true -rd beol=false -rd offgrid=false
run_drc beol -rd feol=false -rd beol=true -rd offgrid=true

echo
echo "== density"
"$KLAYOUT" -b -r "$DENSITY_DECK" \
    -rd "input=$gds" \
    -rd "top_cell=$top" \
    -rd "report=$OUT_DIR/sky130_density.lyrdb" \
    > "$OUT_DIR/sky130_density.log" 2>&1

echo
python3 - "$OUT_DIR" <<'PY'
"""Summarize the KLayout report databases written by this script."""
import collections
import pathlib
import re
import sys
import xml.etree.ElementTree as ET

out = pathlib.Path(sys.argv[1])

print(f"{'run':<10}{'rule categories':>17}{'violations':>12}")
for name in ("full", "feol", "beol"):
    db = out / f"sky130_drc_{name}.lyrdb"
    if not db.exists():
        continue
    root = ET.parse(db).getroot()
    categories = {c.findtext("name") for c in root.iter("category")}
    hits = collections.Counter(
        i.findtext("category").strip("'") for i in root.iter("item")
    )
    print(f"{name:<10}{len(categories):>17}{sum(hits.values()):>12}")
    for rule, count in hits.most_common():
        print(f"    {rule}: {count}")

# The density macro only enforces the maximum side of the rule (it requires the
# non-metal complement to be at least 40%). The SKY130 minimum is 35% for
# li1 through met4 and 45% for met5, checked in 700x700 um windows, which a core
# smaller than one window cannot be evaluated against.
MINIMUM = {"li1": 0.35, "m1": 0.35, "m2": 0.35, "m3": 0.35, "m4": 0.35, "m5": 0.45}
log = (out / "sky130_density.log").read_text(errors="replace")
rows = [
    (layer, 1.0 - float(value))
    for layer, value in re.findall(r"^(\w+)_ca_density is ([\d.]+)", log, re.M)
]
if rows:
    print(f"\n{'layer':<8}{'density':>10}{'minimum':>10}")
    for layer, density in rows:
        floor = MINIMUM.get(layer)
        print(f"{layer:<8}{density:>9.1%}{'' if floor is None else f'{floor:>9.0%}'}")
PY
