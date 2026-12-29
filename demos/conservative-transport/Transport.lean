import IR
namespace Tarskian.Transport

-- For each finite-volume cell, incoming and outgoing extensive masses
-- are nonnegative integer quanta. No outgoing budget may exceed its mass.
-- Shared transport uses matching total outgoing/incoming; a cyclic
-- shift gives the periodic, directed one-dimensional benchmark.
def advance : List Nat → List Nat → List Nat → Option (List Nat)
  | [],[],[] => some []
  | m::ms,f::fs,g::gs => if f ≤ m then
      (advance ms fs gs).map ((m-f+g)::·)
      else none
  | _,_,_ => none

theorem balance {ms fs gs ns : List Nat} (h : advance ms fs gs = some ns) :
    ns.sum + fs.sum = ms.sum + gs.sum := by
  induction ms generalizing fs gs ns with
  | nil =>
    cases fs <;> cases gs <;> simp [advance] at h
    subst ns; rfl
  | cons m ms ih =>
    cases fs with
    | nil => simp [advance] at h
    | cons f fs =>
      cases gs with
      | nil => simp [advance] at h
      | cons g gs =>
        simp only [advance] at h
        split at h
        · rename_i hb
          cases he : advance ms fs gs with
          | none => simp [he] at h
          | some rest =>
            simp [he] at h
            subst ns
            have hi := ih he
            simp [List.sum_cons]
            omega
        · contradiction

theorem conservation {ms fs gs ns : List Nat}
    (h : advance ms fs gs = some ns) (hc : fs.sum = gs.sum) :
    ns.sum = ms.sum := by
  have hbal := balance h
  omega

-- Check the global budget before executing. This is an exact finite
-- arithmetic certificate, independent of floating-point behavior.
def check (ms fs gs : List Nat) : Option (List Nat) :=
  if ms.sum < limit ∧ fs.sum = gs.sum then advance ms fs gs else none

theorem checked_conservation {ms fs gs ns}
    (h : check ms fs gs = some ns) :
    ns.sum = ms.sum ∧ ns.sum < limit := by
  unfold check at h
  split at h
  · rename_i hc
    have he := conservation h hc.2
    exact ⟨he,he ▸ hc.1⟩
  · contradiction

theorem item_le_sum {x : Nat} {xs : List Nat} (h : x ∈ xs) : x ≤ xs.sum := by
  induction xs with
  | nil => simp at h
  | cons a xs ih =>
    simp at h
    rcases h with rfl|h
    · simp
    · have := ih h
      simp; omega

theorem checked_word {ms fs gs ns} (h : check ms fs gs = some ns) :
    ∀ n ∈ ns, n < limit := by
  intro n hn
  exact Nat.lt_of_le_of_lt (item_le_sum hn) (checked_conservation h).2

def rotateIncoming (xs : List Nat) : List Nat :=
  match xs.reverse with
  | [] => []
  | f::rest => f::rest.reverse

theorem rotate_sum (xs : List Nat) : (rotateIncoming xs).sum = xs.sum := by
  unfold rotateIncoming
  cases he : xs.reverse with
  | nil =>
    have h2 : xs = [] := by simpa using congrArg List.reverse he
    simp [h2]
  | cons f rest =>
    have hr : xs = rest.reverse ++ [f] := by
      simpa using congrArg List.reverse he
    simp [List.sum_cons, List.sum_append, hr, Nat.add_comm]

theorem periodic_conservation {ms fs ns} (h : advance ms fs (rotateIncoming fs) = some ns) :
    ns.sum = ms.sum := conservation h (rotate_sum fs).symm

-- One mathematical cell update lowers to two checked u64 operations.
-- When a valid conservative global step fits into a single u64, local
-- subtraction and addition both succeed (no intermediate overflow).
theorem cell_refinement {m f g : Nat} (hf : f ≤ m) (_hm : m < limit)
    (hn : m-f+g < limit) :
    (applyBin .sub m f).bind (fun r => applyBin .add r g) = some (m-f+g) := by
  have hr : m-f < limit := by omega
  simp [applyBin,bounded,hf,hr,hn]

theorem checked_first_cell {m f g ms fs gs ns}
    (h : check (m::ms) (f::fs) (g::gs) = some ns) :
    (applyBin .sub m f).bind (fun r => applyBin .add r g) = some (m-f+g) := by
  have hc := checked_conservation h
  unfold check at h
  split at h
  · rename_i hb
    have hm : m < limit := by simpa using Nat.lt_of_le_of_lt (item_le_sum (xs:=m::ms) (by simp)) hb.1
    simp only [advance] at h
    split at h
    · rename_i hfg
      cases he : advance ms fs gs with
      | none => simp [he] at h
      | some rest =>
        simp [he] at h; subst ns
        have hn := Nat.lt_of_le_of_lt (item_le_sum (x:=m-f+g) (xs:=(m-f+g)::rest) (by simp)) hc.2
        exact cell_refinement hfg hm hn
    · contradiction
  · contradiction

