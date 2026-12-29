import Std
namespace Tarskian

-- Checked unsigned arithmetic, defined in exact Nat, with explicit failure.
def limit : Nat := 2^64
def bounded (x : Nat) : Option Nat := if x < limit then some x else none
inductive Bin where
  | add | mul | sub
  deriving DecidableEq, Repr
def applyBin (op : Bin) (a b : Nat) : Option Nat :=
  match op with
  | .add => bounded (a+b)
  | .mul => bounded (a*b)
  | .sub => if b ≤ a then bounded (a-b) else none
theorem bounded_sound {x y} (h : bounded x = some y) : x = y ∧ y < limit := by
  unfold bounded at h
  split at h <;> simp_all
theorem applyBin_sound {op a b y} (h : applyBin op a b = some y) :
    y < limit ∧
    (match op with
    | .add => y = a+b
    | .mul => y = a*b
    | .sub => b ≤ a ∧ y = a-b) := by
  cases op
  · have h' := bounded_sound h
    omega
  · have h' := bounded_sound h
    omega
  · simp only [applyBin] at h
    split at h
    · have h' := bounded_sound h
      exact ⟨h'.2, ‹b ≤ a›, h'.1.symm⟩
    · contradiction

inductive Expr where
  | a | b | lit (n : Nat) | bin (op : Bin) (lhs rhs : Expr)
  deriving Repr
def eval (a b : Nat) : Expr → Option Nat
  | .a => bounded a
  | .b => bounded b
  | .lit n => bounded n
  | .bin op l r => do
      let x ← eval a b l
      let y ← eval a b r
      applyBin op x y

inductive Instr where
  | a | b | lit (n : Nat) | bin (op : Bin)
  deriving Repr, DecidableEq
def compile : Expr → List Instr
  | .a => [.a]
  | .b => [.b]
  | .lit n => [.lit n]
  | .bin op l r => compile l ++ compile r ++ [.bin op]
def step (a b : Nat) (s : List Nat) : Instr → Option (List Nat)
  | .a => (bounded a).map (· :: s)
  | .b => (bounded b).map (· :: s)
  | .lit n => (bounded n).map (· :: s)
  | .bin op => match s with
    | y :: x :: rest => (applyBin op x y).map (· :: rest)
    | _ => none
def run (a b : Nat) (s : List Nat) : List Instr → Option (List Nat)
  | [] => some s
  | i :: p => (step a b s i).bind (fun s' => run a b s' p)
theorem run_append (a b : Nat) (s : List Nat) (p q : List Instr) :
    run a b s (p ++ q) = (run a b s p).bind (fun st => run a b st q) := by
  induction p generalizing s with
  | nil => rfl
  | cons i p ih =>
    simp only [List.cons_append, run]
    cases h : step a b s i <;> simp [ih]
theorem compile_correct (a b : Nat) (e : Expr) (s : List Nat) :
    run a b s (compile e) = (eval a b e).map (· :: s) := by
  induction e generalizing s with
  | a => simp [compile, run, step, eval]
  | b => simp [compile, run, step, eval]
  | lit n => simp [compile, run, step, eval]
  | bin op l r il ir =>
    simp only [compile, run_append, il, ir, eval]
    cases hl : eval a b l <;> simp
    rename_i x
    cases hr : eval a b r <;> simp [run, step]


-- A certificate contains the exact canonical lowered instruction stream.
def accept (e : Expr) (p : List Instr) : Bool := decide (p = compile e)
theorem accepted_correct {e p} (h : accept e p = true) (a b : Nat) (s : List Nat) :
    run a b s p = (eval a b e).map (· :: s) := by
  have hp : p = compile e := of_decide_eq_true h
  rw [hp, compile_correct]

-- Decidable validator for arbitrary postfix programs, not merely compile output.
def depthStep (d : Nat) : Instr → Option Nat
  | .a | .b | .lit _ => some (d+1)
  | .bin _ => if 2 ≤ d then some (d-1) else none
def depthRun (d : Nat) : List Instr → Option Nat
  | [] => some d
  | i :: p => (depthStep d i).bind (fun d' => depthRun d' p)

theorem successful_step_depth {a b s i t}
    (h : step a b s i = some t) :
    depthStep s.length i = some t.length := by
  cases i with
  | a => cases ha : bounded a <;> simp [step,ha] at h
         subst t; rfl
  | b => cases hb : bounded b <;> simp [step,hb] at h
         subst t; rfl
  | lit n => cases hn : bounded n <;> simp [step,hn] at h
             subst t; rfl
  | bin op =>
    cases s with
    | nil => simp [step] at h
    | cons y s =>
      cases s with
      | nil => simp [step] at h
      | cons x rest =>
        cases hh : applyBin op x y <;> simp [step,hh] at h
        subst t
        simp [depthStep]

theorem successful_run_depth {a b p s t}
    (h : run a b s p = some t) : depthRun s.length p = some t.length := by
  induction p generalizing s with
  | nil => simp [run] at h; subst t; rfl
  | cons i p ih =>
    simp only [run] at h
    cases he : step a b s i with
    | none => simp [he] at h
    | some st =>
      simp [he] at h
      simp only [depthRun, successful_step_depth he, Option.bind_some]
      exact ih h

-- The checked machine may fail due to arithmetic; a shape-admitted
-- step that is not an arithmetic failure cannot underflow its stack.
theorem admitted_bin_no_underflow {s : List Nat} {op d}
    (h : depthStep s.length (.bin op) = some d) :
    ∃ y x rest, s = y :: x :: rest := by
  cases s with
  | nil => simp [depthStep] at h
  | cons y rest =>
    cases rest with
    | nil => simp [depthStep] at h
    | cons x rest => exact ⟨y,x,rest,rfl⟩

def acceptDepth (p : List Instr) : Bool := decide (depthRun 0 p = some 1)
theorem validated_single_result {a b p t}
    (h : acceptDepth p = true) (hr : run a b [] p = some t) :
    ∃ x, t = [x] := by
  have h1 : depthRun 0 p = some 1 := of_decide_eq_true h
  have h2 := successful_run_depth hr
  simp at h2
  rw [h1] at h2
  have h3 : t.length = 1 := (Option.some.inj h2).symm
  cases t with
  | nil => simp at h3
  | cons x xs =>
    cases xs with
    | nil => exact ⟨x,rfl⟩
    | cons y ys => simp at h3
#print axioms successful_step_depth
#print axioms successful_run_depth
#print axioms admitted_bin_no_underflow
#print axioms validated_single_result

example : eval 7 9 (.bin .sub (.bin .mul .a .b) (.lit 3)) = some 60 := by decide
example : eval (limit-1) 1 (.bin .add .a .b) = none := by decide
example : eval 0 1 (.bin .sub .a .b) = none := by decide
example : run 1 2 [] [.bin .add] = none := by decide
#print axioms bounded_sound
#print axioms applyBin_sound
#print axioms compile_correct
#print axioms accepted_correct
end Tarskian
