#!/usr/bin/env bash
# Ordinary CPU path, no Lean, GPU, Julia or Python packages required.
set -euo pipefail
cd "$(dirname "$0")/.."; root="$PWD"
: "${TARSKIAN_CARGO:=$(command -v cargo)}"
export CARGO_TARGET_DIR="$root/target/quick-demo"
"$TARSKIAN_CARGO" build --release --offline
export TARSKIAN_LIB="$CARGO_TARGET_DIR/release/libtarskian.so"
export LD_LIBRARY_PATH="$CARGO_TARGET_DIR/release:${LD_LIBRARY_PATH:-}"
dest="$root/demos/conservative-transport/build/quick"
python3 demos/conservative-transport/python_demo.py 0 "$dest"
python3 demos/conservative-transport/check_certificate.py "$dest/certificate.json"
