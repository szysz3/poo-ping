#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE="${OPENSCAD_IMAGE:-openscad/openscad:bookworm}"
BACKEND="${OPENSCAD_BACKEND:-Manifold}"
OUT_DIR="${OUT_DIR:-$SCRIPT_DIR/stl}"
SCAD_FILE=""
EXTRA_DEFS=()
TARGETS=()

# Default production parts: strictly 1 model -> 1 STL file (no pre-arranged plates!)
DEFAULT_SPECS=(
  "case_v3.scad:enclosure"
  "case_v3.scad:lid"
  "case_v3.scad:shield"
  "case_v3.scad:c_arm"
  "case_v3.scad:pvc_hub"
  "case_v3.scad:pvc_head"
  "case_v4_ring.scad:saddle_arc_a"
  "case_v4_ring.scad:saddle_arc_plain"
  "case_v4_ring.scad:gate_arc"
  "case_v4_ring.scad:plain_arc"
  "case_v4_upgrades.scad:sensor_cup_v4"
  "case_v4_upgrades.scad:xps_flange"
  "gateway_case.scad:base"
  "gateway_case.scad:lid"
)

RING_SPECS=(
  "case_v4_ring.scad:saddle_arc_a"
  "case_v4_ring.scad:saddle_arc_plain"
  "case_v4_ring.scad:gate_arc"
  "case_v4_ring.scad:plain_arc"
)

UPGRADES_SPECS=(
  "case_v4_upgrades.scad:sensor_cup_v4"
  "case_v4_upgrades.scad:xps_flange"
)

V4_SPECS=(
  "${RING_SPECS[@]}"
  "${UPGRADES_SPECS[@]}"
)

GATEWAY_SPECS=(
  "gateway_case.scad:base"
  "gateway_case.scad:lid"
)

OPTIONAL_SPECS=(
  "case_v3.scad:gasket"
)

usage() {
  cat <<'EOF'
Export PooPing OpenSCAD models to individual binary STL files (1 model -> 1 STL) using Docker OpenSCAD.

Usage:
  ./export_stl.sh [options] [preset|target ...]

Presets:
  (no args)   Export all 14 individual production STL models (base node + v4 ring + v4 upgrades + gateway)
  v4          Export all 6 new v4 upgrade STLs (4x bolted ring arc types + cup v4 + XPS flange)
  ring        Export the 4 individual v4 bolted ring arc STLs (saddle_arc_a, saddle_arc_plain, gate_arc, plain_arc)
  upgrades    Export the 2 individual v4 sensor/XPS STLs (sensor_cup_v4, xps_flange)
  gateway     Export the 2 individual Heltec V3 gateway STLs (gateway_base, gateway_lid)
  all         Export all 14 production STLs plus optional TPU gasket

Targets:
  case_v3.scad parts:
    enclosure, lid, shield, c_arm, pvc_hub, pvc_head, gasket

  case_v4_ring.scad parts:
    saddle_arc_a, saddle_arc_plain, gate_arc, plain_arc, ring_assembly_preview

  case_v4_upgrades.scad parts:
    sensor_cup_v4, xps_flange

  gateway_case.scad parts:
    gateway_base, gateway_lid

  Or explicit "<file.scad>:<part>" syntax, e.g.:
    case_v4_ring.scad:saddle_arc_a

Options:
  -f, --file <scad>    OpenSCAD file to use for following target names (default: auto-detected)
  -o, --out <dir>      Output directory for STL files (default: ./stl)
  -D <var=val>         Pass an extra OpenSCAD -D override (repeatable)
  --backend <name>     OpenSCAD backend: Manifold (default, fast) or CGAL
  --image <ref>        Docker image (default: openscad/openscad:bookworm)
  -l, --list           List available presets and targets
  -h, --help           Show this help

Examples:
  ./export_stl.sh                      # Export all 14 individual production STLs
  ./export_stl.sh v4                   # Export only the 6 new v4 upgrade STLs
  ./export_stl.sh sensor_cup_v4        # Export a single model
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help|-l|--list)
      usage
      exit 0
      ;;
    -f|--file)
      [[ $# -ge 2 ]] || { echo "Error: $1 requires a file path" >&2; exit 1; }
      SCAD_FILE="$2"
      shift 2
      ;;
    -o|--out)
      [[ $# -ge 2 ]] || { echo "Error: $1 requires a directory path" >&2; exit 1; }
      OUT_DIR="$2"
      shift 2
      ;;
    -D)
      [[ $# -ge 2 ]] || { echo "Error: -D requires a VAR=VAL argument" >&2; exit 1; }
      EXTRA_DEFS+=("-D" "$2")
      shift 2
      ;;
    -D*)
      EXTRA_DEFS+=("-D" "${1#-D}")
      shift
      ;;
    --backend)
      [[ $# -ge 2 ]] || { echo "Error: --backend requires Manifold or CGAL" >&2; exit 1; }
      BACKEND="$2"
      shift 2
      ;;
    --image)
      [[ $# -ge 2 ]] || { echo "Error: --image requires a Docker image reference" >&2; exit 1; }
      IMAGE="$2"
      shift 2
      ;;
    --)
      shift
      while [[ $# -gt 0 ]]; do
        TARGETS+=("$1")
        shift
      done
      ;;
    -*)
      echo "Error: Unknown option: $1 (run --help for usage)" >&2
      exit 1
      ;;
    *)
      TARGETS+=("$1")
      shift
      ;;
  esac
done

# Resolve output dir to an absolute path inside or outside repo
mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"

if ! command -v docker >/dev/null 2>&1; then
  echo "Error: docker CLI not found in PATH." >&2
  exit 1
fi

if ! docker info >/dev/null 2>&1; then
  echo "Error: Docker daemon is not running or not reachable." >&2
  exit 1
fi

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
  echo "Error: Docker image '$IMAGE' not found locally." >&2
  echo "Pull it with: docker pull $IMAGE" >&2
  echo "Or pass --image <your-openscad-image>." >&2
  exit 1
fi

SPECS=()

append_target() {
  local t="$1"
  if [[ -n "$SCAD_FILE" ]]; then
    SPECS+=("${SCAD_FILE}:${t}")
    return
  fi

  case "$t" in
    v4)
      SPECS+=("${V4_SPECS[@]}")
      ;;
    ring)
      SPECS+=("${RING_SPECS[@]}")
      ;;
    upgrades)
      SPECS+=("${UPGRADES_SPECS[@]}")
      ;;
    gateway)
      SPECS+=("${GATEWAY_SPECS[@]}")
      ;;
    all)
      SPECS+=("${DEFAULT_SPECS[@]}" "${OPTIONAL_SPECS[@]}")
      ;;
    gateway_base)
      SPECS+=("gateway_case.scad:base")
      ;;
    gateway_lid)
      SPECS+=("gateway_case.scad:lid")
      ;;
    *:*)
      SPECS+=("$t")
      ;;
    ring_assembly_preview|saddle_arc_a|saddle_arc_plain|gate_arc|plain_arc)
      SPECS+=("case_v4_ring.scad:${t}")
      ;;
    sensor_cup_v4|xps_flange)
      SPECS+=("case_v4_upgrades.scad:${t}")
      ;;
    enclosure|lid|shield|sensor_cup|c_arm|rim_saddles|pvc_hub|pvc_head|gasket)
      SPECS+=("case_v3.scad:${t}")
      ;;
    *)
      echo "Error: Unknown target '$t'. Use --list to see valid targets, or pass -f <file.scad> <part>." >&2
      exit 1
      ;;
  esac
}

