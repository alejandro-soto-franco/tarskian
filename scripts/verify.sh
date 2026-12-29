#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"; mkdir -p logs build
: "${TARSKIAN_LEAN:=$(command -v lean)}"; export TARSKIAN_LEAN
: "${TARSKIAN_CARGO:=$(command -v cargo)}"
: "${TARSKIAN_RUSTC:=$(command -v rustc)}"
export RUSTC="$TARSKIAN_RUSTC"
"$TARSKIAN_LEAN" --version
(
 cd proof
 "$TARSKIAN_LEAN" -o Kernel.olean Kernel.lean
 LEAN_PATH=. "$TARSKIAN_LEAN" Machine.lean
 "$TARSKIAN_LEAN" -o IR.olean IR.lean
 LEAN_PATH=. "$TARSKIAN_LEAN" Map.lean
 "$TARSKIAN_LEAN" Authority.lean
 "$TARSKIAN_LEAN" -o Interval.olean Interval.lean
 LEAN_PATH=. "$TARSKIAN_LEAN" Reference.lean
) 2>&1 | tee logs/proof.log
if grep -E 'sorryAx|error:' logs/proof.log; then exit 1; fi
"$TARSKIAN_CARGO" test --offline 2>&1 | tee logs/rust-tests.log
"$TARSKIAN_CARGO" build --release --offline
export TARSKIAN_LIB="$root/target/release/libtarskian.so"
export LD_LIBRARY_PATH="$root/target/release:${LD_LIBRARY_PATH:-}"
cc -Wall -Wextra -Werror -Iinclude clients/c_client.c -Ltarget/release -ltarskian -o build/c_client
"$TARSKIAN_RUSTC" --edition=2024 clients/rust_client.rs -L native=target/release -o build/rust_client
(
 ./build/c_client
 ./build/rust_client
 python3 clients/python_client.py
 python3 tests/ir_reference.py
 python3 tests/offset_exact.py
 if command -v julia >/dev/null; then julia --startup-file=no clients/julia_client.jl; else echo 'Julia unavailable, not tested'; fi
) 2>&1 | tee logs/abi-tests.log
sha256sum "$TARSKIAN_LIB" | tee logs/cpu-artifact.sha256
