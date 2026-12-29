import Std
namespace Tarskian.Authority

-- All identities share one monotonically increasing namespace.  A buffer
-- identifier is never reissued; an event identifier is never reissued.
structure Job where
  id : Nat
  a : Nat
  b : Nat
  out : Nat
  deriving DecidableEq, Repr
structure State where
  next : Nat
  live : List Nat
  pending : List Job
  deriving Repr
def empty : State := ⟨1, [], []⟩
def touches (j : Job) (x : Nat) : Prop := j.a = x ∨ j.b = x ∨ j.out = x
instance (j : Job) (x : Nat) : Decidable (touches j x) := by unfold touches; infer_instance
def conflicts (j k : Job) : Prop :=
  touches j k.out ∨ touches k j.out
instance (j k : Job) : Decidable (conflicts j k) := by unfold conflicts; infer_instance
def valid (s : State) (j : Job) : Prop :=
  j.a ∈ s.live ∧ j.b ∈ s.live ∧ j.out ∈ s.live ∧
  j.out ≠ j.a ∧ j.out ≠ j.b
instance (s : State) (j : Job) : Decidable (valid s j) := by unfold valid; infer_instance
def available (s : State) (j : Job) : Bool :=
  decide (valid s j) && s.pending.all (fun k => decide (¬ conflicts j k))
def allocate (s : State) : Nat × State :=
  (s.next, {s with next := s.next+1, live := s.next :: s.live})
def submit (s : State) (a b out : Nat) : Option (Nat × State) :=
  let j : Job := ⟨s.next, a, b, out⟩
  if available s j then some (s.next, {s with next := s.next+1, pending := j :: s.pending})
  else none
def free (s : State) (x : Nat) : Option State :=
  if x ∈ s.live ∧ s.pending.all (fun j => decide (¬ touches j x)) = true then
    some {s with live := s.live.filter (· ≠ x)}
  else none
def finish (s : State) (id : Nat) : Option State :=
  if s.pending.any (fun j => j.id == id) then
    some {s with pending := s.pending.filter (fun j => j.id ≠ id)}
  else none

def Fresh (s : State) : Prop :=
  (∀ x ∈ s.live, x < s.next) ∧ (∀ j ∈ s.pending, j.id < s.next)
def Safe (s : State) : Prop :=
  Fresh s ∧ (∀ j ∈ s.pending, valid s j) ∧
  (∀ j ∈ s.pending, ∀ k ∈ s.pending, j.id ≠ k.id → ¬ conflicts j k)

theorem empty_safe : Safe empty := by simp [Safe, Fresh, empty]
theorem available_sound {s j} (h : available s j = true) :
    valid s j ∧ ∀ k ∈ s.pending, ¬ conflicts j k := by
  simpa [available, List.all_eq_true] using h

theorem allocate_safe {s} (h : Safe s) : Safe (allocate s).2 := by
  rcases h with ⟨⟨hl,hp⟩,hv,hc⟩
  refine ⟨⟨?_,?_⟩,?_,?_⟩
  · intro x hx; simp [allocate] at hx ⊢; rcases hx with rfl|hx
    · omega
    · have := hl x hx; omega
  · intro j hj; have := hp j hj; simp [allocate]; omega
  · intro j hj
    rcases hv j hj with ⟨ha,hb,ho,hna,hnb⟩
    exact ⟨by simp [allocate,ha],by simp [allocate,hb],by simp [allocate,ho],hna,hnb⟩
  · exact hc

theorem allocate_fresh {s} (h : Safe s) :
    (allocate s).1 ∉ s.live ∧ ∀ j ∈ s.pending, j.id ≠ (allocate s).1 := by
  constructor
  · intro hm; have := h.1.1 s.next hm; omega
  · intro j hm he; have := h.1.2 j hm; simp [allocate] at he; omega

