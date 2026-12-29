/-
  Native execution contract, independent model. Std only.
  The address arithmetic is Nat; explicit bounds are obligations before
  converting to fixed-width machine addresses. Device ownership and a
  backend refinement are separate, unproved premises.
-/
import Std

namespace VerifiedNative

def addressLimit : Nat := 2^64

structure Region where
  base : Nat
  bytes : Nat
  deriving Repr

def SpanOK (r : Region) (n : Nat) : Prop :=
  r.base < addressLimit ∧ r.base % 8 = 0 ∧ 8*n ≤ r.bytes ∧ r.base+r.bytes ≤ addressLimit

instance (r : Region) (n : Nat) : Decidable (SpanOK r n) := by
  unfold SpanOK; infer_instance

def Disjoint (a b : Region) : Prop :=
  a.base + a.bytes ≤ b.base ∨ b.base + b.bytes ≤ a.base

instance (a b : Region) : Decidable (Disjoint a b) := by
  unfold Disjoint; infer_instance

structure Launch where
  n : Nat
  blocks : Nat
  lanes : Nat
  inputA : Region
  inputB : Region
  output : Region
  deriving Repr

def Valid (d : Launch) : Prop :=
  0 < d.lanes ∧ d.lanes ≤ 1024 ∧ d.blocks ≤ 2147483647 ∧
  d.n ≤ d.blocks*d.lanes ∧
  SpanOK d.inputA d.n ∧ SpanOK d.inputB d.n ∧ SpanOK d.output d.n ∧
  Disjoint d.inputA d.inputB ∧ Disjoint d.inputA d.output ∧
  Disjoint d.inputB d.output

instance (d : Launch) : Decidable (Valid d) := by unfold Valid; infer_instance

def admit (d : Launch) : Bool := decide (Valid d)

theorem admit_sound (d : Launch) (h : admit d = true) : Valid d := by
  unfold admit at h; exact of_decide_eq_true h

theorem admit_complete (d : Launch) (h : Valid d) : admit d = true := by
  simp [admit, h]

def addr (r : Region) (i : Nat) : Nat := r.base + 8*i

theorem addr_safe {r : Region} {n i : Nat} (h : SpanOK r n) (hi : i < n) :
    r.base ≤ addr r i ∧ addr r i + 8 ≤ r.base+r.bytes ∧ addr r i + 8 ≤ addressLimit := by
  rcases h with ⟨_, _, hsize, hend⟩
  unfold addr; omega

theorem different_cells_disjoint {r : Region} {i j : Nat} (h : i ≠ j) :
    addr r i + 8 ≤ addr r j ∨ addr r j + 8 ≤ addr r i := by
  unfold addr
  omega

theorem different_regions_disjoint {a b : Region} {n i j : Nat}
    (ha : SpanOK a n) (hb : SpanOK b n) (hd : Disjoint a b) (hi : i < n) (hj : j < n) :
    addr a i + 8 ≤ addr b j ∨ addr b j + 8 ≤ addr a i := by
  obtain ⟨habase, haend, _⟩ := addr_safe ha hi
  obtain ⟨hbbase, hbend, _⟩ := addr_safe hb hj
  unfold Disjoint at hd
  omega

def gid (d : Launch) (b t : Nat) : Nat := b*d.lanes+t

theorem gid_bound {d : Launch} {b t : Nat} (hb : b < d.blocks) (ht : t < d.lanes) :
    gid d b t < d.blocks*d.lanes := by
  have h := Nat.mul_le_mul_right d.lanes (Nat.succ_le_of_lt hb)
  rw [Nat.succ_mul] at h
  unfold gid
  omega

theorem gid_unique {d : Launch} {b t b' t' : Nat}
    (ht : t < d.lanes) (ht' : t' < d.lanes)
    (he : gid d b t = gid d b' t') : b=b' ∧ t=t' := by
  unfold gid at he
  by_cases h : b=b'
  · subst b'; omega
  · have hlt : b < b' ∨ b' < b := by omega
    rcases hlt with hlt | hlt
    · have hmul := Nat.mul_le_mul_right d.lanes (Nat.succ_le_of_lt hlt)
      rw [Nat.succ_mul] at hmul
      omega
    · have hmul := Nat.mul_le_mul_right d.lanes (Nat.succ_le_of_lt hlt)
      rw [Nat.succ_mul] at hmul
      omega

