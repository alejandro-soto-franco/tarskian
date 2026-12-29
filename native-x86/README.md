# Tarskian x86-64 artifact refinement (milestone II)

This isolated extension is the first proof about actual native instruction
bytes rather than a custom virtual instruction dialect.

## Proven
- A decoder for nine concrete instruction encodings, with exact encode/decode
  roundtrip for every recognized instruction and arbitrary suffix.
- Explicit register, unsigned carry/borrow, high-half multiply, zero-extension,
  and relative-branch semantics for three canonical 19-byte SysV AMD64 leaf
  functions for checked u64 add/sub/mul. The success epilogue returns
  (value,1) in RAX,RDX; failure returns (0,0). No memory operands or external
  branches/calls. The RET stack read and return PC are an explicit ABI premise.
- Lean theorem 'accepted_native_refinement': for every pair of representable
  u64 inputs and accepted exact instruction bytes, the byte decoder's
  semantics returns exactly the checked mathematical result. Every arithmetic
  failure is distinct from a valid zero.
- Theorems 'native_apply_eq', 'native_step_eq', 'native_run_eq',
  'native_expression' compose these byte-refined leaves through arbitrary
  checked postfix programs and source expressions in the existing IR model,
  preserving the stack's word invariant. The model does not prove an actual
  full native compiler or the Rust dispatcher itself.

## Executable artifact binding
'Emit.lean' generates the assembler .byte directives, expected byte arrays
and manifest from the proved emitter (not hand-copied assembler). The linker
produces the shared library. A separate Rust bridge compares actual loaded
bytes to generated expected bytes before invoking one of three allowed
functions; it returns a distinct status for an unrecognized operation.
Test harness checks ELF symbol sizes, loaded bytes and RX/non-W mappings,
then compares each real CPU result with both independent Python exact
integers and the executable Lean machine decoder. This is not arbitrary
foreign-code validation; it is an exact whitelist for this restricted
instruction subset. Host linker/loader, processor, ABI/caller stack, normal
process integrity and correct mapping of function symbols are assumptions.

## Reproduction
Run './verify.sh' with TARSKIAN_LEAN and TARSKIAN_RUSTC pointing at installed
Lean 4.36.0 and Rust 1.98.1. Proof and generated artifacts in build/.
Verified on Alejandro's personal asf-fedora x86-64: 11 new audited Lean
theorems, 60,600 exact operation cases, 3 × 19 native instruction bytes
matched, no sorryAx or Mathlib. All three native functions were invoked
directly and through the checked Rust bridge independently of Lean.

## Instruction and ABI reference
- Intel SDM Volume 2, ADD/SUB/MUL/Jcc/MOV/XOR/RET:
  https://www.intel.com/content/www/us/en/developer/articles/technical/intel-sdm.html
- x86-64 System V ABI: integer arguments RDI,RSI; return INTEGER RAX,RDX:
  https://gitlab.com/x86-psABIs/x86-64-ABI/-/blob/master/x86-64-ABI/low-level-sys-info.tex

The proof assumes the specified hardware faithfully implements these semantics.
It does not verify arbitrary prefixes, memory operands, indirect control flow,
asynchronous execution, CET configuration, CPU fault behavior, or the full
system stack. This extension is now connected through the opt-in native-x86 Cargo feature, retaining the original default build and scalar ABI. The full foreign-language replay and wrong-byte transaction rejection are in scripts/verify-native.sh.