theorem submit_safe {s a b out id t}
    (hs : Safe s) (h : submit s a b out = some (id,t)) :
    Safe t := by
  simp only [submit] at h
  split at h
  · rename_i hgood
    have hv := available_sound hgood
    simp only [Option.some.injEq, Prod.mk.injEq] at h
    rcases h with ⟨rfl,rfl⟩
    rcases hs with ⟨⟨hl,hp⟩,hvalid,hconf⟩
    refine ⟨⟨?_,?_⟩,?_,?_⟩
    · intro x hx; have := hl x hx; simp; omega
    · intro j hj; simp at hj; rcases hj with rfl|hj
      · simp
      · have := hp j hj; simp; omega
    · intro j hj; simp at hj; rcases hj with rfl|hj
      · exact hv.1
      · exact hvalid j hj
    · intro j hj k hk hne
      simp at hj hk
      rcases hj with rfl|hj <;> rcases hk with rfl|hk
      · contradiction
      · exact hv.2 k hk
      · intro hc; apply hv.2 j hj; exact hc.elim Or.inr Or.inl
      · exact hconf j hj k hk hne
  · contradiction

theorem free_safe {s x t} (hs : Safe s) (h : free s x = some t) :
    Safe t ∧ x ∉ t.live ∧ (∀ j ∈ s.pending, ¬ touches j x) := by
  unfold free at h
  split at h
  · rename_i hf
    simp at h
    subst t
    have hn : ∀ j ∈ s.pending, ¬ touches j x := by
      simpa [List.all_eq_true] using hf.2
    rcases hs with ⟨⟨hl,hp⟩,hv,hc⟩
    refine ⟨⟨⟨?_,hp⟩,?_,hc⟩,by simp,hn⟩
    · intro y hy; exact hl y (List.mem_filter.mp hy).1
    · intro j hj
      rcases hv j hj with ⟨ha,hb,ho,hna,hnb⟩
      have hnt := hn j hj
      simp only [touches, not_or] at hnt
      exact ⟨by simp [ha,hnt.1],by simp [hb,hnt.2.1],by simp [ho,hnt.2.2],hna,hnb⟩
  · contradiction

theorem finish_safe {s id t} (hs : Safe s) (h : finish s id = some t) :
    Safe t ∧ ∀ j ∈ t.pending, j.id ≠ id := by
  unfold finish at h
  split at h
  · simp at h; subst t
    rcases hs with ⟨⟨hl,hp⟩,hv,hc⟩
    refine ⟨⟨⟨hl,?_⟩,?_,?_⟩,?_⟩
    · intro j hj; exact hp j (List.mem_filter.mp hj).1
    · intro j hj; exact hv j (List.mem_filter.mp hj).1
    · intro j hj k hk hne; exact hc j (List.mem_filter.mp hj).1 k (List.mem_filter.mp hk).1 hne
    · intro j hj; simpa using (List.mem_filter.mp hj).2
  · contradiction

-- Every transition increases the counter or leaves it unchanged.
inductive Transition : State → State → Prop where
  | alloc (s) : Transition s (allocate s).2
  | launch {s a b out id t} : submit s a b out = some (id,t) → Transition s t
  | dealloc {s x t} : free s x = some t → Transition s t
  | complete {s id t} : finish s id = some t → Transition s t
theorem transition_safe {s t} (h : Transition s t) (hs : Safe s) : Safe t := by
  cases h with
  | alloc => exact allocate_safe hs
  | launch h => exact submit_safe hs h
  | dealloc h => exact (free_safe hs h).1
  | complete h => exact (finish_safe hs h).1
theorem counter_monotone {s t} (h : Transition s t) : s.next ≤ t.next := by
  cases h with
  | alloc => simp [allocate]
  | launch h =>
    simp only [submit] at h
    split at h
    · simp only [Option.some.injEq, Prod.mk.injEq] at h
      rcases h with ⟨rfl,rfl⟩
      simp
    · contradiction
  | dealloc h =>
    unfold free at h
    split at h
    · simp at h; subst t; simp
    · contradiction
  | complete h =>
    unfold finish at h
    split at h
    · simp at h; subst t; simp
    · contradiction