theorem launch_coverage {d : Launch} (h : Valid d) {i : Nat} (hi : i < d.n) :
    ∃ b t, b < d.blocks ∧ t < d.lanes ∧ gid d b t = i := by
  rcases h with ⟨hp, _, _, hcover, _, _, _, _, _, _⟩
  refine ⟨i/d.lanes, i%d.lanes, ?_, Nat.mod_lt i hp, ?_⟩
  · apply (Nat.div_lt_iff_lt_mul hp).2
    omega
  · unfold gid
    rw [Nat.mul_comm (i/d.lanes) d.lanes]
    exact Nat.div_add_mod i d.lanes

theorem launch_address_no_wrap {d : Launch} (h : Valid d) {b t : Nat}
    (hb : b < d.blocks) (ht : t < d.lanes) :
    gid d b t < addressLimit := by
  have hh := gid_bound hb ht
  rcases h with ⟨_, hlanes, hblocks, _, _, _, _, _, _, _⟩
  have h1 := Nat.mul_le_mul_right d.lanes hblocks
  have h2 := Nat.mul_le_mul_left 2147483647 hlanes
  unfold addressLimit
  omega

-- First explicit fixed-width lowering, including both scaled offsets
-- and the machine thread index. No wraparound may change admitted semantics.
def addr64 (r : Region) (i : Nat) : BitVec 64 :=
  BitVec.ofNat 64 r.base + BitVec.ofNat 64 8 * BitVec.ofNat 64 i

def gid64 (d : Launch) (b t : Nat) : BitVec 64 :=
  BitVec.ofNat 64 b * BitVec.ofNat 64 d.lanes + BitVec.ofNat 64 t

theorem addr64_refines {r : Region} {n i : Nat} (h : SpanOK r n) (hi : i < n) :
    (addr64 r i).toNat = addr r i := by
  obtain ⟨_,_,hlim⟩ := addr_safe h hi
  unfold addr64
  rw [← BitVec.ofNat_mul, ← BitVec.ofNat_add, BitVec.toNat_ofNat]
  change addr r i % addressLimit = addr r i
  exact Nat.mod_eq_of_lt (by omega)

theorem gid64_refines {d : Launch} (h : Valid d) {b t : Nat}
    (hb : b < d.blocks) (ht : t < d.lanes) :
    (gid64 d b t).toNat = gid d b t := by
  unfold gid64
  rw [← BitVec.ofNat_mul, ← BitVec.ofNat_add, BitVec.toNat_ofNat]
  change gid d b t % addressLimit = gid d b t
  exact Nat.mod_eq_of_lt (launch_address_no_wrap h hb ht)

theorem count_fits {d : Launch} (h : Valid d) : d.n < addressLimit := by
  rcases h with ⟨_, hlanes, hblocks, hn, _, _, _, _, _, _⟩
  have h1 := Nat.mul_le_mul_right d.lanes hblocks
  have h2 := Nat.mul_le_mul_left 2147483647 hlanes
  unfold addressLimit
  omega

theorem guard64_refines {d : Launch} (h : Valid d) {b t : Nat}
    (hb : b < d.blocks) (ht : t < d.lanes) :
    ((gid64 d b t).toNat < (BitVec.ofNat 64 d.n).toNat) ↔ gid d b t < d.n := by
  rw [gid64_refines h hb ht, BitVec.toNat_ofNat]
  change (gid d b t < d.n % addressLimit) ↔ _
  rw [Nat.mod_eq_of_lt (count_fits h)]

def Memory (α : Type) := Nat → α

def write {α : Type} (m : Memory α) (p : Nat) (v : α) : Memory α :=
  fun q => if q=p then v else m q

-- A small explicit guarded-map semantic primitive. The abstract machine
-- has exactly two reads and one write on a live lane, no effects otherwise.
structure Effect (α : Type) where
  readA : Nat
  readB : Nat
  writeAt : Nat
  value : α

