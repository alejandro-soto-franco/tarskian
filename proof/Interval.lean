import Std
namespace Tarskian.Interval

def ceilDiv (n d : Int) : Int := n/d + if n % d = 0 then 0 else 1

theorem outward_rounding (n d : Int) (hd : 0 < d) :
    (n/d)*d ≤ n ∧ n ≤ ceilDiv n d * d := by
  have hd0 : d ≠ 0 := by omega
  refine ⟨Int.ediv_mul_le n hd0,?_⟩
  have hr := Int.emod_lt_of_pos n hd
  have he := Int.ediv_mul_add_emod n d
  unfold ceilDiv
  split
  · simp_all
  · rw [Int.add_mul]
    simp only [Int.one_mul]
    omega

-- If all four products of endpoints lie in [L,H], so does every
-- product from the two intervals. No floating-point assumptions.
theorem corner_enclosure
    {al ah bl bh a b L H : Int}
    (ha : al ≤ a ∧ a ≤ ah) (hb : bl ≤ b ∧ b ≤ bh)
    (ll : L ≤ al*bl ∧ al*bl ≤ H)
    (lh : L ≤ al*bh ∧ al*bh ≤ H)
    (hl : L ≤ ah*bl ∧ ah*bl ≤ H)
    (hh : L ≤ ah*bh ∧ ah*bh ≤ H) :
    L ≤ a*b ∧ a*b ≤ H := by
  have sub {x : Int} (hxl : L ≤ x*bl ∧ x*bl ≤ H) (hxh : L ≤ x*bh ∧ x*bh ≤ H) : L ≤ x*b ∧ x*b ≤ H := by
    by_cases hx : 0 ≤ x
    · exact ⟨Int.le_trans hxl.1 (Int.mul_le_mul_of_nonneg_left hb.1 hx),
        Int.le_trans (Int.mul_le_mul_of_nonneg_left hb.2 hx) hxh.2⟩
    · have hx' : x ≤ 0 := by omega
      exact ⟨Int.le_trans hxh.1 (Int.mul_le_mul_of_nonpos_left hx' hb.2),
        Int.le_trans (Int.mul_le_mul_of_nonpos_left hx' hb.1) hxl.2⟩
  have h1 := sub ll lh
  have h2 := sub hl hh
  by_cases hx : 0 ≤ b
  · exact ⟨Int.le_trans h1.1 (Int.mul_le_mul_of_nonneg_right ha.1 hx),
      Int.le_trans (Int.mul_le_mul_of_nonneg_right ha.2 hx) h2.2⟩
  · have hx' : b ≤ 0 := by omega
    exact ⟨Int.le_trans h2.1 (Int.mul_le_mul_of_nonpos_right ha.2 hx'),
      Int.le_trans (Int.mul_le_mul_of_nonpos_right ha.1 hx') h1.2⟩

-- Exact scaled rational enclosure: actual product a*b over the positive
-- fixed-point scale lies between floor(L/s) and ceil(H/s).
theorem scaled_product
    {al ah bl bh a b L H s : Int}
    (ha : al ≤ a ∧ a ≤ ah) (hb : bl ≤ b ∧ b ≤ bh) (hs : 0 < s)
    (ll : L ≤ al*bl ∧ al*bl ≤ H)
    (lh : L ≤ al*bh ∧ al*bh ≤ H)
    (hl : L ≤ ah*bl ∧ ah*bl ≤ H)
    (hh : L ≤ ah*bh ∧ ah*bh ≤ H) :
    (L/s)*s ≤ a*b ∧ a*b ≤ ceilDiv H s * s := by
  have he := corner_enclosure ha hb ll lh hl hh
  exact ⟨Int.le_trans (outward_rounding L s hs).1 he.1,Int.le_trans he.2 (outward_rounding H s hs).2⟩

-- Addition/subtraction preserve intervals exactly at common scale.
theorem add_enclosure {al ah bl bh a b : Int}
    (ha : al ≤ a ∧ a ≤ ah) (hb : bl ≤ b ∧ b ≤ bh) :
    al+bl ≤ a+b ∧ a+b ≤ ah+bh := by omega

theorem sub_enclosure {al ah bl bh a b : Int}
    (ha : al ≤ a ∧ a ≤ ah) (hb : bl ≤ b ∧ b ≤ bh) :
    al-bh ≤ a-b ∧ a-b ≤ ah-bl := by omega
theorem positive_quotient {al ah bl bh a b s : Int}
    (ha : al ≤ a ∧ a ≤ ah) (hb : bl ≤ b ∧ b ≤ bh)
    (hal : 0 ≤ al) (hbl : 0 < bl) (hs : 0 < s) :
    (al*s/bh)*b ≤ a*s ∧ a*s ≤ ceilDiv (ah*s) bl * b := by
  have hbh : 0 < bh := by omega
  have hq0 : 0 ≤ al*s/bh := by
    apply Int.le_ediv_of_mul_le hbh
    simp only [Int.zero_mul]
    exact Int.mul_nonneg hal (by omega)
  have htop : 0 ≤ ceilDiv (ah*s) bl := by
    have h := (outward_rounding (ah*s) bl hbl).2
    have hnon : 0 ≤ ah*s := Int.mul_nonneg (by omega) (by omega)
    apply Int.le_of_mul_le_mul_right _ hbl
    simp only [Int.zero_mul]
    exact Int.le_trans hnon h
  exact ⟨Int.le_trans (Int.mul_le_mul_of_nonneg_left hb.2 hq0)
      (Int.le_trans (outward_rounding (al*s) bh hbh).1
        (Int.mul_le_mul_of_nonneg_right ha.1 (by omega))),
    Int.le_trans (Int.mul_le_mul_of_nonneg_right ha.2 (by omega))
      (Int.le_trans (outward_rounding (ah*s) bl hbl).2
        (Int.mul_le_mul_of_nonneg_left hb.1 htop))⟩

-- Rational state semantics: endpoint units themselves can be
-- nonintegral. This allows successive rounded operations, not only
-- tests at grid points.
def Contains (lo hi p q : Int) : Prop := 0 < q ∧ lo*q ≤ p ∧ p ≤ hi*q

private theorem rescale_lower {a b d : Int} (h : a ≤ b) (hd : 0 ≤ d) :
    a*d ≤ b*d := Int.mul_le_mul_of_nonneg_right h hd

theorem rational_product {al ah bl bh a b q r L H s : Int}
    (ha : Contains al ah a q) (hb : Contains bl bh b r) (hs : 0 < s)
    (ll : L ≤ al*bl ∧ al*bl ≤ H)
    (lh : L ≤ al*bh ∧ al*bh ≤ H)
    (hl : L ≤ ah*bl ∧ ah*bl ≤ H)
    (hh : L ≤ ah*bh ∧ ah*bh ≤ H) :
    Contains (L/s) (ceilDiv H s) (a*b) (s*(q*r)) := by
  have hqr : 0 < q*r := Int.mul_pos ha.1 hb.1
  have hc (x y : Int) (h : L ≤ x*y ∧ x*y ≤ H) :
      L*(q*r) ≤ (x*q)*(y*r) ∧ (x*q)*(y*r) ≤ H*(q*r) := by
    have he : (x*q)*(y*r) = (x*y)*(q*r) := by ac_rfl
    rw [he]
    exact ⟨rescale_lower h.1 (by omega),rescale_lower h.2 (by omega)⟩
  have hp := corner_enclosure ha.2 hb.2 (hc al bl ll) (hc al bh lh) (hc ah bl hl) (hc ah bh hh)
  have hlow := rescale_lower (outward_rounding L s hs).1 (show 0 ≤ q*r by omega)
  have hhigh := rescale_lower (outward_rounding H s hs).2 (show 0 ≤ q*r by omega)
  rw [Int.mul_assoc] at hlow hhigh
  exact ⟨Int.mul_pos hs hqr,Int.le_trans hlow hp.1,Int.le_trans hp.2 hhigh⟩

theorem rational_add {al ah bl bh a b q r : Int}
    (ha : Contains al ah a q) (hb : Contains bl bh b r) :
    Contains (al+bl) (ah+bh) (a*r+b*q) (q*r) := by
  have h1 := rescale_lower ha.2.1 (show 0 ≤ r by have := hb.1; omega)
  have h2 := rescale_lower hb.2.1 (show 0 ≤ q by have := ha.1; omega)
  have h3 := rescale_lower ha.2.2 (show 0 ≤ r by have := hb.1; omega)
  have h4 := rescale_lower hb.2.2 (show 0 ≤ q by have := ha.1; omega)
  have el : (al+bl)*(q*r) = (al*q)*r+(bl*r)*q := by rw [Int.add_mul]; ac_rfl
  have eh : (ah+bh)*(q*r) = (ah*q)*r+(bh*r)*q := by rw [Int.add_mul]; ac_rfl
  refine ⟨Int.mul_pos ha.1 hb.1,?_,?_⟩
  · rw [el]; omega
  · rw [eh]; omega

theorem rational_sub {al ah bl bh a b q r : Int}
    (ha : Contains al ah a q) (hb : Contains bl bh b r) :
    Contains (al-bh) (ah-bl) (a*r-b*q) (q*r) := by
  have h1 := rescale_lower ha.2.1 (show 0 ≤ r by have := hb.1; omega)
  have h2 := rescale_lower hb.2.1 (show 0 ≤ q by have := ha.1; omega)
  have h3 := rescale_lower ha.2.2 (show 0 ≤ r by have := hb.1; omega)
  have h4 := rescale_lower hb.2.2 (show 0 ≤ q by have := ha.1; omega)
  have el : (al-bh)*(q*r) = (al*q)*r-(bh*r)*q := by rw [Int.sub_mul]; ac_rfl
  have eh : (ah-bl)*(q*r) = (ah*q)*r-(bl*r)*q := by rw [Int.sub_mul]; ac_rfl
  refine ⟨Int.mul_pos ha.1 hb.1,?_,?_⟩
  · rw [el]; omega
  · rw [eh]; omega
theorem rational_positive_div {al ah bl bh a b q r s : Int}
    (ha : Contains al ah a q) (hb : Contains bl bh b r)
    (hal : 0 ≤ al) (hbl : 0 < bl) (hs : 0 < s) :
    Contains (al*s/bh) (ceilDiv (ah*s) bl) (s*a*r) (q*b) := by
  have hbh : 0 < bh := by
    by_cases hn : 0 < bh
    · exact hn
    · exfalso
      have hn' : bh ≤ 0 := by omega
      have h1 := Int.mul_nonpos_of_nonpos_of_nonneg hn' (show 0 ≤ r by have := hb.1; omega)
      have h2 := Int.mul_pos hbl hb.1
      have h3 := hb.2.1; have h4 := hb.2.2
      omega
  have hbpos : 0 < b := Int.lt_of_lt_of_le (Int.mul_pos hbl hb.1) hb.2.1
  let lower := al*s/bh
  let upper := ceilDiv (ah*s) bl
  have hl : 0 ≤ lower := by
    dsimp [lower]
    apply Int.le_ediv_of_mul_le hbh
    simp only [Int.zero_mul]
    exact Int.mul_nonneg hal (by omega)
  have hah : 0 ≤ ah := by
    have hh := Int.mul_nonneg hal (show 0 ≤ q by have := ha.1; omega)
    have h := Int.le_trans hh (Int.le_trans ha.2.1 ha.2.2)
    exact Int.le_of_mul_le_mul_right (by simpa using h) ha.1
  have hu : 0 ≤ upper := by
    apply Int.le_of_mul_le_mul_right _ hbl
    simp only [Int.zero_mul]
    exact Int.le_trans (Int.mul_nonneg hah (by omega)) (outward_rounding (ah*s) bl hbl).2
  have hqr := Int.mul_pos ha.1 hb.1
  refine ⟨Int.mul_pos ha.1 hbpos,?_,?_⟩
  · change lower*(q*b) ≤ s*a*r
    calc
      lower*(q*b) = (lower*b)*q := by ac_rfl
      _ ≤ (lower*(bh*r))*q := rescale_lower (Int.mul_le_mul_of_nonneg_left hb.2.2 hl) (by have := ha.1; omega)
      _ = (lower*bh)*(q*r) := by ac_rfl
      _ ≤ (al*s)*(q*r) := rescale_lower (outward_rounding (al*s) bh hbh).1 (by omega)
      _ = (al*q)*(s*r) := by ac_rfl
      _ ≤ a*(s*r) := rescale_lower ha.2.1 (Int.mul_nonneg (by omega) (by have := hb.1; omega))
      _ = s*a*r := by ac_rfl
  · change s*a*r ≤ upper*(q*b)
    calc
      s*a*r = a*(s*r) := by ac_rfl
      _ ≤ (ah*q)*(s*r) := rescale_lower ha.2.2 (Int.mul_nonneg (by omega) (by have := hb.1; omega))
      _ = (ah*s)*(q*r) := by ac_rfl
      _ ≤ (upper*bl)*(q*r) := rescale_lower (outward_rounding (ah*s) bl hbl).2 (by omega)
      _ = (upper*(bl*r))*q := by ac_rfl
      _ ≤ (upper*b)*q := rescale_lower (Int.mul_le_mul_of_nonneg_left hb.2.1 hu) (by have := ha.1; omega)
      _ = upper*(q*b) := by ac_rfl
-- Rational finite-offset positivity: a=A/D,b=B/D. The common
-- denominator D⁴ is positive. We prove algebraic numerator nonnegative
-- under |a|,|b| < 1 without approximating it.
private theorem square_nonneg (x : Int) : 0 ≤ x*x := by
  by_cases hx : 0 ≤ x
  · exact Int.mul_nonneg hx hx
  · have h := Int.mul_nonneg (show 0 ≤ -x by omega) (show 0 ≤ -x by omega)
    have he : (-x)*(-x) = x*x := by grind
    rw [he] at h
    exact h

theorem offset_term_nonnegative (A B D : Int)
    (_hD : 0 < D) (ha : -D < A ∧ A < D) (hb : -D < B ∧ B < D) :
    0 ≤ (A*A+A*B+B*B)*(D*D) - (A*A)*(B*B) := by
  have hsqA : 0 ≤ A*A := square_nonneg A
  have hsqB : 0 ≤ B*B := square_nonneg B
  have hsqD : 0 ≤ D*D := square_nonneg D
  have hB : 0 ≤ (D-B)*(D+B) := Int.mul_nonneg (by omega) (by omega)
  have hDsub : 0 ≤ D*D-B*B := by
    have he : (D-B)*(D+B) = D*D-B*B := by grind
    omega
  by_cases h : 0 ≤ A*B
  · have hp := Int.mul_nonneg hsqA hDsub
    have hq := Int.mul_nonneg h hsqD
    have hr := Int.mul_nonneg hsqB hsqD
    have he : (A*A+A*B+B*B)*(D*D) - (A*A)*(B*B) =
      (A*A)*(D*D-B*B)+(A*B)*(D*D)+(B*B)*(D*D) := by grind
    omega
  · have hpos : 0 ≤ D*D+A*B := by
      have h1 := Int.mul_nonneg (show 0 ≤ D+A by omega) (show 0 ≤ D+B by omega)
      have h2 := Int.mul_nonneg (show 0 ≤ D-A by omega) (show 0 ≤ D-B by omega)
      have he : (D+A)*(D+B)+(D-A)*(D-B)=2*(D*D+A*B) := by grind
      omega
    have hp := Int.mul_nonneg (square_nonneg (A+B)) hsqD
    have hq := Int.mul_nonneg (show 0 ≤ -(A*B) by omega) hpos
    have he : (A*A+A*B+B*B)*(D*D) - (A*A)*(B*B) =
      (A+B)*(A+B)*(D*D)+(-(A*B))*(D*D+A*B) := by grind
    omega
theorem nonnegative_clamp {lo hi p q : Int}
    (h : Contains lo hi p q) (hp : 0 ≤ p) :
    Contains (max lo 0) hi p q := by
  refine ⟨h.1,?_,h.2.2⟩
  by_cases hl : 0 ≤ lo
  · have he : max lo 0 = lo := by omega
    rw [he]; exact h.2.1
  · have he : max lo 0 = 0 := by omega
    rw [he]; simpa using hp
-- Executable reference corresponding to Rust's Q32.32 operations.
structure I where
  lo : Int
  hi : Int
  deriving Repr, DecidableEq
def scale : Int := 4294967296
def checked (lo hi : Int) : Option I :=
  if -9223372036854775808 ≤ lo ∧ lo ≤ hi ∧ hi ≤ 9223372036854775807 then
    some ⟨lo,hi⟩ else none
def point (x : Int) : I := ⟨x,x⟩
def iAdd (a b : I) : Option I := checked (a.lo+b.lo) (a.hi+b.hi)
def iSub (a b : I) : Option I := checked (a.lo-b.hi) (a.hi-b.lo)
def low (a b : I) : Int := min (min (a.lo*b.lo) (a.lo*b.hi)) (min (a.hi*b.lo) (a.hi*b.hi))
def high (a b : I) : Int := max (max (a.lo*b.lo) (a.lo*b.hi)) (max (a.hi*b.lo) (a.hi*b.hi))
def iMul (a b : I) : Option I := checked (low a b / scale) (ceilDiv (high a b) scale)
def iDiv (a b : I) : Option I :=
  if 0 ≤ a.lo ∧ 0 < b.lo then checked (a.lo*scale/b.hi) (ceilDiv (a.hi*scale) b.lo) else none
def iClamp (a : I) : Option I := checked (max a.lo 0) a.hi
def iSquare (a : I) : Option I := (iMul a a).bind iClamp
def offset (a b : I) : Option I := do
  if ¬ (-scale < a.lo ∧ a.lo ≤ a.hi ∧ a.hi < scale ∧ -scale < b.lo ∧ b.lo ≤ b.hi ∧ b.hi < scale) then none else
    let a2 ← iSquare a
    let b2 ← iSquare b
    let t ← iAdd a2 (← iMul a b)
    let t ← iAdd t b2
    let t ← iSub t (← iMul a2 b2)
    let t ← iClamp t
    let num ← iMul (← iSquare (← iSub a b)) t
    let den ← iMul (← iSub (point scale) a2) (← iSub (point scale) b2)
    let den ← iMul den (point (2*scale))
    iDiv num den

theorem checked_sound {lo hi i} (h : checked lo hi = some i) : i = ⟨lo,hi⟩ := by
  unfold checked at h
  split at h <;> simp_all

theorem iMul_sound {a b i : I} {x y q r : Int}
    (ha : Contains a.lo a.hi x q) (hb : Contains b.lo b.hi y r)
    (h : iMul a b = some i) :
    Contains i.lo i.hi (x*y) (scale*(q*r)) := by
  have he := checked_sound h
  rw [he]
  apply rational_product ha hb (by decide)
  all_goals unfold low high; omega

theorem iAdd_sound {a b i : I} {x y q r : Int}
    (ha : Contains a.lo a.hi x q) (hb : Contains b.lo b.hi y r)
    (h : iAdd a b = some i) :
    Contains i.lo i.hi (x*r+y*q) (q*r) := by
  rw [checked_sound h]; exact rational_add ha hb

theorem iSub_sound {a b i : I} {x y q r : Int}
    (ha : Contains a.lo a.hi x q) (hb : Contains b.lo b.hi y r)
    (h : iSub a b = some i) :
    Contains i.lo i.hi (x*r-y*q) (q*r) := by
  rw [checked_sound h]; exact rational_sub ha hb

theorem iDiv_sound {a b i : I} {x y q r : Int}
    (ha : Contains a.lo a.hi x q) (hb : Contains b.lo b.hi y r)
    (h : iDiv a b = some i) :
    Contains i.lo i.hi (scale*x*r) (q*y) := by
  unfold iDiv at h
  split at h
  · rename_i hd
    rw [checked_sound h]
    exact rational_positive_div ha hb hd.1 hd.2 (by decide)
  · contradiction

theorem iClamp_sound {a i : I} {x q : Int}
    (ha : Contains a.lo a.hi x q) (hx : 0 ≤ x)
    (h : iClamp a = some i) : Contains i.lo i.hi x q := by
  rw [checked_sound h]; exact nonnegative_clamp ha hx

#print axioms checked_sound
#print axioms iMul_sound
#print axioms iAdd_sound
#print axioms iSub_sound
#print axioms iDiv_sound
#print axioms iClamp_sound
#print axioms nonnegative_clamp
#print axioms offset_term_nonnegative
#print axioms rational_positive_div
#print axioms rational_product
#print axioms rational_add
#print axioms rational_sub
#print axioms positive_quotient
#print axioms outward_rounding
#print axioms corner_enclosure
#print axioms scaled_product
#print axioms add_enclosure
#print axioms sub_enclosure
end Tarskian.Interval
