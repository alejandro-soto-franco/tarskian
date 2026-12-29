import IR
namespace Tarskian

def map2 (p : List Instr) : List Nat → List Nat → Option (List Nat)
  | [], [] => some []
  | a::as, b::bs => do
    let [v] ← run a b [] p | none
    let vs ← map2 p as bs
    pure (v::vs)
  | _, _ => none
def specMap (e : Expr) : List Nat → List Nat → Option (List Nat)
  | [], [] => some []
  | a::as, b::bs => do
    let v ← eval a b e
    let vs ← specMap e as bs
    pure (v::vs)
  | _, _ => none
theorem map_correct (e : Expr) (as bs : List Nat) :
    map2 (compile e) as bs = specMap e as bs := by
  induction as generalizing bs with
  | nil => cases bs <;> rfl
  | cons a as ih =>
    cases bs with
    | nil => rfl
    | cons b bs =>
      simp only [map2, specMap, compile_correct, ih]
      cases eval a b e <;> rfl

def commit (old : List Nat) (r : Option (List Nat)) : List Nat := r.getD old
theorem abort_atomic (old : List Nat) : commit old none = old := rfl
theorem commit_correct {e p} (h : accept e p = true) (old as bs : List Nat) :
    commit old (map2 p as bs) = commit old (specMap e as bs) := by
  have hp : p = compile e := of_decide_eq_true h
  rw [hp, map_correct]
#print axioms map_correct
#print axioms abort_atomic
#print axioms commit_correct
end Tarskian
