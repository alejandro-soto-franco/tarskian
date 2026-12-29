#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"; root="$PWD"
: "${TARSKIAN_LEAN:=$(command -v lean)}"; export TARSKIAN_LEAN
: "${TARSKIAN_RUSTC:=$(command -v rustc)}"
mkdir -p build
export LEAN_PATH="$root/build:$root/../proof" TARSKIAN_X86_BUILD="$root/build"
# Compile dependency in this isolated build path, independent from the core's
# cached .olean artifact.
(cd ../proof && "$TARSKIAN_LEAN" -o "$root/build/IR.olean" IR.lean)
"$TARSKIAN_LEAN" -o build/X86.olean X86.lean 2>&1 | tee build/proof.log
if grep -E 'sorryAx|error:' build/proof.log; then exit 1; fi
"$TARSKIAN_LEAN" --run Emit.lean asm > build/leaf.S
"$TARSKIAN_LEAN" --run Emit.lean rust > build/bytes.rs
"$TARSKIAN_LEAN" --run Emit.lean manifest > build/manifest.txt
cc -shared -fPIC -Wl,-z,relro,-z,now,-z,noexecstack build/leaf.S -o build/libtarskian_leaf.so
"$TARSKIAN_RUSTC" --edition 2024 -O --crate-type cdylib -L native=build -C linker=/usr/bin/cc driver.rs -o build/libtarskian_native.so
export LD_LIBRARY_PATH="$root/build:${LD_LIBRARY_PATH:-}"
python3 test_native.py | tee build/test.log
sha256sum build/libtarskian_leaf.so build/libtarskian_native.so build/manifest.txt | tee build/sha256sums
