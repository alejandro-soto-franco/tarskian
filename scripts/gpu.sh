#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."; root="$PWD"
mkdir -p build/gpu logs
: "${TARSKIAN_CARGO:=$(command -v cargo)}"
: "${TARSKIAN_GPU_ARCH:=120}"
nvcc -O2 -shared -Xcompiler=-fPIC,-Wall -gencode arch=compute_${TARSKIAN_GPU_ARCH},code=sm_${TARSKIAN_GPU_ARCH} -gencode arch=compute_${TARSKIAN_GPU_ARCH},code=compute_${TARSKIAN_GPU_ARCH} gpu/checked_map.cu -o build/gpu/libtarskian_gpu.so
export TARSKIAN_GPU_DIR="$root/build/gpu"
CARGO_TARGET_DIR="$root/target/gpu" "$TARSKIAN_CARGO" build --release --offline --features experimental-gpu
export TARSKIAN_LIB="$root/target/gpu/release/libtarskian.so"
export LD_LIBRARY_PATH="$root/build/gpu:$root/target/gpu/release:${LD_LIBRARY_PATH:-}"
(
 nvidia-smi --query-gpu=name,driver_version,memory.free --format=csv
 CUDA_DISABLE_PTX_JIT=1 python3 clients/python_client.py --gpu
 CUDA_FORCE_PTX_JIT=1 CUDA_CACHE_DISABLE=1 python3 clients/python_client.py --gpu
 sha256sum "$TARSKIAN_LIB" "$TARSKIAN_GPU_DIR/libtarskian_gpu.so"
) 2>&1 | tee logs/gpu-tests.log
