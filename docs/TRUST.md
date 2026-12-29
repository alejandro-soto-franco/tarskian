# End-to-end safety contract and current boundaries

## Criterion

An executable artifact A is admitted for contract C only if the checker establishes a refinement from its actual instruction semantics to C, including valid allocation/ownership, synchronization, numerical bounds and observable effects. Output publication must preserve a declared invariant or reject atomically. Distinguish a theorem about the mathematical model, validated executable implementation, and concrete machine artifact. None implies all the others automatically.

| Layer | Present guarantee | Outstanding proof obligation |
|---|---|---|
| Source expression and IR | Lean exact checked Nat semantics and compiler correctness; malformed stack code rejected by runtime | Typed larger language, verified parser and translation-validation theorem for frontend-to-IR serialization; semantics for reductions, conditionals, tensors and memory effects |
| Bounds | Lean abstract launch guard, no-wrap index/offset, in-range traces and distinct output-cell nonalias | Bind admitted descriptors to concrete allocations and actual native instruction sequences |
| Lifetimes | Inductively proved model transition safety, retired resource identities never reissued; Rust tested scalar handle runtime | Formal abstraction relation from Rust state, context and mutex linearization to model; true asynchronous completion and device identity; native allocator/host FFI refinement |
| Integer arithmetic | Lean proof of checked add/sub/mul, exact on success; abort all-output commit | Concrete Rust/LLVM lowering and machine arithmetic refinement, including flags, exceptional paths and actual bytes |
| Numerical | Rational interval primitive proofs incl outward rounding and bounded reference; exact tests for curvature formula | Complete composed operator proof and real/IEEE-754 extension, explicit subnormal/FMA/rounding policy, adaptive precision and conditioning certificates |
| CPU | Checked Rust runtime; opt-in concrete x86 ADD/SUB/MUL leaf bytes decoded with Lean refinement, actual loaded byte checks, independent native replay and fail-closed mutation controls | General native CPU ISA semantics and codegen; concrete Rust dispatcher, calling convention, loader, stack and hardware proof |
| GPU | Optional CUDA kernel, complete result replay against CPU, actual AOT and PTX JIT tests | Proof of real device ISA, memory layout/ordering, scheduler/synchronization, driver/loader and hardware assumptions, independent lowering to PTX and actual artifact validation |
| Physical model | Worldvolume finite-offset functional tested with certified rational enclosures; exact conservative transport theorem, word bounds, native leaf model refinement, discrete rational error bound and portable certificate | Incidence, conservation, energy, discretization and event-surgery contracts; validation of the physics itself |

## Trusted computing base today

Lean kernel and its standard axioms; Lean executable compiler/runtime for reference replay (not part of proof checking); Rust compiler, std, allocator, linker, operating system and CPU, C ABI calling convention, foreign client's scalar argument interpretation. For the optional GPU path also the native CUDA adapter, nvcc, NVIDIA driver/ptxas/JIT, hardware and memory transfer. The native-x86 optional backend compares the checked leaf result against Rust checked arithmetic, and rejects loaded bytes differing from the canonical proof-emitted byte sequence. This is not a hostile process security boundary. CPU replay detects numerical disagreements in returned results, not arbitrary device memory side effects or runtime faults. Native GPU adapter must not be called directly with untrusted pointers: it is internal trusted native code. Default Rust runtime uses no explicit unsafe operations beyond the export attributes; GPU feature adds one isolated unsafe call.

The process-local token namespace is lifetime authority, not cryptographic authentication: arbitrary code in the same address space can guess IDs, perform native memory corruption or bypass the API. Host process integrity, correct calling convention, resource availability and no untrusted native libraries are assumptions. CPU implementation uses a mutex and bounded registries; allocator out-of-memory can still abort the process; this is not a liveness, fault-tolerance, real-time or adversarial isolation guarantee. GPU jobs presently wait synchronously while holding the host mutex.

## Required progression

1. Replace abstract trusted backend with a formally specified native instruction subset (exact byte decoder/emitter, explicit registers, flags, stack, memory and ABI). Derive verifier soundness on actual bytes, then run native differential replay.
2. Tie concrete runtime authority and the domain of host/device memory to the formal state transitions. Add bounded nonblocking asynchronous events with verified release.
3. Extend typed IR to arithmetic and reductions over certified intervals and IEEE-754; require independently checkable numerical residual/error certificates.
4. Extend verified backend to GPU with explicit PTX instructions/CTA semantics and actual artifact binding. Name the remaining vendor/hardware trust assumptions instead of hiding them.
5. Introduce structure-preserving physical-operator certificate endpoints for Worldvolume/Cobordism, and validate client-language translations.
