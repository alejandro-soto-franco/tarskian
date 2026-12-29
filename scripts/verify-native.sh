#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."; root="$PWD"
: "${TARSKIAN_CARGO:=$(command -v cargo)}"
: "${TARSKIAN_RUSTC:=$(command -v rustc)}"
: "${TARSKIAN_LEAN:=$(command -v lean)}"
export TARSKIAN_LEAN TARSKIAN_RUSTC
export TARSKIAN_NATIVE_DIR="$root/native-x86/build"
# Existing source proof and native byte proof independent; default remains intact.
native-x86/verify.sh
(cd demos/conservative-transport; mkdir -p build/proof
 LEAN_PATH="$root/proof" "$TARSKIAN_LEAN" -o build/proof/Transport.olean Transport.lean
 LEAN_PATH="build/proof:$root/native-x86/build:$root/proof" "$TARSKIAN_LEAN" NativeTransport.lean
) | tee logs/transport-proof.log
! grep -E 'sorryAx|error:' logs/transport-proof.log
export LD_LIBRARY_PATH="$TARSKIAN_NATIVE_DIR:${LD_LIBRARY_PATH:-}"
export CARGO_TARGET_DIR="$root/target/native-x86"
"$TARSKIAN_CARGO" test --offline --features native-x86
"$TARSKIAN_CARGO" build --release --offline --features native-x86
export TARSKIAN_LIB="$CARGO_TARGET_DIR/release/libtarskian.so"
export LD_LIBRARY_PATH="$CARGO_TARGET_DIR/release:$LD_LIBRARY_PATH"
(
 ./build/c_client
 ./build/rust_client
 python3 clients/python_client.py
 python3 tests/ir_reference.py
 python3 tests/offset_exact.py
 julia --startup-file=no clients/julia_client.jl
 ./demos/conservative-transport/run.sh 0 build/native-cpu
) | tee logs/native-integration.log
# Create isolated corrupt library fixture; do not execute directly. Bridge
# must detect exact byte mismatch before the leaf call.
mkdir -p native-x86/build/mutated
python3 - <<'PY'
from pathlib import Path
p=Path("native-x86/build/leaf.S")
s=p.read_text();old=".byte 72,137,248,72,1,240,115,5,49,192,49,210,195,186,1,0,0,0,195"
assert s.count(old)==1
Path("native-x86/build/mutated/leaf.S").write_text(s.replace(old,old.replace(",72,1,240,",",72,41,240,")))
PY
cc -shared -fPIC -Wl,-z,relro,-z,now,-z,noexecstack native-x86/build/mutated/leaf.S -o native-x86/build/mutated/libtarskian_leaf.so
LD_LIBRARY_PATH="$root/native-x86/build/mutated:$LD_LIBRARY_PATH" python3 tests/native_fault.py | tee logs/native-fault.log
sha256sum "$TARSKIAN_LIB" | tee logs/native-artifact.sha256
