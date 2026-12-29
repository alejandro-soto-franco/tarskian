import IR
namespace Tarskian.X86
open Tarskian

-- The admitted subset of AMD64 machine instruction encodings. All are
-- memory-free apart from the standard RET stack effect, represented by the
-- ABI assumption of a valid caller return address. No calls, indirect branches,
-- or user-controlled addresses. Input registers: RDI, RSI. Output: RAX,RDX.
abbrev Bytes := List Nat
inductive Ins where
  | movA | addB | subB | mulB | jnc5 | xorEax | xorEdx | movEdxOne | ret
  deriving DecidableEq, Repr

def encode : Ins → Bytes
  | .movA => [0x48,0x89,0xf8] -- MOV RAX,RDI
  | .addB => [0x48,0x01,0xf0] -- ADD RAX,RSI
  | .subB => [0x48,0x29,0xf0] -- SUB RAX,RSI
  | .mulB => [0x48,0xf7,0xe6] -- MUL RSI (RDX:RAX)
  | .jnc5 => [0x73,0x05]      -- JNC rel8 +5, skip failure epilogue
  | .xorEax => [0x31,0xc0]
  | .xorEdx => [0x31,0xd2]
  | .movEdxOne => [0xba,1,0,0,0]
  | .ret => [0xc3]

-- Decoder recognizes actual machine bytes, not a caller-supplied opcode tag.
def decode (code : Bytes) : Option (Ins × Bytes) :=
  if code.take 3 = encode .movA then some (.movA,code.drop 3)
  else if code.take 3 = encode .addB then some (.addB,code.drop 3)
  else if code.take 3 = encode .subB then some (.subB,code.drop 3)
  else if code.take 3 = encode .mulB then some (.mulB,code.drop 3)
  else if code.take 2 = encode .jnc5 then some (.jnc5,code.drop 2)
  else if code.take 2 = encode .xorEax then some (.xorEax,code.drop 2)
  else if code.take 2 = encode .xorEdx then some (.xorEdx,code.drop 2)
  else if code.take 5 = encode .movEdxOne then some (.movEdxOne,code.drop 5)
  else if code.take 1 = encode .ret then some (.ret,code.drop 1)
  else none

theorem decode_encode (i : Ins) (tail : Bytes) :
    decode (encode i ++ tail) = some (i,tail) := by cases i <;> simp [decode,encode]

structure State where
  rdi : Nat
  rsi : Nat
  rax : Nat
  rdx : Nat
  cf : Bool
  deriving Repr
structure Return where
  value : Nat
  ok : Nat
  deriving DecidableEq, Repr

def word (n : Nat) : Nat := n % limit
def initial (a b : Nat) : State := ⟨a,b,0,0,false⟩

-- Explicit register and carry semantics, with the Intel unsigned MUL CF
-- defined by whether the high 64 bits are nonzero. ADD/SUB set carry/borrow.
-- 32-bit writes zero-extend. Other registers, memory and flags not consumed
-- by this subset are outside this projection of the architecture.
def execute : Nat → Bytes → State → Option Return
  | 0, _, _ => none
  | fuel+1, code, s =>
    match decode code with
    | none => none
    | some (.movA, rest) => execute fuel rest {s with rax:=s.rdi}
    | some (.addB, rest) =>
      let z := s.rax+s.rsi
      execute fuel rest {s with rax:=word z,cf:=decide (limit≤z)}
    | some (.subB, rest) =>
      execute fuel rest {s with rax:=word (s.rax+limit-s.rsi),cf:=decide (s.rax<s.rsi)}
    | some (.mulB, rest) =>
      let z := s.rax*s.rsi
      execute fuel rest {s with rax:=word z,rdx:=z/limit,cf:=decide (z/limit≠0)}
    | some (.jnc5, rest) =>
      if s.cf then execute fuel rest s else execute fuel (rest.drop 5) s
    | some (.xorEax, rest) => execute fuel rest {s with rax:=0,cf:=false}
    | some (.xorEdx, rest) => execute fuel rest {s with rdx:=0,cf:=false}
    | some (.movEdxOne, rest) => execute fuel rest {s with rdx:=1}
    | some (.ret, _) => some ⟨s.rax,s.rdx⟩

