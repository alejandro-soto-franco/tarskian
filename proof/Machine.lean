import Kernel
namespace VerifiedNative

-- An independently specified tiny instruction dialect. It has explicit
-- registers, fixed-width address lowering, guard, ordered load/eval/store
-- and halt. It is a model language, not a complete PTX/CPU instruction set.
inductive Opcode
  | guard | loadA | loadB | eval | store | halt
  deriving DecidableEq, Repr

inductive Access
  | read (address width : Nat)
  | write (address width : Nat)
  deriving DecidableEq, Repr

structure Registers (α : Type) where
  a : Option α := none
  b : Option α := none
  result : Option α := none

structure MachineState (α : Type) where
  memory : Memory α
  reg : Registers α := {}
  trace : List Access := []
  halted : Bool := false

def initial {α : Type} (m : Memory α) : MachineState α := { memory := m }

def step {α : Type} (d : Launch) (f : α → α → α) (i : BitVec 64)
    (s : MachineState α) (op : Opcode) : Option (MachineState α) :=
  if s.halted then some s else
  match op with
  | .guard =>
    if i.toNat < (BitVec.ofNat 64 d.n).toNat then some s else some {s with halted:=true}
  | .loadA =>
    let p := (addr64 d.inputA i.toNat).toNat
    some {s with reg := {s.reg with a := some (s.memory p)}, trace := s.trace ++ [.read p 8]}
  | .loadB =>
    let p := (addr64 d.inputB i.toNat).toNat
    some {s with reg := {s.reg with b := some (s.memory p)}, trace := s.trace ++ [.read p 8]}
  | .eval =>
    match s.reg.a, s.reg.b with
    | some x, some y => some {s with reg := {s.reg with result := some (f x y)}}
    | _,_ => none
  | .store =>
    match s.reg.result with
    | none => none
    | some v =>
      let p := (addr64 d.output i.toNat).toNat
      some {s with memory := write s.memory p v, trace := s.trace ++ [.write p 8]}
  | .halt => some {s with halted:=true}

def run {α : Type} (d : Launch) (f : α → α → α) (i : BitVec 64)
    (s : MachineState α) : List Opcode → Option (MachineState α)
  | [] => some s
  | op::ops =>
    match step d f i s op with
    | none => none
    | some next => run d f i next ops

def compile : List Opcode := [.guard, .loadA, .loadB, .eval, .store, .halt]

def acceptProgram (ops : List Opcode) : Bool := decide (ops = compile)

theorem accept_program_sound (ops : List Opcode) (h : acceptProgram ops = true) :
    ops = compile := by unfold acceptProgram at h; exact of_decide_eq_true h

theorem compiled_inactive {α : Type} {d : Launch} (h : Valid d) (f : α → α → α)
    (m : Memory α) {b t : Nat} (hb : b < d.blocks) (ht : t < d.lanes)
    (hi : d.n ≤ gid d b t) :
    run d f (gid64 d b t) (initial m) compile =
      some {memory:=m, halted:=true} := by
  have hg := gid64_refines h hb ht
  have hn : (BitVec.ofNat 64 d.n).toNat = d.n := by
    rw [BitVec.toNat_ofNat]
    exact Nat.mod_eq_of_lt (count_fits h)
  have hnot : ¬gid d b t < d.n := Nat.not_lt.mpr hi
  simp [run, compile, step, initial, hg, hn, hnot]

theorem compiled_active {α : Type} {d : Launch} (h : Valid d) (f : α → α → α)
    (m : Memory α) {b t : Nat} (hb : b < d.blocks) (ht : t < d.lanes)
    (hi : gid d b t < d.n) :
    run d f (gid64 d b t) (initial m) compile =
      some {memory:=runLane d f m (gid d b t),
            reg:= ⟨some (m (addr d.inputA (gid d b t))),
                    some (m (addr d.inputB (gid d b t))),
                    some (f (m (addr d.inputA (gid d b t))) (m (addr d.inputB (gid d b t))))⟩,
            trace:=[.read (addr d.inputA (gid d b t)) 8, .read (addr d.inputB (gid d b t)) 8,
             .write (addr d.output (gid d b t)) 8], halted:=true} := by
  have hg := gid64_refines h hb ht
  have hn : (BitVec.ofNat 64 d.n).toNat = d.n := by
    rw [BitVec.toNat_ofNat]; exact Nat.mod_eq_of_lt (count_fits h)
  rcases h with ⟨_,_,_,_,ha,hb',ho,_,_,_⟩
  have ha64 := addr64_refines ha hi
  have hb64 := addr64_refines hb' hi
  have ho64 := addr64_refines ho hi
  simp [run, compile, step, initial, hg, hn, hi, ha64, hb64, ho64, runLane, effect]

