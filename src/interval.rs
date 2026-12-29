//! Q32.32 outward-rounded intervals. Endpoints are signed i64 numerators;
//! i128 intermediates are exact; overflow/domain failures are explicit.
//! This is a restricted rational numerical backend, not an IEEE754 proof.
use crate::{Error, Result};
pub const SCALE: i128 = 1i128 << 32;
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Interval {
    lo: i64,
    hi: i64,
}
fn narrow(x: i128) -> Result<i64> {
    i64::try_from(x).map_err(|_| Error::Overflow)
}
fn ceil(n: i128, d: i128) -> i128 {
    n.div_euclid(d) + i128::from(n.rem_euclid(d) != 0)
}
impl Interval {
    pub fn new(lo: i64, hi: i64) -> Result<Self> {
        if lo > hi {
            Err(Error::Invalid)
        } else {
            Ok(Self { lo, hi })
        }
    }
    pub fn endpoints(self) -> (i64, i64) {
        (self.lo, self.hi)
    }
    pub fn point(x: i64) -> Self {
        Self { lo: x, hi: x }
    }
    fn from128(lo: i128, hi: i128) -> Result<Self> {
        Self::new(narrow(lo)?, narrow(hi)?)
    }
    pub fn add(self, b: Self) -> Result<Self> {
        Self::from128(
            self.lo as i128 + b.lo as i128,
            self.hi as i128 + b.hi as i128,
        )
    }
    pub fn sub(self, b: Self) -> Result<Self> {
        Self::from128(
            self.lo as i128 - b.hi as i128,
            self.hi as i128 - b.lo as i128,
        )
    }
    pub fn mul(self, b: Self) -> Result<Self> {
        let corners = [
            self.lo as i128 * b.lo as i128,
            self.lo as i128 * b.hi as i128,
            self.hi as i128 * b.lo as i128,
            self.hi as i128 * b.hi as i128,
        ];
        Self::from128(
            corners.iter().min().unwrap().div_euclid(SCALE),
            ceil(*corners.iter().max().unwrap(), SCALE),
        )
    }
    pub fn square(self) -> Result<Self> {
        self.mul(self)?.nonnegative()
    }
    // For a known nonnegative numerator and strictly positive denominator.
    pub fn positive_div(self, b: Self) -> Result<Self> {
        if self.lo < 0 || b.lo <= 0 {
            return Err(Error::Invalid);
        }
        Self::from128(
            (self.lo as i128 * SCALE).div_euclid(b.hi as i128),
            ceil(self.hi as i128 * SCALE, b.lo as i128),
        )
    }
    fn nonnegative(self) -> Result<Self> {
        Self::new(self.lo.max(0), self.hi)
    }
}
/// Normalized finite-offset curvature excess, a=delta*k1,b=delta*k2.
/// E=(a-b)^2(a²+ab+b²-a²b²)/(2(1-a²)(1-b²)).
/// Domain: both entire input intervals strictly within (-1,1).
/// Nonnegative clamp uses a²+b²>=2|ab| and |ab|<1.
/// Reject rather than guess if outward rounding cannot certify denominator.
pub fn offset_excess(a: Interval, b: Interval) -> Result<Interval> {
    let s = SCALE as i64;
    if a.lo <= -s || a.hi >= s || b.lo <= -s || b.hi >= s {
        return Err(Error::Invalid);
    }
    let a2 = a.square()?;
    let b2 = b.square()?;
    let term = a2
        .add(a.mul(b)?)?
        .add(b2)?
        .sub(a2.mul(b2)?)?
        .nonnegative()?;
    let num = a.sub(b)?.square()?.mul(term)?;
    let one = Interval::point(s);
    let den = one
        .sub(a2)?
        .mul(one.sub(b2)?)?
        .mul(Interval::point(2 * s))?;
    num.positive_div(den)
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn domain() {
        let s = SCALE as i64;
        assert_eq!(
            offset_excess(Interval::point(s), Interval::point(0)),
            Err(Error::Invalid)
        );
        assert_eq!(
            offset_excess(Interval::point(s / 2), Interval::point(s / 2))
                .unwrap()
                .endpoints(),
            (0, 0)
        );
        assert_eq!(
            offset_excess(Interval::point(s - 1), Interval::point(-s + 1)),
            Err(Error::Invalid)
        );
        assert!(Interval::point(i64::MAX).add(Interval::point(1)).is_err());
        assert!(
            Interval::point(i64::MAX)
                .mul(Interval::point(i64::MAX))
                .is_err()
        );
    }
}