def machineAdvance : List Nat → List Nat → List Nat → Option (List Nat)
  | [],[],[] => some []
  | m::ms,f::fs,g::gs => do
      let t ← applyBin .sub m f
      let v ← applyBin .add t g
      let tail ← machineAdvance ms fs gs
      pure (v::tail)
  | _,_,_ => none

theorem machine_refines {ms fs gs ns : List Nat}
    (h : advance ms fs gs = some ns)
    (hb : ∀ m ∈ ms, m < limit)
    (hn : ∀ n ∈ ns, n < limit) :
    machineAdvance ms fs gs = some ns := by
  induction ms generalizing fs gs ns with
  | nil =>
    cases fs <;> cases gs <;> simp [advance] at h
    subst ns; rfl
  | cons m ms ih =>
    cases fs with
    | nil => simp [advance] at h
    | cons f fs =>
      cases gs with
      | nil => simp [advance] at h
      | cons g gs =>
        simp only [advance] at h
        split at h
        · rename_i hfg
          cases he : advance ms fs gs with
          | none => simp [he] at h
          | some rest =>
            simp [he] at h; subst ns
            have hm := hb m (by simp)
            have hl := hn (m-f+g) (by simp)
            have htail := ih he (fun x hx => hb x (by simp [hx]))
              (fun x hx => hn x (by simp [hx]))
            have hr : m-f < limit := by omega
            simp [machineAdvance,applyBin,bounded,hfg,hr,hl,htail]
        · contradiction

theorem admitted_machine_refinement {ms fs gs ns}
    (h : check ms fs gs = some ns) :
    machineAdvance ms fs gs = some ns ∧ ns.sum = ms.sum := by
  have hc := checked_conservation h
  have hw := checked_word h
  have hb : ∀ m ∈ ms, m < limit := by
    intro m hm
    exact Nat.lt_of_le_of_lt (item_le_sum hm) (hc.1 ▸ hc.2)
  unfold check at h
  split at h
  · exact ⟨machine_refines h hb hw,hc.1⟩
  · contradiction

#print axioms machine_refines
#print axioms admitted_machine_refinement
-- Quantized upwind transport at Courant number 1/4: outgoing is floor(m/4).
-- Compare the integer-quanta update to the exact rational discrete scheme,
-- not to the continuum PDE. Local rounding residual is bounded by 3/4 quantum.
theorem quarter_flux_residual (m p : Int) :
    -3 ≤ 4*(m-m/4+p/4) - (3*m+p) ∧
    4*(m-m/4+p/4) - (3*m+p) ≤ 3 := by
  have hm := Int.ediv_mul_add_emod m 4
  have hp := Int.ediv_mul_add_emod p 4
  have hml := Int.emod_nonneg m (by decide : (4:Int)≠0)
  have hpl := Int.emod_nonneg p (by decide : (4:Int)≠0)
  have hmh := Int.emod_lt_of_pos m (by decide : (0:Int)<4)
  have hph := Int.emod_lt_of_pos p (by decide : (0:Int)<4)
  omega

-- At a time step with denominator D, exact cell values are x/D and y/D.
-- If preceding errors are at most E quanta, after one update they are at
-- most E+1. Thus, by induction, the infinity norm error is <= steps.
theorem quarter_error_step (m p x y D E : Int)
    (hd : 0 < D) (_he : 0 ≤ E)
    (hm : -(E*D) ≤ m*D-x ∧ m*D-x ≤ E*D)
    (hp : -(E*D) ≤ p*D-y ∧ p*D-y ≤ E*D) :
    -((E+1)*(4*D)) ≤ (m-m/4+p/4)*(4*D)-(3*x+y) ∧
    (m-m/4+p/4)*(4*D)-(3*x+y) ≤ (E+1)*(4*D) := by
  have h := quarter_flux_residual m p
  have hl := Int.mul_le_mul_of_nonneg_right h.1 (show 0 ≤ D by omega)
  have hh := Int.mul_le_mul_of_nonneg_right h.2 (show 0 ≤ D by omega)
  have eq : (m-m/4+p/4)*(4*D)-(3*x+y) =
      3*(m*D-x)+(p*D-y)+(4*(m-m/4+p/4)-(3*m+p))*D := by grind
  have eb : (E+1)*(4*D) = 4*(E*D)+4*D := by grind
  rw [eq,eb]
  omega

#print axioms quarter_flux_residual
#print axioms quarter_error_step
example : check [100,200,300] [25,50,75] [75,25,50] = some [150,175,275] := by decide
example : check [1,2] [2,0] [0,2] = none := by decide
example : check [1,2] [1,0] [0,0] = none := by decide
#print axioms balance
#print axioms conservation
#print axioms checked_conservation
#print axioms checked_word
#print axioms rotate_sum
#print axioms periodic_conservation
#print axioms cell_refinement
#print axioms checked_first_cell
end Tarskian.Transport