inductive Trace : State → State → Prop where
  | nil (s) : Trace s s
  | cons {s t u} : Trace s t → Transition t u → Trace s u
theorem trace_safe {s t} (hs : Safe s) (h : Trace s t) : Safe t := by
  induction h with
  | nil => exact hs
  | cons _ h ih => exact transition_safe h ih
theorem trace_counter {s t} (h : Trace s t) : s.next ≤ t.next := by
  induction h with
  | nil => exact Nat.le_refl _
  | cons _ h ih => exact Nat.le_trans ih (counter_monotone h)
theorem allocated_id_never_reissued {s t} (h : Trace (allocate s).2 t) :
    (allocate s).1 < t.next := by
  have hm := trace_counter h
  simp [allocate] at hm ⊢
  omega
def RetiredBuffer (s : State) (x : Nat) : Prop := x < s.next ∧ x ∉ s.live
def RetiredEvent (s : State) (id : Nat) : Prop := id < s.next ∧ ∀ j ∈ s.pending, j.id ≠ id

theorem retired_buffer_step {s t x} (hr : RetiredBuffer s x) (h : Transition s t) :
    RetiredBuffer t x := by
  have hm := counter_monotone h
  refine ⟨by have := hr.1; omega,?_⟩
  cases h with
  | alloc =>
    simp [allocate]
    exact ⟨by have := hr.1; omega,hr.2⟩
  | launch h =>
    simp only [submit] at h
    split at h
    · simp only [Option.some.injEq,Prod.mk.injEq] at h
      rcases h with ⟨_,rfl⟩; exact hr.2
    · contradiction
  | dealloc h =>
    unfold free at h
    split at h
    · simp at h; subst t
      intro hx; exact hr.2 (List.mem_filter.mp hx).1
    · contradiction
  | complete h =>
    unfold finish at h
    split at h
    · simp at h; subst t; exact hr.2
    · contradiction

theorem retired_event_step {s t id} (hr : RetiredEvent s id) (h : Transition s t) :
    RetiredEvent t id := by
  have hm := counter_monotone h
  refine ⟨by have := hr.1; omega,?_⟩
  cases h with
  | alloc => exact hr.2
  | launch h =>
    simp only [submit] at h
    split at h
    · simp only [Option.some.injEq,Prod.mk.injEq] at h
      rcases h with ⟨_,rfl⟩
      intro j hj; simp at hj
      rcases hj with rfl|hj
      · simp; have := hr.1; omega
      · exact hr.2 j hj
    · contradiction
  | dealloc h =>
    unfold free at h
    split at h
    · simp at h; subst t; exact hr.2
    · contradiction
  | complete h =>
    unfold finish at h
    split at h
    · simp at h; subst t
      intro j hj; exact hr.2 j (List.mem_filter.mp hj).1
    · contradiction

theorem retired_buffer_forever {s t x} (hr : RetiredBuffer s x) (h : Trace s t) :
    RetiredBuffer t x := by
  induction h with
  | nil => exact hr
  | cons _ h ih => exact retired_buffer_step ih h
theorem retired_event_forever {s t id} (hr : RetiredEvent s id) (h : Trace s t) :
    RetiredEvent t id := by
  induction h with
  | nil => exact hr
  | cons _ h ih => exact retired_event_step ih h
#print axioms retired_buffer_forever
#print axioms retired_event_forever
#print axioms transition_safe
#print axioms counter_monotone
#print axioms trace_safe
#print axioms trace_counter
#print axioms allocated_id_never_reissued

#print axioms empty_safe
#print axioms allocate_safe
#print axioms allocate_fresh
#print axioms submit_safe
#print axioms free_safe
#print axioms finish_safe
end Tarskian.Authority