def effect {α : Type} (d : Launch) (f : α → α → α) (m : Memory α) (i : Nat) :
    Option (Effect α) :=
  if i < d.n then
    some ⟨addr d.inputA i, addr d.inputB i, addr d.output i,
      f (m (addr d.inputA i)) (m (addr d.inputB i))⟩ else none

def runLane {α : Type} (d : Launch) (f : α → α → α) (m : Memory α) (i : Nat) :=
  match effect d f m i with
  | none => m
  | some e => write m e.writeAt e.value

theorem inactive_no_access {α : Type} (d : Launch) (f : α → α → α) (m : Memory α)
    {i : Nat} (h : d.n ≤ i) : effect d f m i = none := by
  simp [effect, Nat.not_lt.mpr h]

theorem inactive_identity {α : Type} (d : Launch) (f : α → α → α) (m : Memory α)
    {i : Nat} (h : d.n ≤ i) : runLane d f m i = m := by
  simp [runLane, inactive_no_access d f m h]

theorem active_effect_safe {α : Type} {d : Launch} (h : admit d = true)
    (f : α → α → α) (m : Memory α) {i : Nat} (hi : i < d.n) :
    ∃ e, effect d f m i = some e ∧
      d.inputA.base ≤ e.readA ∧ e.readA+8 ≤ d.inputA.base+d.inputA.bytes ∧
      d.inputB.base ≤ e.readB ∧ e.readB+8 ≤ d.inputB.base+d.inputB.bytes ∧
      d.output.base ≤ e.writeAt ∧ e.writeAt+8 ≤ d.output.base+d.output.bytes ∧
      e.readA+8 ≤ addressLimit ∧ e.readB+8 ≤ addressLimit ∧ e.writeAt+8 ≤ addressLimit := by
  rcases admit_sound d h with ⟨_,_,_,_,ha,hb,ho,_,_,_⟩
  obtain ⟨ha1,ha2,ha3⟩ := addr_safe ha hi
  obtain ⟨hb1,hb2,hb3⟩ := addr_safe hb hi
  obtain ⟨ho1,ho2,ho3⟩ := addr_safe ho hi
  refine ⟨⟨addr d.inputA i, addr d.inputB i, addr d.output i,
    f (m (addr d.inputA i)) (m (addr d.inputB i))⟩, ?_, ha1,ha2,hb1,hb2,ho1,ho2,ha3,hb3,ho3⟩
  simp [effect, hi]

theorem no_input_write_alias {d : Launch} (h : Valid d) {i j : Nat}
    (hi : i < d.n) (hj : j < d.n) :
    addr d.inputA i ≠ addr d.output j ∧ addr d.inputB i ≠ addr d.output j := by
  rcases h with ⟨_,_,_,_,ha,hb,ho,_,hao,hbo⟩
  have ha' := different_regions_disjoint ha ho hao hi hj
  have hb' := different_regions_disjoint hb ho hbo hi hj
  omega

