# Tarskian

![Rust · Numerical certificates](https://img.shields.io/badge/Rust-Numerical%20certificates-26675f?style=flat-square)

Run the Linux example to compute a result on the CPU and check its certificate independently. The alpha covers pointwise unsigned arithmetic and a fixed-point interval curvature operator. The experimental CUDA path requires CPU replay before a result can be accepted.

C, Rust, Julia and Python use the same versioned C interface.

[Quickstart (Linux)](#quickstart-linux) · [Architecture](#architecture)

<img src="docs/readme/transport-error.png" width="610" alt="Maximum cell error at each step against the rational recurrence. The peak is 3.843 mass quanta over 32 steps.">

An independent replay of the [transport example](demos/conservative-transport/) conserves all 122,996,728 mass quanta. The comparison uses the rational discrete scheme as its reference. [Figure source](docs/readme/transport-error.tex)

## Coordinated scientific software

See the [release inventory](docs/RELEASE-TRAIN.md) for published members, artefact provenance and scope. Tarskian is the shared certificate interface; each scientific library retains authority over its own mathematics and numerical assumptions.

## Quickstart (Linux)

With Rust and Python 3 installed, no CUDA, Lean or Julia installation needed:

```sh
./scripts/quick-demo.sh
```

This runs the default checked CPU runtime and independently validates the output certificate. For the optional native byte proofs and GPU replay, see the full verification instructions below.

## First cross-domain result

A periodic conservative transport computation runs through the same C ABI in Rust, Julia and Python: 256 cells, 32 steps, exact mass conservation, nonnegative state and a mathematical bound on discrepancy from the exact rational discrete scheme. All nine language/backend executions (three languages × CPU/native CUDA/PTX-JIT) produced byte-identical final results. GPU runs independently replay outputs on CPU; this is not an ISA proof of CUDA.

The result comes with a portable JSON certificate and an independent standard-library Python checker. See [the reproducible demo](demos/conservative-transport/README.md). The exact x86 byte proof is in [the native extension](native-x86/README.md).

## Architecture

```
 Mathematical contract (Lean/Std)
       |  proof of lowering / arithmetic / authority
 Typed expression -> checked stack program -> abstract lane machine
       |                                  |
       |                             effect bounds
       v                                  v
   Executable Lean reference         allocation/event authority
       |                                  |
       +------ exact differential -------+
                       |
        Rust runtime / scalar C ABI
                  |             |
           CPU interpreter      optional CUDA interpreter
                  |             | trusted vendor/compiler/hardware
                  +--- replay --+
                       |
           atomic checked result publication
```

- `proof/Kernel.lean`, `Machine.lean`: pre-existing guarded-map proofs, fixed-width index/address refinement, bounded accesses, distinct lanes commute, complete schedule correctness.
- `proof/IR.lean`, `Map.lean`: checked u64 arithmetic, source AST and postfix lowering, acceptance of exact canonical programs, shape validation and map-level all-or-nothing commit.
- `proof/Authority.lean`: invariant-preserving abstract allocation, submission, retirement and completion transitions; non-reused identities and retired handles never become valid again; pending read/write leases exclude conflicting jobs and free.
- `proof/Interval.lean`: outward rounding and rational interval add/subtract/multiply/positive-divide enclosure theorems, executable bounded Q32.32 reference operations, and finite-offset positivity theorem. `Reference.lean` executes the same abstract numeric definitions for cross-language replay.
- `src/`: dependency-free Rust runtime and interval kernel. Context/handle identifiers are global within the process and monotonically increasing. All access is validated and linearized by a mutex. Staged output is published only when every lane succeeds. No raw caller pointers, foreign callbacks, external input buffers or unchecked GPU execution.
- `include/tarskian.h`: ABI version 1 with explicit token, length, ownership, status and deferred-event semantics. An event is logically reserved on submit and synchronously executed/consumed on wait, not a background asynchronous worker.
- `gpu/checked_map.cu`: separately linked, opt-in CUDA interpreter with checked u64 operations, local stack bounds, finite kernel launch and output checked against CPU. It is trusted native code, not proof-certified machine lowering.
- `clients/`: actual independent language processes loading the same artifact.
- `tests/`: exact mathematical and executable Lean differential checks; no test count is substituted for a proof.

## Build and verify

Linux x86-64, Rust 1.98.1 and Lean 4.36.0 + Std verified. No Mathlib, Lake dependency fetch, Rattle, AnTT, or external Rust dependencies. Python uses only the standard library. Julia client is optional.

```sh
./scripts/verify.sh
# Optional: CUDA toolkit and NVIDIA device required, separate feature build:
./scripts/gpu.sh
```

Set TARSKIAN_LEAN, TARSKIAN_CARGO, TARSKIAN_RUSTC, and if needed standard Cargo linker settings to choose already-installed toolchains. Set TARSKIAN_GPU_ARCH to the appropriate NVCC target (default 120 for the development RTX 5060). Default Cargo build does not link CUDA or native-x86 leaves. For the opt-in native CPU backend, build the verified byte adapter and run scripts/verify-native.sh. The combined native/GPU experiment is a separate feature build. See `docs/TRUST.md` before using the GPU option or interpreting proof claims. The default alpha crate and CPU build are a deliberately bounded execution contract; optional native and GPU experiments are not automatically certified by installing the crate.

## Worldvolume numerical contract

For scaled principal curvatures a=δk1 and b=δk2, the initial operator encloses

    E = (a−b)²(a²+ab+b²−a²b²) / (2(1−a²)(1−b²)).

The entire input intervals must lie strictly inside (−1,1). Packed pairs are signed Q32.32 endpoints represented as u64 bit patterns. The exact denominator is positive, yet near the focal boundary outward rounding can leave the denominator's lower endpoint nonpositive. The runtime rejects this instead of returning an unsupported estimate. The proof verifies nonnegativity of the numerator factor for rational a,b in the domain and rational enclosure of individual executable primitive operations. The reference composition is checked by exact replay, not yet a single composed Lean theorem for arbitrary admissible intervals; no claim of approximate biological dynamics or patient-specific calculation.

## License

Original Tarskian software and documentation are licensed at your option under the [MIT License](LICENSE-MIT) or [Apache License, Version 2.0](LICENSE-APACHE). Third-party dependencies and externally sourced material retain their own licenses.