def opIns : Bin → Ins
  | .add => .addB
  | .sub => .subB
  | .mul => .mulB

def emit (op : Bin) : Bytes :=
  [Ins.movA,opIns op,.jnc5,.xorEax,.xorEdx,.ret,.movEdxOne,.ret].flatMap encode
def acceptBytes (op : Bin) (bytes : Bytes) : Bool := decide (bytes = emit op)
def result (r : Option Nat) : Return := match r with
  | some n => ⟨n,1⟩
  | none => ⟨0,0⟩

theorem word_small {x : Nat} (h : x < limit) : word x = x := Nat.mod_eq_of_lt h
theorem div_zero_iff_lt (z : Nat) : z / limit = 0 ↔ z < limit := by
  rw [Nat.div_eq_zero_iff]
  simp [limit]
theorem sub_word {a b : Nat} (ha : a < limit) (h : b ≤ a) :
    word (a+limit-b) = a-b := by
  have eq : a+limit-b = limit+(a-b) := by omega
  rw [eq]; unfold word
  rw [Nat.add_mod_left]
  apply Nat.mod_eq_of_lt; omega

theorem add_execute (a b : Nat) :
    execute 8 (emit .add) (initial a b) = some (result (applyBin .add a b)) := by
  change (if decide (limit ≤ a+b) then some (Return.mk 0 0) else some (Return.mk (word (a+b)) 1)) = _
  by_cases h : a+b < limit
  · have hn : ¬ limit ≤ a+b := by omega
    simp [result,applyBin,bounded,h,hn,word_small h]
  · have hn : limit ≤ a+b := by omega
    simp [result,applyBin,bounded,h,hn]

theorem mul_execute (a b : Nat) :
    execute 8 (emit .mul) (initial a b) = some (result (applyBin .mul a b)) := by
  change (if decide (a*b/limit≠0) then some (Return.mk 0 0) else some (Return.mk (word (a*b)) 1)) = _
  by_cases h : a*b < limit
  · have hz : a*b/limit = 0 := (div_zero_iff_lt _).2 h
    simp [result,applyBin,bounded,h,hz,word_small h]
  · have hz : a*b/limit ≠ 0 := fun hz => h ((div_zero_iff_lt _).1 hz)
    simp [result,applyBin,bounded,h,hz]

theorem sub_execute (a b : Nat) (ha : a < limit) :
    execute 8 (emit .sub) (initial a b) = some (result (applyBin .sub a b)) := by
  change (if decide (a<b) then some (Return.mk 0 0) else some (Return.mk (word (a+limit-b)) 1)) = _
  by_cases h : b ≤ a
  · have hn : ¬ a<b := by omega
    have hs : a-b < limit := by omega
    simp [result,applyBin,bounded,h,hn,hs,sub_word ha h]
  · have hn : a<b := by omega
    simp [result,applyBin,bounded,h,hn]

-- Byte equality is deliberately restrictive. No arbitrary executable or
-- unrecognized encoding is admitted; accepted bytes are interpreted by the
-- independent actual-byte decoder above.
theorem accepted_native_refinement (op : Bin) (bytes : Bytes) (a b : Nat)
    (ha : a < limit) (_hb : b < limit)
    (h : acceptBytes op bytes = true) :
    execute 8 bytes (initial a b) = some (result (applyBin op a b)) := by
  have he : bytes = emit op := of_decide_eq_true h
  rw [he]
  cases op with
  | add => exact add_execute a b
  | mul => exact mul_execute a b
  | sub => exact sub_execute a b ha

theorem emitted_bytes_bounded (op : Bin) : ∀ v ∈ emit op, v < 256 := by
  cases op <;> simp [emit,opIns,encode]

example : emit .add = [0x48,0x89,0xf8,0x48,0x01,0xf0,0x73,5,0x31,0xc0,0x31,0xd2,0xc3,0xba,1,0,0,0,0xc3] := by decide
example : execute 8 (emit .mul) (initial (limit-1) 2) = some ⟨0,0⟩ := by decide
example : execute 8 (emit .sub) (initial 2 7) = some ⟨0,0⟩ := by decide
example : execute 8 (emit .add) (initial 2 7) = some ⟨9,1⟩ := by decide
example : acceptBytes .add (emit .mul) = false := by decide
example : acceptBytes .add (emit .add ++ [0x90]) = false := by decide

