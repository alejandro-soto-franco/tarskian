import X86
open Tarskian Tarskian.X86
def parse (line : String) : Option (Bin × Nat × Nat) := do
  let [op,a,b] := line.splitOn " " | none
  let op ← match op with
    | "add" => some Bin.add
    | "sub" => some Bin.sub
    | "mul" => some Bin.mul
    | _ => none
  let a ← a.toNat?
  let b ← b.toNat?
  if a<limit && b<limit then some (op,a,b) else none
def main (args : List String) : IO Unit := do
  let [file] := args | throw (IO.userError "usage: Oracle.lean file")
  let data ← IO.FS.readFile file
  for line in data.splitOn "\n" do
    if !line.isEmpty then
      match parse line with
      | some (op,a,b) =>
        match execute 8 (emit op) (initial a b) with
        | some r => IO.println s!"{r.value} {r.ok}"
        | none => IO.println "reject"
      | none => IO.println "reject"
