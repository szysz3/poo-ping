#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE="${OPENSCAD_IMAGE:-openscad/openscad:bookworm}"
BACKEND="${OPENSCAD_BACKEND:-Manifold}"
OUT_DIR="${OUT_DIR:-$SCRIPT_DIR/stl}"
SCAD_FILE=""
EXTRA_DEFS=()
TARGETS=()

# Production parts: "scad_path:part_to_render:output_stl_name" (strictly 1 model -> 1 STL)
NODE_SPECS=(
  "cad/node_enclosure.scad:enclosure:enclosure.stl"
  "cad/node_enclosure.scad:lid:lid.stl"
  "cad/node_enclosure.scad:shield:solar_shield.stl"
  "cad/node_enclosure.scad:c_arm:c_clamp_arm.stl"
  "cad/node_enclosure.scad:pvc_hub:pvc_hub.stl"
  "cad/node_enclosure.scad:pvc_head:pvc_sensor_head.stl"
)

RING_SPECS=(
  "cad/rim_ring.scad:saddle_arc_a:ring_saddle_arc_a.stl"
  "cad/rim_ring.scad:saddle_arc_plain:ring_saddle_arc_plain.stl"
  "cad/rim_ring.scad:gate_arc:ring_gate_arc.stl"
  "cad/rim_ring.scad:plain_arc:ring_plain_arc.stl"
)

BAFFLE_SPECS=(
  "cad/sensor_cup_and_baffle.scad:sensor_cup:sensor_cup.stl"
  "cad/sensor_cup_and_baffle.scad:xps_flange:xps_flange.stl"
)

GATEWAY_SPECS=(
  "cad/gateway_case.scad:base:gateway_base.stl"
  "cad/gateway_case.scad:lid:gateway_lid.stl"
)

DEFAULT_SPECS=(
  "${NODE_SPECS[@]}"
  "${RING_SPECS[@]}"
  "${BAFFLE_SPECS[@]}"
  "${GATEWAY_SPECS[@]}"
)

OPTIONAL_SPECS=(
  "cad/node_enclosure.scad:gasket:gasket.stl"
)

usage() {
  cat <<'EOF'
Export PooPing OpenSCAD models to individual binary STL files (1 model -> 1 STL) using Docker OpenSCAD.

Usage:
  ./export_stl.sh [options] [preset|target ...]

Presets:
  (no args)   Export all 14 individual production STL models
  node        Export the 6 node enclosure, canopy, C-clamp, and PVC tripod STLs
  ring        Export the 4 bolted 360-degree rim ring arc STLs
  baffle      Export the proud-horn sensor cup and XPS pipe flange STLs
  gateway     Export the 2 snap-fit Heltec V3 gateway STLs
  all         Export all 14 production STLs plus optional TPU gasket

Targets:
  cad/node_enclosure.scad:
    enclosure, lid, solar_shield, c_clamp_arm, pvc_hub, pvc_sensor_head, gasket

  cad/rim_ring.scad:
    ring_saddle_arc_a, ring_saddle_arc_plain, ring_gate_arc, ring_plain_arc, ring_assembly_preview

  cad/sensor_cup_and_baffle.scad:
    sensor_cup, xps_flange

  cad/gateway_case.scad:
    gateway_base, gateway_lid

Options:
  -f, --file <scad>    OpenSCAD file to use for following target names (default: auto-detected)
  -o, --out <dir>      Output directory for STL files (default: ./stl)
  -D <var=val>         Pass an extra OpenSCAD -D override (repeatable)
  --backend <name>     OpenSCAD backend: Manifold (default, fast) or CGAL
  --image <ref>        Docker image (default: openscad/openscad:bookworm)
  -l, --list           List available presets and targets
  -h, --help           Show this help

Examples:
  ./export_stl.sh                      # Export all 14 production STLs
  ./export_stl.sh ring                 # Export only the 4 rim ring arc STLs
  ./export_stl.sh sensor_cup           # Export a single model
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
    local bn
    bn="$(basename "$SCAD_FILE" .scad)"
    SPECS+=("${SCAD_FILE}:${t}:${bn}_${t}.stl")
    return
  fi

  case "$t" in
    node)     SPECS+=("${NODE_SPECS[@]}") ;;
    ring)     SPECS+=("${RING_SPECS[@]}") ;;
    baffle)   SPECS+=("${BAFFLE_SPECS[@]}") ;;
    gateway)  SPECS+=("${GATEWAY_SPECS[@]}") ;;
    all)      SPECS+=("${DEFAULT_SPECS[@]}" "${OPTIONAL_SPECS[@]}") ;;
    enclosure)              SPECS+=("cad/node_enclosure.scad:enclosure:enclosure.stl") ;;
    lid)                    SPECS+=("cad/node_enclosure.scad:lid:lid.stl") ;;
    shield|solar_shield)    SPECS+=("cad/node_enclosure.scad:shield:solar_shield.stl") ;;
    c_arm|c_clamp_arm)      SPECS+=("cad/node_enclosure.scad:c_arm:c_clamp_arm.stl") ;;
    pvc_hub)                SPECS+=("cad/node_enclosure.scad:pvc_hub:pvc_hub.stl") ;;
    pvc_head|pvc_sensor_head) SPECS+=("cad/node_enclosure.scad:pvc_head:pvc_sensor_head.stl") ;;
    gasket)                 SPECS+=("cad/node_enclosure.scad:gasket:gasket.stl") ;;
    saddle_arc_a|ring_saddle_arc_a)         SPECS+=("cad/rim_ring.scad:saddle_arc_a:ring_saddle_arc_a.stl") ;;
    saddle_arc_plain|ring_saddle_arc_plain) SPECS+=("cad/rim_ring.scad:saddle_arc_plain:ring_saddle_arc_plain.stl") ;;
    gate_arc|ring_gate_arc)                 SPECS+=("cad/rim_ring.scad:gate_arc:ring_gate_arc.stl") ;;
    plain_arc|ring_plain_arc)               SPECS+=("cad/rim_ring.scad:plain_arc:ring_plain_arc.stl") ;;
    ring_assembly_preview)                  SPECS+=("cad/rim_ring.scad:ring_assembly_preview:ring_assembly_preview.stl") ;;
    sensor_cup)             SPECS+=("cad/sensor_cup_and_baffle.scad:sensor_cup:sensor_cup.stl") ;;
    xps_flange)             SPECS+=("cad/sensor_cup_and_baffle.scad:xps_flange:xps_flange.stl") ;;
    gateway_base)           SPECS+=("cad/gateway_case.scad:base:gateway_base.stl") ;;
    gateway_lid)            SPECS+=("cad/gateway_case.scad:lid:gateway_lid.stl") ;;
    *:*)
      local scad_part="${t%%:*}"
      local p_name="${t#*:}"
      local bn
      bn="$(basename "$scad_part" .scad)"
      SPECS+=("${scad_part}:${p_name}:${bn}_${p_name}.stl")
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
  local out_file="$3"

  if [[ ! -f "$SCRIPT_DIR/$scad_rel" ]]; then
    echo "Error: OpenSCAD file not found: $SCRIPT_DIR/$scad_rel" >&2
    exit 1
  fi

  local out_path="$OUT_DIR/$out_file"
  printf "Exporting %-32s ... " "$out_file"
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
  IFS=':' read -r scad_part_file part_name out_stl <<< "$spec"
  export_one "$scad_part_file" "$part_name" "$out_stl"
done

echo
echo "Done! STL files saved to: $OUT_DIR"
