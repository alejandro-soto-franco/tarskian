# Scientific software release train 2027.01

The release train coordinates independently qualified, dependency-consistent
batches rather than assuming every library and target becomes available at
once. Tarskian is the shared certificate and checked-runtime interface; each
scientific library retains authority over its mathematical model and numerical
assumptions.

The current published inventory records **31 batches across 26 projects,
including 73 Rust crate versions**. This is an evolving train, not an
assertion that every planned project or platform has shipped.

See the [machine-readable artifact inventory](release-train.json) for immutable
source commits, exact filenames, public artifact links and SHA-256 digests.

| Project | Rust release | Python release | Verified scope |
|---|---|---|---|
| [Cartan](https://github.com/alejandro-soto-franco/cartan/releases/tag/cartan-v0.12.0) | [0.12.0](https://crates.io/crates/cartan/0.12.0) (15 crates) | [0.9.0](https://pypi.org/project/cartan/0.9.0/) | 15 Rust crates; Linux x86-64 ABI3 wheel and sdist. Source build qualified on Linux x86-64; other wheel targets not included. |
| [Tarskian](https://github.com/alejandro-soto-franco/tarskian/releases/tag/v0.1.0-alpha.1) | [0.1.0-alpha.1](https://crates.io/crates/tarskian/0.1.0-alpha.1) | [0.1.0a1 (GitHub)](https://github.com/alejandro-soto-franco/tarskian/releases/download/v0.1.0-alpha.1/tarskian-0.1.0a1-py3-none-manylinux_2_28_x86_64.whl) | CPU alpha; exact checked integer and interval examples. Python wheel on GitHub; PyPI pending. |
| [Volterra](https://github.com/alejandro-soto-franco/volterra/releases/tag/verified-volterra-0.12.0) | [0.12.0](https://crates.io/crates/volterra/0.12.0) (5 crates) | [0.12.0](https://pypi.org/project/volterra-py/0.12.0/) | Five Rust crates and Linux ABI3 wheel; corrected mesh projection and selected native/numerical tests. |
| [Plancherel](https://github.com/alejandro-soto-franco/plancherel/releases/tag/plancherel-rust-1.0.0) | [1.0.0](https://crates.io/crates/plancherel/1.0.0) (4 crates) | [plancherel 1.0.0](https://github.com/alejandro-soto-franco/plancherel/releases/download/plancherel-python-1.0.0/plancherel-1.0.0-cp310-abi3-manylinux_2_28_x86_64.whl), [gpufft 1.0.0](https://github.com/alejandro-soto-franco/plancherel/releases/download/plancherel-python-1.0.0/gpufft-1.0.0-py3-none-any.whl) | Four Rust crates; GitHub Python wheels for Plancherel and gpufft. CUDA and Vulkan checks; PyPI migration pending. |
| [Collint](https://github.com/alejandro-soto-franco/collint/releases/tag/collint-0.1.2) | — | [0.1.2](https://pypi.org/project/collint/0.1.2/) | Linux ABI3 wheel; collision stress and transactional rollback tests. |
| [Vitali](https://github.com/alejandro-soto-franco/vitali/releases/tag/vitali-0.2.0) | [0.2.0](https://crates.io/crates/vitali/0.2.0) | [0.2.0](https://pypi.org/project/vitali/0.2.0/) | Rust crate and Linux wheel; exact-rational finite operator and Gram-entry receipt. |
| [Lichtung](https://github.com/alejandro-soto-franco/lichtung/releases/tag/lichtung-0.1.0) | [0.1.0](https://crates.io/crates/lichtung-clock/0.1.0) (5 crates) | — | Five Rust crates; independently replayed finite causal trace. |
| [inferCNAsc](https://github.com/alejandro-soto-franco/inferCNAsc/releases/tag/infercnasc-0.2.1) | [0.2.1](https://crates.io/crates/infercnasc/0.2.1) | [0.2.1](https://pypi.org/project/infercnasc/0.2.1/) | Rust crate and Linux wheel; corrected gene-axis alignment and dimension validation. |
| [Tikhonov](https://github.com/alejandro-soto-franco/tikhonov/releases/tag/tikhonov-0.1.1) | [0.1.1](https://crates.io/crates/tikhonov/0.1.1) (2 crates) | [0.1.1 (GitHub)](https://github.com/alejandro-soto-franco/tikhonov/releases/download/tikhonov-0.1.1/tikhonov-0.1.1-cp310-abi3-manylinux_2_28_x86_64.whl) | Two Rust crates and GitHub Linux wheel; checked affine cochain receipt. PyPI pending. |
| [Bateman](https://github.com/alejandro-soto-franco/bateman/releases/tag/bateman-0.2.0) | [0.2.0](https://crates.io/crates/bateman-core/0.2.0) (2 crates) | — | Two Rust crates and checked finite event/mass-balance examples; no clinical validation. |
| [Mermin](https://github.com/alejandro-soto-franco/mermin/releases/tag/mermin-0.6.0) | [0.6.0](https://crates.io/crates/mermin/0.6.0) (7 crates) | [0.6.0](https://pypi.org/project/mermin/0.6.0/) | Seven Rust crates; Linux wheel and source distribution; finite topology receipts. |
| [Glazier](https://github.com/alejandro-soto-franco/glazier/releases/tag/glazier-0.4.0) | [0.4.0](https://crates.io/crates/glazier-core/0.4.0) (3 crates) | [0.4.0](https://pypi.org/project/glazier/0.4.0/) | Three Rust crates and Linux wheel; finite transport and CUDA field checks. |
| [Ermak](https://github.com/alejandro-soto-franco/ermak/releases/tag/ermak-0.4.0) | [0.4.0](https://crates.io/crates/ermak/0.4.0) | [0.4.0](https://pypi.org/project/ermak/0.4.0/) | Rust crate and Linux wheel; marked-residence and radial MFPT checks; no biological calibration. |
| [Glazier](https://github.com/alejandro-soto-franco/glazier/releases/tag/glazier-0.4.1) | [0.4.1](https://crates.io/crates/glazier-core/0.4.1) (3 crates) | [0.4.1](https://pypi.org/project/glazier/0.4.1/) | Three Rust crates and Linux wheel; recoverable missing-CUDA-library path and existing transport receipt. |
| [Commensal](https://github.com/alejandro-soto-franco/commensal/releases/tag/commensal-0.2.0) | [0.2.0](https://crates.io/crates/commensal/0.2.0) | [0.2.0 (GitHub)](https://github.com/alejandro-soto-franco/commensal/releases/download/commensal-0.2.0/commensal-0.2.0-cp310-abi3-manylinux_2_28_x86_64.whl) | Rust crate and GitHub Linux wheel; exact Ermak 0.4.0 dependency and marked censoring receipt. PyPI pending. |
| [Rotorlab-GA](https://github.com/alejandro-soto-franco/rotorlab/releases/tag/rotorlab-ga-0.0.5) | [0.0.5](https://crates.io/crates/rotorlab-ga/0.0.5) | — | Rust GA crate and exact basis certificate across PGA2/3/4; no renderer release. |
| [Kunita](https://github.com/alejandro-soto-franco/kunita/releases/tag/v0.1.0-alpha.1) | [0.1.0-alpha.1](https://crates.io/crates/kunita/0.1.0-alpha.1) | [0.1.0a1 (GitHub)](https://github.com/alejandro-soto-franco/kunita/releases/download/v0.1.0-alpha.1/kunita-0.1.0a1-cp310-abi3-manylinux_2_28_x86_64.whl) | Single stochastic-analysis crate, current Cartan geometry and consolidated rough processes; exact Linux Python wheel and pointer-free C/Julia ABI, finite phase receipt. PyPI pending. |
| [Charney](https://github.com/alejandro-soto-franco/charney/releases/tag/charney-0.2.0) | [0.2.0](https://crates.io/crates/charney/0.2.0) | — | Transactional finite-volume RK4 integration; eight finite mesh certificates and large-mesh exact serial/parallel comparison. |
| [Proofsense](https://github.com/alejandro-soto-franco/proofsense/releases/tag/proofsense-verified-dec29) | [0.2.0](https://crates.io/crates/proofsense/0.2.0) | — | Fail-closed evidence admission, portable native CLI, actual Lean-core bridge and finite verdict receipt; no live model or full Mathlib validation. |
| [Meridian VS Code](https://github.com/alejandro-soto-franco/meridian-vscode/releases/tag/v0.1.1) | — | — | [0.1.1 VSIX preview](https://github.com/alejandro-soto-franco/meridian-vscode/releases/download/v0.1.1/meridian-vscode-0.1.1.vsix); offline Graphviz and source-level indicators, exact CLI installation and Chromium checks. Full editor-host and Lean/Mathlib not qualified. |
| [SPIR-V Oxide](https://github.com/alejandro-soto-franco/spirv-oxide/releases/tag/v0.1.0-alpha.1) | [0.1.0-alpha.1 source](https://github.com/alejandro-soto-franco/spirv-oxide/releases/download/v0.1.0-alpha.1/spirv-oxide-0.1.0-alpha.1-source.tar.gz) | — | Bounded typed SSA to SPIR-V + Vulkan; independent structural validation, 143,018 Tarskian widened arithmetic lanes and actual RTX 5060 smoke. No Rust/MIR front end. |
| [Elworthy](https://github.com/alejandro-soto-franco/elworthy/releases/tag/elworthy-verified-dec29) | [0.1.4](https://crates.io/crates/elworthy/0.1.4) (6 crates) | [0.1.4](https://pypi.org/project/elworthy/0.1.4/) | Exact packaged tests, checked JIT and stochastic sensitivity contracts, finite Tarskian receipt and glibc 2.28 Python replay. Kunita compatibility backend. |
| [Kunita](https://github.com/alejandro-soto-franco/kunita/releases/tag/v0.1.0-alpha.2) | [0.1.0-alpha.2](https://crates.io/crates/kunita/0.1.0-alpha.2) | [0.1.0a2 (GitHub)](https://github.com/alejandro-soto-franco/kunita/releases/download/v0.1.0-alpha.2/kunita-0.1.0a2-cp310-abi3-manylinux_2_28_x86_64.whl) | Verified Elworthy 0.1.4 terminal score via Rust, Python, C and Julia; exact geometry and seeded finite likelihood-score comparisons. PyPI pending. |
| [Plancherel](https://github.com/alejandro-soto-franco/plancherel/releases/tag/plancherel-rust-1.0.1) | [1.0.1](https://crates.io/crates/plancherel/1.0.1) (2 crates) | — | Vulkan allocation-lifetime correction; 144 round trips including 138 consecutive handle reuses on Mesa and RTX 5060, CUDA/Vulkan interop. No new Python wheel. |
| [VonKarman](https://github.com/alejandro-soto-franco/vonkarman/releases/tag/vonkarman-0.3.1) | [0.3.1](https://crates.io/crates/vonkarman-core/0.3.1) (3 crates) | — | Odd-grid spectral and real-field corrections; finite exact witness; periodic source only. |
| [Plancherel Python](https://github.com/alejandro-soto-franco/plancherel/releases/tag/plancherel-python-1.0.1) | — | [1.0.1 (GitHub)](https://github.com/alejandro-soto-franco/plancherel/releases/download/plancherel-python-1.0.1/plancherel-1.0.1-cp310-abi3-manylinux_2_28_x86_64.whl) | Exact paired wheels; old glibc import, Mesa and physical CUDA/Vulkan rational checks and concurrent Vulkan. PyPI pending. |
| [Cartan](https://github.com/alejandro-soto-franco/cartan/releases/tag/cartan-v0.12.1) | [0.12.1](https://crates.io/crates/cartan/0.12.1) (2 crates) | — | Corrected spectral homogenisation; layered 3D references on software and physical Vulkan, exact finite witness. Python unchanged. |
| [Ferrum GPU](https://github.com/alejandro-soto-franco/ferrum-gpu/releases/tag/ferrum-host-0.4.0) | [0.4.0](https://crates.io/crates/ferrum-gpu/0.4.0) (3 crates) | — | Explicit raw launch boundary, owned CUDA allocations, checked width and physical replay. Python unchanged. |
| [Candle oxide kernels](https://github.com/alejandro-soto-franco/candle-oxide-kernels/releases/tag/candle-oxide-kernels-0.2.0) | [0.2.0](https://crates.io/crates/candle-oxide-kernels/0.2.0) | — | Checked fused launch geometry, finite width receipts, Rust 1.75 and physical replay of six kernels. PTX unchanged. |
| [Kloeden](https://github.com/alejandro-soto-franco/kloeden/releases/tag/v0.2.0) | — | — | [0.2.0 source and evidence](https://github.com/alejandro-soto-franco/kloeden/releases/download/v0.2.0/kloeden-0.2.0-source.tar.gz); exact common-input terminal replay, independent RNG provenance and corrected digital score. No speedup claim. |
| [Daft rotation](https://github.com/alejandro-soto-franco/daft-rotation/releases/tag/v0.2.0) | — | [0.2.0 (GitHub)](https://github.com/alejandro-soto-franco/daft-rotation/releases/tag/v0.2.0) | Three exact manylinux wheels and sdist; pinned experimental host, SO(3) arithmetic, adversarial 6D and 39 Python tests per version. PyPI pending. |

## Consolidated project families

The inventory counts released artifacts, not historical repository names.

- [Pathwise](https://github.com/alejandro-soto-franco/pathwise) and [Hurst](https://github.com/alejandro-soto-franco/hurst)
  now point to [Kunita](https://github.com/alejandro-soto-franco/kunita) as the
  ongoing stochastic-analysis umbrella. The alpha integrates existing
  capabilities but is not a complete drop-in replacement; historical packages
  and repository histories remain intact.
- [Plancherel](https://github.com/alejandro-soto-franco/plancherel) is the primary
  successor to gpufft. The existing gpufft package route remains available;
  the paired compatibility wheel is qualified on GitHub, not yet a PyPI
  migration.
- Elworthy remains a supported sensitivity backend; Kloeden is the separate
  reproducibility benchmark companion.

## Reading the evidence

The listed checks apply to the exact artifacts, platforms and finite test
domains stated in their release notes. Tarskian's current alpha does not
establish end-to-end universal CPU/GPU or floating-point correctness. The
biological libraries' numerical checks do not establish biological or
clinical validity. Independent receipts are linked from the release pages
where available. Unlisted platforms and pending publication routes are not
implied to be qualified.