-- Compositional link from byte-refined native leaf functions back to
-- arbitrary checked postfix programs. The dispatcher and physical calling
-- convention are separate implementation/refinement obligations.
def nativeApply (op : Bin) (a b : Nat) : Option Nat :=
  match execute 8 (emit op) (initial a b) with
  | some r => if r.ok = 1 then some r.value else none
  | none => none
theorem native_apply_eq {a b : Nat} (ha : a < limit) (hb : b < limit) (op : Bin) :
    nativeApply op a b = applyBin op a b := by
  unfold nativeApply
  rw [accepted_native_refinement op (emit op) a b ha hb (by simp [acceptBytes])]
  cases applyBin op a b <;> rfl

def nativeStep (a b : Nat) (s : List Nat) : Instr → Option (List Nat)
  | .a => (bounded a).map (· :: s)
  | .b => (bounded b).map (· :: s)
  | .lit n => (bounded n).map (· :: s)
  | .bin op => match s with
    | y::x::rest => (nativeApply op x y).map (· :: rest)
    | _ => none

def WordStack (s : List Nat) : Prop := ∀ x ∈ s, x < limit

theorem native_step_eq {a b : Nat} {s : List Nat} (h : WordStack s) (i : Instr) :
    nativeStep a b s i = step a b s i := by
  cases i with
  | a | b | lit => rfl
  | bin op =>
    cases s with
    | nil => rfl
    | cons y rest =>
      cases rest with
      | nil => rfl
      | cons x rest =>
        have hx : x < limit := h x (by simp)
        have hy : y < limit := h y (by simp)
        simp [nativeStep,step,native_apply_eq hx hy op]

theorem step_preserves_words {a b : Nat} {s t : List Nat} {i : Instr}
    (h : WordStack s) (hs : step a b s i = some t) : WordStack t := by
  cases i with
  | a =>
    cases hh : bounded a <;> simp [step,hh] at hs
    subst t
    intro x hx; simp at hx
    rcases hx with rfl|hx
    · exact (bounded_sound hh).2
    · exact h x hx
  | b =>
    cases hh : bounded b <;> simp [step,hh] at hs
    subst t
    intro x hx; simp at hx
    rcases hx with rfl|hx
    · exact (bounded_sound hh).2
    · exact h x hx
  | lit n =>
    cases hh : bounded n <;> simp [step,hh] at hs
    subst t
    intro x hx; simp at hx
    rcases hx with rfl|hx
    · exact (bounded_sound hh).2
    · exact h x hx
  | bin op =>
    cases s with
    | nil => simp [step] at hs
    | cons y r =>
      cases r with
      | nil => simp [step] at hs
      | cons x r =>
        cases he : applyBin op x y <;> simp [step,he] at hs
        subst t
        intro v hv; simp at hv
        rcases hv with rfl|hv
        · exact (applyBin_sound he).1
        · exact h v (by simp [hv])

def nativeRun (a b : Nat) (s : List Nat) : List Instr → Option (List Nat)
  | [] => some s
  | i::p => (nativeStep a b s i).bind (fun t => nativeRun a b t p)
theorem native_run_eq (a b : Nat) (p : List Instr) (s : List Nat) (h : WordStack s) :
    nativeRun a b s p = run a b s p := by
  induction p generalizing s with
  | nil => rfl
  | cons i p ih =>
    simp only [nativeRun,run,native_step_eq h i]
    cases he : step a b s i with
    | none => rfl
    | some t =>
      simp only [Option.bind_some]
      exact ih t (step_preserves_words h he)

theorem native_expression (a b : Nat) (e : Expr) :
    nativeRun a b [] (compile e) = (eval a b e).map (· :: []) := by
  rw [native_run_eq a b (compile e) [] (by simp [WordStack]),compile_correct]
#print axioms native_apply_eq
#print axioms native_step_eq
#print axioms step_preserves_words
#print axioms native_run_eq
#print axioms native_expression
#print axioms decode_encode
#print axioms word_small
#print axioms div_zero_iff_lt
#print axioms sub_word
#print axioms accepted_native_refinement
#print axioms emitted_bytes_bounded
end Tarskian.X86
