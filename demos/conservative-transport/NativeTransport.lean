import Transport
import X86
namespace Tarskian.Transport
open Tarskian.X86

def nativeAdvance : List Nat → List Nat → List Nat → Option (List Nat)
  | [],[],[] => some []
  | m::ms,f::fs,g::gs => do
      let r ← nativeApply .sub m f
      let v ← nativeApply .add r g
      let ns ← nativeAdvance ms fs gs
      pure (v::ns)
  | _,_,_ => none

theorem outflow_budget {ms fs gs ns}
    (h : advance ms fs gs = some ns) : fs.sum ≤ ms.sum := by
  induction ms generalizing fs gs ns with
  | nil =>
    cases fs <;> cases gs <;> simp [advance] at h
    simp
  | cons m ms ih =>
    cases fs with
    | nil => simp [advance] at h
    | cons f fs =>
      cases gs with
      | nil => simp [advance] at h
      | cons g gs =>
        simp only [advance] at h
        split at h
        · rename_i hf
          cases he : advance ms fs gs with
          | none => simp [he] at h
          | some rest =>
            have hl := ih he
            simp; omega
        · contradiction

theorem native_machine_refines {ms fs gs ns}
    (h : machineAdvance ms fs gs = some ns)
    (hm : WordStack ms) (hf : WordStack fs) (hg : WordStack gs) :
    nativeAdvance ms fs gs = some ns := by
  induction ms generalizing fs gs ns with
  | nil =>
    cases fs <;> cases gs <;> simp [machineAdvance] at h
    subst ns; rfl
  | cons m ms ih =>
    cases fs with
    | nil => simp [machineAdvance] at h
    | cons f fs =>
      cases gs with
      | nil => simp [machineAdvance] at h
      | cons g gs =>
        simp only [machineAdvance] at h
        have hm0 := hm m (by simp)
        have hf0 := hf f (by simp)
        have hg0 := hg g (by simp)
        cases hr : applyBin .sub m f with
        | none => simp [hr] at h
        | some r =>
          have hR := (applyBin_sound hr).1
          cases hv : applyBin .add r g with
          | none => simp [hr,hv] at h
          | some v =>
            cases ht : machineAdvance ms fs gs with
            | none => simp [hr,hv,ht] at h
            | some tail =>
              simp [hr,hv,ht] at h; subst ns
              have htail := ih ht
                (fun x hx => hm x (by simp [hx]))
                (fun x hx => hf x (by simp [hx]))
                (fun x hx => hg x (by simp [hx]))
              simp [nativeAdvance,native_apply_eq hm0 hf0 .sub,hr,native_apply_eq hR hg0 .add,hv,htail]

-- The admitted periodic transport computation refines all the way down
-- to the byte-decoded x86 leaf model, for every representable input.
-- The concrete Rust dispatcher and host loader remain assumptions.
theorem admitted_native_transport {ms fs gs ns}
    (h : check ms fs gs = some ns) :
    nativeAdvance ms fs gs = some ns ∧ ns.sum = ms.sum := by
  have hc := checked_conservation h
  have hm : WordStack ms := fun x hx => Nat.lt_of_le_of_lt (item_le_sum hx) (hc.1 ▸ hc.2)
  have hmachine := admitted_machine_refinement h
  unfold check at h
  split at h
  · rename_i hb
    have hf : WordStack fs :=
      fun x hx => Nat.lt_of_le_of_lt (item_le_sum hx) (Nat.lt_of_le_of_lt (outflow_budget h) hb.1)
    have hg : WordStack gs := by
      intro x hx
      have hsum := outflow_budget h
      rw [hb.2] at hsum
      exact Nat.lt_of_le_of_lt (item_le_sum hx) (Nat.lt_of_le_of_lt hsum hb.1)
    exact ⟨native_machine_refines hmachine.1 hm hf hg,hc.1⟩
  · contradiction

#print axioms outflow_budget
#print axioms native_machine_refines
#print axioms admitted_native_transport
end Tarskian.Transport
