import X86
open Tarskian Tarskian.X86
def ops : List (String × Bin) := [("add",.add),("sub",.sub),("mul",.mul)]
def commaBytes (xs : Bytes) := String.intercalate "," (xs.map toString)
def main (args : List String) : IO Unit := do
  match args with
  | ["asm"] =>
    IO.println ".text"
    for (name,op) in ops do
      let sym := "tarskian_leaf_" ++ name
      IO.println s!".p2align 4\n.globl {sym}\n.type {sym}, @function\n{sym}:\n.byte {commaBytes (emit op)}\n.size {sym}, .-{sym}"
    IO.println ".section .note.GNU-stack,\"\",@progbits"
  | ["rust"] =>
    for (name,op) in ops do
      IO.println s!"pub const {name.toUpper}_BYTES: [u8; {(emit op).length}] = [{commaBytes (emit op)}];"
  | ["manifest"] =>
    for (name,op) in ops do
      IO.println s!"{name} {String.intercalate " " ((emit op).map toString)}"
  | _ => throw (IO.userError "usage: Emit.lean asm|rust|manifest")
