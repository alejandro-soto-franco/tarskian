# Proof-carrying numerical transport

Periodic finite-volume upwind transport of integer mass quanta, at Courant
number 1/4. This is an elementary but genuine computational-science invariant
benchmark, rather than a biology-specific simulation.

For each cell, outgoing flux f_i=floor(m_i/4). Incoming is the previous cell's
outgoing flux with periodic wraparound. The next mass is m_i−f_i+f_{i−1}.
Exact integer mass cannot become negative, nor can it change in total. Admission
also requires the global total to fit into an unsigned 64-bit word, which
bounds every cell and every intermediate checked arithmetic operation.

Transport.lean proves exact conservation, machine bounds, checked execution
refinement for arbitrary lists and periodic routing, a local quarter-Courant
rounding residual <= 3/4 quantum, and the one-step rational scheme error
bound. Each step amplifies prior max-norm error by at most one quantum, so
after T steps the discrepancy from the exact rational discrete scheme is
<= T quanta. NativeTransport.lean composes the admitted transport theorem
down to the accepted x86-byte leaf model.

The demonstration's result certificate includes all 33 states, algorithm
parameters and runtime artifact hash. check_certificate.py independently
checks the exact recurrence, global mass, positivity, machine range and
rational scheme error without loading any native library. A certificate's
reported artifact hash is provenance, not a digital signature or proof of
execution history. The proof and certificate verify the discrete scheme,
not continuum PDE accuracy or any particular physical system.

## Reproduction
Build and verify Tarskian from the repository root; set TARSKIAN_LIB to the
chosen compiled shared library. Run:
```sh
./run.sh 0 build/cpu
python3 check_certificate.py build/cpu/certificate.json
```
The optional combined native/GPU feature build uses backend 1. GPU outputs
are replayed against the exact native/CPU reference, not fully proven native
GPU instructions. Every runtime rejection is atomic for the whole step.

## Verified results
Personal Fedora (Ryzen 9 8940HX / RTX 5060 Laptop). 256 cells × 32
steps, total 122,996,728 quanta, nonnegative at every step. Nine actual
language/backend executions (Python, Julia, Rust × native CPU, CUDA AOT,
CUDA PTX-JIT) produced byte-identical final state. Exact independent
certificate checker tested 8,192 cell updates per backend and found max
rational scheme error 3.843 quanta, below the proved worst-case 32.
Final vector SHA256 c6fda81e3817f859fa3df61e5a6cbe59ab60d194bf6e8bdfebe8c1c7f157c166.
Negative controls: impossible late outgoing flux, global overflow, corrupted
certificate (including mass-preserving but wrong local update) all reject.