theorem valid_lanes_commute {α : Type} {d : Launch} (h : Valid d) (f : α → α → α)
    (m : Memory α) {i j : Nat} (hi : i < d.n) (hj : j < d.n) (hij : i ≠ j) :
    runLane d f (runLane d f m i) j = runLane d f (runLane d f m j) i := by
  obtain ⟨haj,hbj⟩ := no_input_write_alias h (i:=i) (j:=j) hi hj
  obtain ⟨hai,hbi⟩ := no_input_write_alias h (i:=j) (j:=i) hj hi
  have hd := different_cells_disjoint (r:=d.output) hij
  have ho : addr d.output i ≠ addr d.output j := by omega
  funext q
  simp [runLane, effect, hi, hj, write, haj,hbj,hai,hbi]
  by_cases hq : q = addr d.output i
  · subst q; simp [ho]
  · by_cases hq' : q = addr d.output j
    · simp [hq', Ne.symm ho]
    · simp [hq,hq']

theorem input_preserved {α : Type} {d : Launch} (h : Valid d)
    (f : α → α → α) (m : Memory α) {j : Nat} (hj : j < d.n) (i : Nat) :
    runLane d f m i (addr d.inputA j) = m (addr d.inputA j) ∧
    runLane d f m i (addr d.inputB j) = m (addr d.inputB j) := by
  by_cases hi : i < d.n
  · obtain ⟨ha,hb⟩ := no_input_write_alias h hj hi
    simp [runLane, effect, hi, write, ha, hb]
  · rw [inactive_identity d f m (Nat.le_of_not_gt hi)]
    exact ⟨rfl,rfl⟩

theorem output_of_lane {α : Type} {d : Launch} (f : α → α → α) (m : Memory α)
    {i : Nat} (hi : i < d.n) :
    runLane d f m i (addr d.output i) = f (m (addr d.inputA i)) (m (addr d.inputB i)) := by
  simp [runLane,effect,hi,write]

theorem other_output_preserved {α : Type} {d : Launch} (f : α → α → α) (m : Memory α)
    {i j : Nat} (h : j ≠ i) :
    runLane d f m i (addr d.output j) = m (addr d.output j) := by
  by_cases hi : i < d.n
  · have hd := different_cells_disjoint (r:=d.output) h
    have hn : addr d.output j ≠ addr d.output i := by omega
    simp [runLane,effect,hi,write,hn]
  · rw [inactive_identity d f m (Nat.le_of_not_gt hi)]

def runSeq {α : Type} (d : Launch) (f : α → α → α) (m : Memory α) : List Nat → Memory α
  | [] => m
  | i::is => runSeq d f (runLane d f m i) is

-- This is a schedule-independent *semantic* refinement of the pointwise map,
-- not a theorem about an unmodeled GPU ISA or actual concurrent memory.
theorem schedule_correct {α : Type} {d : Launch} (h : Valid d)
    (f : α → α → α) (m : Memory α) {j : Nat} (hj : j < d.n) (schedule : List Nat) :
    runSeq d f m schedule (addr d.output j) =
      if j ∈ schedule then f (m (addr d.inputA j)) (m (addr d.inputB j))
      else m (addr d.output j) := by
  induction schedule generalizing m with
  | nil => simp [runSeq]
  | cons i is ih =>
    rw [runSeq, ih]
    obtain ⟨ha,hb⟩ := input_preserved h f m hj i
    by_cases hm : j ∈ is
    · simp [hm,ha,hb]
    · by_cases he : j=i
      · subst i
        simp [hm,output_of_lane f m hj]
      · have hp := other_output_preserved (d:=d) f m he
        simp [hm,he,hp]

theorem every_element_after_complete_schedule {α : Type} {d : Launch} (h : Valid d)
    (f : α → α → α) (m : Memory α) {j : Nat} (hj : j < d.n)
    (schedule : List Nat) (hcover : ∀ i, i < d.n → i ∈ schedule) :
    runSeq d f m schedule (addr d.output j) = f (m (addr d.inputA j)) (m (addr d.inputB j)) := by
  rw [schedule_correct h f m hj schedule]
  simp [hcover j hj]

-- Negative and positive controls run as kernel-reduced exact decisions.
def good : Launch := ⟨4099,33,128,⟨4096,8*4099⟩,⟨65536,8*4099⟩,⟨131072,8*4099⟩⟩
example : admit good = true := by decide
example : admit {good with blocks:=32} = false := by decide
example : admit {good with output:=good.inputA} = false := by decide
example : admit {good with inputB:=⟨65537,8*4099⟩} = false := by decide
example : admit {good with inputA:=⟨4096,8*4099-1⟩} = false := by decide
example : admit {good with output:=⟨2^64-16,8*4099⟩} = false := by decide
example : admit {good with lanes:=1025} = false := by decide
example : admit {good with blocks:=2147483648} = false := by decide
#print axioms admit_sound
#print axioms launch_coverage
#print axioms gid_unique
#print axioms launch_address_no_wrap
#print axioms addr64_refines
#print axioms gid64_refines
#print axioms guard64_refines
#print axioms active_effect_safe
#print axioms inactive_identity
#print axioms valid_lanes_commute
#print axioms schedule_correct
#print axioms every_element_after_complete_schedule

end VerifiedNative
