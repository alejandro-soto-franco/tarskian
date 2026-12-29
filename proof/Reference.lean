import IR
import Interval
open Tarskian

def parseOp (s : String) : Option Instr :=
  match s with
  | "a" => some .a
  | "b" => some .b
  | "+" => some (.bin .add)
  | "*" => some (.bin .mul)
  | "-" => some (.bin .sub)
  | _ => s.toNat?.map Instr.lit
def referenceLine (line : String) : String :=
  match line.splitOn " " with
  | "offset" :: [a,b,c,d] =>
    match a.toInt?, b.toInt?, c.toInt?, d.toInt? with
    | some a,some b,some c,some d =>
      match Interval.offset ⟨a,b⟩ ⟨c,d⟩ with
      | some i => s!"{i.lo} {i.hi}"
      | none => "reject"
    | _,_,_,_ => "reject"
  | "ir" :: a :: b :: code =>
    match a.toNat?, b.toNat?, code.mapM parseOp with
    | some a,some b,some p =>
      if acceptDepth p then
        match run a b [] p with
        | some [v] => toString v
        | _ => "reject"
      else "reject"
    | _,_,_ => "reject"
  | _ => "reject"
def main (args : List String) : IO Unit := do
  match args with
  | [file] =>
    let data ← IO.FS.readFile file
    for l in data.splitOn "\n" do
      if !l.isEmpty then IO.println (referenceLine l)
  | _ => throw (IO.userError "usage: Reference.lean input-file")