-- Admission + exact canonical instruction-list check permits a refinement
-- theorem with explicit effect trace. No native execution is trusted here.
theorem accepted_active_refinement {α : Type} {d : Launch} (f : α → α → α) (m : Memory α)
    (ops : List Opcode) (hd : admit d = true) (hp : acceptProgram ops = true)
    {b t : Nat} (hb : b < d.blocks) (ht : t < d.lanes) (hi : gid d b t < d.n) :
    ∃ s, run d f (gid64 d b t) (initial m) ops = some s ∧
      s.halted = true ∧ s.memory = runLane d f m (gid d b t) ∧
      s.trace = [.read (addr d.inputA (gid d b t)) 8, .read (addr d.inputB (gid d b t)) 8,
                 .write (addr d.output (gid d b t)) 8] := by
  rw [accept_program_sound ops hp]
  rw [compiled_active (admit_sound d hd) f m hb ht hi]
  exact ⟨_,rfl,rfl,rfl,rfl⟩

theorem accepted_inactive_refinement {α : Type} {d : Launch} (f : α → α → α) (m : Memory α)
    (ops : List Opcode) (hd : admit d = true) (hp : acceptProgram ops = true)
    {b t : Nat} (hb : b < d.blocks) (ht : t < d.lanes) (hi : d.n ≤ gid d b t) :
    run d f (gid64 d b t) (initial m) ops = some {memory:=m, halted:=true} := by
  rw [accept_program_sound ops hp]
  exact compiled_inactive (admit_sound d hd) f m hb ht hi

theorem accepted_trace_bounds {α : Type} {d : Launch}
    (f : α → α → α) (m : Memory α) (ops : List Opcode)
    (hd : admit d = true) (hp : acceptProgram ops = true)
    {b t : Nat} (hb : b < d.blocks) (ht : t < d.lanes) :
    ∃ s, run d f (gid64 d b t) (initial m) ops = some s ∧
      s.halted = true ∧ s.memory = runLane d f m (gid d b t) ∧
      (∀ p w, Access.read p w ∈ s.trace → w=8 ∧
        ((d.inputA.base ≤ p ∧ p+w ≤ d.inputA.base+d.inputA.bytes) ∨
         (d.inputB.base ≤ p ∧ p+w ≤ d.inputB.base+d.inputB.bytes)) ∧ p+w≤addressLimit) ∧
      (∀ p w, Access.write p w ∈ s.trace → w=8 ∧
        d.output.base≤p ∧ p+w≤d.output.base+d.output.bytes ∧ p+w≤addressLimit) := by
  by_cases hi : gid d b t < d.n
  · obtain ⟨s,hs,hh,hm,htrace⟩ := accepted_active_refinement f m ops hd hp hb ht hi
    rcases admit_sound d hd with ⟨_,_,_,_,ha,hb',ho,_,_,_⟩
    obtain ⟨ha1,ha2,ha3⟩ := addr_safe ha hi
    obtain ⟨hb1,hb2,hb3⟩ := addr_safe hb' hi
    obtain ⟨ho1,ho2,ho3⟩ := addr_safe ho hi
    refine ⟨s,hs,hh,hm,?_,?_⟩
    · intro p w hx
      rw [htrace] at hx
      simp at hx
      rcases hx with h | h
      · rcases h with ⟨rfl,rfl⟩
        exact ⟨rfl,Or.inl ⟨ha1,ha2⟩,ha3⟩
      · rcases h with ⟨rfl,rfl⟩
        exact ⟨rfl,Or.inr ⟨hb1,hb2⟩,hb3⟩
    · intro p w hx
      rw [htrace] at hx
      simp at hx
      rcases hx with ⟨rfl,rfl⟩
      exact ⟨rfl,ho1,ho2,ho3⟩
  · have hh := Nat.le_of_not_gt hi
    refine ⟨{memory:=m,halted:=true},
      accepted_inactive_refinement f m ops hd hp hb ht hh,rfl,?_,?_,?_⟩
    · rw [inactive_identity d f m hh]
    · simp
    · simp

example : acceptProgram compile = true := by decide
example : acceptProgram [.loadA,.guard,.loadB,.eval,.store,.halt] = false := by decide
example : acceptProgram [.guard,.loadA,.loadB,.eval,.store,.store,.halt] = false := by decide
example : acceptProgram [.guard,.loadA,.loadB,.eval,.store] = false := by decide
example : step good Nat.add (BitVec.ofNat 64 0) (initial (fun i => i+1)) .eval = none := by decide
example : step good Nat.add (BitVec.ofNat 64 0) (initial (fun i => i+1)) .store = none := by decide

#print axioms accept_program_sound
#print axioms compiled_inactive
#print axioms compiled_active
#print axioms accepted_active_refinement
#print axioms accepted_inactive_refinement
#print axioms accepted_trace_bounds
end VerifiedNative