if [[ ${#TARGETS[@]} -eq 0 ]]; then
  SPECS=("${DEFAULT_SPECS[@]}")
else
  for target in "${TARGETS[@]}"; do
    append_target "$target"
  done
fi

export_one() {
  local scad_rel="$1"
  local part="$2"

  if [[ ! -f "$SCRIPT_DIR/$scad_rel" ]]; then
    echo "Error: OpenSCAD file not found: $SCRIPT_DIR/$scad_rel" >&2
    exit 1
  fi

  local base_name
  base_name="$(basename "$scad_rel" .scad)"
  local out_file="${base_name}_${part}.stl"
  local out_path="$OUT_DIR/$out_file"

  printf "Exporting %-42s ... " "$out_file"
  local start_ts end_ts elapsed
  start_ts="$(date +%s)"

  local cmd=(
    docker run --rm
    -v "$SCRIPT_DIR:/src:ro"
    -v "$OUT_DIR:/out"
    -w /src
    "$IMAGE"
    openscad
    "--backend=$BACKEND"
    --export-format=binstl
    -o "/out/$out_file"
    -D "part_to_render=\"$part\""
  )

  if [[ ${#EXTRA_DEFS[@]} -gt 0 ]]; then
    cmd+=("${EXTRA_DEFS[@]}")
  fi

  cmd+=("$scad_rel")

  local err_log
  err_log="$(mktemp)"
  if ! "${cmd[@]}" >/dev/null 2>"$err_log"; then
    echo "FAILED"
    cat "$err_log" >&2
    rm -f "$err_log"
    exit 1
  fi
  rm -f "$err_log"

  end_ts="$(date +%s)"
  elapsed="$((end_ts - start_ts))"

  local size_hr
  size_hr="$(ls -lh "$out_path" | awk '{print $5}')"
  echo "OK (${size_hr}, ${elapsed}s)"
}

echo "OpenSCAD image : $IMAGE (backend: $BACKEND)"
echo "Output folder  : $OUT_DIR"
echo "Parts to export: ${#SPECS[@]}"
echo

for spec in "${SPECS[@]}"; do
  scad_part_file="${spec%%:*}"
  part_name="${spec#*:}"
  export_one "$scad_part_file" "$part_name"
done

echo
echo "Done! STL files saved to: $OUT_DIR"
