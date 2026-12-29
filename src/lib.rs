//! Tarskian: checked u64 executable subset. All external APIs are scalar;
//! no caller memory is dereferenced. The process-local handle namespace is
//! never reused; this is lifetime authority, not authentication.
use std::{
    cell::Cell,
    collections::BTreeMap,
    panic::{AssertUnwindSafe, catch_unwind},
    sync::{Mutex, OnceLock},
};

pub mod interval;

const MAX_WORDS: usize = 1 << 20;
const MAX_OPS: usize = 1024;
const MAX_TOTAL_WORDS: usize = 1 << 23;
const MAX_OBJECTS: usize = 4096;
#[repr(u32)]
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Error {
    Ok = 0,
    Invalid = 1,
    Busy = 2,
    Bounds = 3,
    Overflow = 4,
    BadProgram = 5,
    Exhausted = 6,
    Internal = 7,
    Unsupported = 8,
}
type Result<T> = std::result::Result<T, Error>;
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Op {
    A,
    B,
    Lit(u64),
    Add,
    Mul,
    Sub,
}
impl Op {
    fn decode(code: u32, arg: u64) -> Result<Self> {
        if code != 3 && arg != 0 {
            return Err(Error::BadProgram);
        }
        Ok(match code {
            1 => Self::A,
            2 => Self::B,
            3 => Self::Lit(arg),
            4 => Self::Add,
            5 => Self::Mul,
            6 => Self::Sub,
            _ => return Err(Error::BadProgram),
        })
    }
}
// Default is the original checked Rust implementation. Optional native
// leaf path uses byte-verified code and compares against the checked Rust
// arithmetic before allowing the transaction to advance.
fn checked_binary(op: Op, x: u64, y: u64) -> Result<u64> {
    let expected = match op {
        Op::Add => x.checked_add(y),
        Op::Mul => x.checked_mul(y),
        Op::Sub => x.checked_sub(y),
        _ => return Err(Error::BadProgram),
    };
    #[cfg(feature = "native-x86")]
    {
        #[repr(C)]
        struct Ret {
            value: u64,
            ok: u64,
        }
        unsafe extern "C" {
            fn tarskian_native_apply(op: u32, a: u64, b: u64) -> Ret;
        }
        let opcode = match op {
            Op::Add => 4,
            Op::Mul => 5,
            Op::Sub => 6,
            _ => return Err(Error::BadProgram),
        };
        // SAFETY: fixed scalar SysV ABI, adapter checks loaded native leaf
        // byte sequence before its call. The adapter/loader remain trusted.
        let obs = unsafe { tarskian_native_apply(opcode, x, y) };
        match expected {
            Some(v) if obs.ok == 1 && obs.value == v => {}
            None if obs.ok == 0 && obs.value == 0 => {}
            _ => return Err(Error::Internal),
        }
    }
    expected.ok_or(Error::Overflow)
}
#[derive(Clone, Debug)]
pub struct Program {
    code: Vec<Op>,
}
impl Program {
    pub fn checked(code: Vec<Op>) -> Result<Self> {
        if code.len() > MAX_OPS {
            return Err(Error::Bounds);
        }
        let mut depth = 0usize;
        for op in &code {
            match op {
                Op::A | Op::B | Op::Lit(_) => depth += 1,
                _ => {
                    if depth < 2 {
                        return Err(Error::BadProgram);
                    }
                    depth -= 1;
                }
            }
        }
        if depth != 1 {
            return Err(Error::BadProgram);
        }
        Ok(Self { code })
    }
    pub fn eval(&self, a: u64, b: u64) -> Result<u64> {
        let mut stack = [0u64; MAX_OPS];
        let mut n = 0usize;
        for op in &self.code {
            match op {
                Op::A | Op::B | Op::Lit(_) => {
                    stack[n] = match op {
                        Op::A => a,
                        Op::B => b,
                        Op::Lit(v) => *v,
                        _ => unreachable!(),
                    };
                    n += 1;
                }
                _ => {
                    let y = stack[n - 1];
                    let x = stack[n - 2];
                    n -= 1;
                    stack[n - 1] = checked_binary(*op, x, y)?;
                }
            }
        }
        Ok(stack[0])
    }
}
#[derive(Debug)]
struct Buffer {
    ctx: u64,
    data: Vec<u64>,
}
#[derive(Debug)]
struct Builder {
    ctx: u64,
    code: Vec<Op>,
    sealed: Option<Program>,
}
#[derive(Debug)]
struct Job {
    ctx: u64,
    a: u64,
    b: u64,
    out: u64,
    program: Option<Program>,
    gpu: bool,
    transport: bool,
}
impl Job {
    fn touches(&self, x: u64) -> bool {
        self.a == x || self.b == x || self.out == x
    }
    fn conflicts(&self, k: &Self) -> bool {
        self.touches(k.out) || k.touches(self.out)
    }
}
#[derive(Debug)]
struct Runtime {
    next: u64,
    contexts: BTreeMap<u64, ()>,
    buffers: BTreeMap<u64, Buffer>,
    programs: BTreeMap<u64, Builder>,
    jobs: BTreeMap<u64, Job>,
    total_words: usize,
}
impl Default for Runtime {
    fn default() -> Self {
        Self {
            next: 1,
            contexts: BTreeMap::new(),
            buffers: BTreeMap::new(),
            programs: BTreeMap::new(),
            jobs: BTreeMap::new(),
            total_words: 0,
        }
    }
}
impl Runtime {
    fn fresh(&mut self) -> Result<u64> {
        if self.contexts.len() + self.buffers.len() + self.programs.len() + self.jobs.len()
            >= MAX_OBJECTS
        {
            return Err(Error::Exhausted);
        }
        let id = self.next;
        self.next = self.next.checked_add(1).ok_or(Error::Exhausted)?;
        Ok(id)
    }
    fn context(&self, c: u64) -> Result<()> {
        self.contexts.get(&c).map(|_| ()).ok_or(Error::Invalid)
    }
    fn new_context(&mut self) -> Result<u64> {
        let c = self.fresh()?;
        self.contexts.insert(c, ());
        Ok(c)
    }
    fn drop_context(&mut self, c: u64) -> Result<()> {
        self.context(c)?;
        if self.buffers.values().any(|b| b.ctx == c)
            || self.programs.values().any(|p| p.ctx == c)
            || self.jobs.values().any(|j| j.ctx == c)
        {
            return Err(Error::Busy);
        }
        self.contexts.remove(&c);
        Ok(())
    }
    fn buffer(&self, c: u64, id: u64) -> Result<&Buffer> {
        self.buffers
            .get(&id)
            .filter(|b| b.ctx == c)
            .ok_or(Error::Invalid)
    }
    fn buffer_mut(&mut self, c: u64, id: u64) -> Result<&mut Buffer> {
        self.buffers
            .get_mut(&id)
            .filter(|b| b.ctx == c)
            .ok_or(Error::Invalid)
    }
    fn builder(&mut self, c: u64, p: u64) -> Result<&mut Builder> {
        self.programs
            .get_mut(&p)
            .filter(|p| p.ctx == c)
            .ok_or(Error::Invalid)
    }
    fn alloc(&mut self, c: u64, n: u64) -> Result<u64> {
        self.context(c)?;
        let n = usize::try_from(n).map_err(|_| Error::Bounds)?;
        if n > MAX_WORDS || self.total_words + n > MAX_TOTAL_WORDS {
            return Err(Error::Bounds);
        }
        let id = self.fresh()?;
        let mut data = Vec::new();
        data.try_reserve_exact(n).map_err(|_| Error::Exhausted)?;
        data.resize(n, 0);
        self.buffers.insert(id, Buffer { ctx: c, data });
        self.total_words += n;
        Ok(id)
    }
    fn free(&mut self, c: u64, b: u64) -> Result<()> {
        let n = self.buffer(c, b)?.data.len();
        if self.jobs.values().any(|j| j.touches(b)) {
            return Err(Error::Busy);
        }
        self.buffers.remove(&b);
        self.total_words -= n;
        Ok(())
    }
    fn get(&self, c: u64, b: u64, i: u64) -> Result<u64> {
        let b0 = self.buffer(c, b)?;
        if self.jobs.values().any(|j| j.out == b) {
            return Err(Error::Busy);
        }
        let i = usize::try_from(i).map_err(|_| Error::Bounds)?;
        b0.data.get(i).copied().ok_or(Error::Bounds)
    }
    fn set(&mut self, c: u64, b: u64, i: u64, v: u64) -> Result<()> {
        self.buffer(c, b)?;
        if self.jobs.values().any(|j| j.touches(b)) {
            return Err(Error::Busy);
        }
        let i = usize::try_from(i).map_err(|_| Error::Bounds)?;
        *self
            .buffer_mut(c, b)?
            .data
            .get_mut(i)
            .ok_or(Error::Bounds)? = v;
        Ok(())
    }
    fn new_program(&mut self, c: u64) -> Result<u64> {
        self.context(c)?;
        let p = self.fresh()?;
        self.programs.insert(
            p,
            Builder {
                ctx: c,
                code: Vec::new(),
                sealed: None,
            },
        );
        Ok(p)
    }
    fn push(&mut self, c: u64, p: u64, op: Op) -> Result<()> {
        let p = self.builder(c, p)?;
        if p.sealed.is_some() {
            return Err(Error::BadProgram);
        }
        if p.code.len() >= MAX_OPS {
            return Err(Error::Bounds);
        }
        p.code.try_reserve(1).map_err(|_| Error::Exhausted)?;
        p.code.push(op);
        Ok(())
    }
    fn seal(&mut self, c: u64, p: u64) -> Result<()> {
        let p = self.builder(c, p)?;
        if p.sealed.is_some() {
            return Err(Error::BadProgram);
        }
        p.sealed = Some(Program::checked(p.code.clone())?);
        Ok(())
    }
    fn drop_program(&mut self, c: u64, p: u64) -> Result<()> {
        self.builder(c, p)?;
        self.programs.remove(&p);
        Ok(())
    }
    fn submit(&mut self, c: u64, p: u64, a: u64, b: u64, out: u64) -> Result<u64> {
        self.context(c)?;
        let program = self
            .builder(c, p)?
            .sealed
            .clone()
            .ok_or(Error::BadProgram)?;
        let n = self.buffer(c, a)?.data.len();
        if self.buffer(c, b)?.data.len() != n || self.buffer(c, out)?.data.len() != n {
            return Err(Error::Bounds);
        }
        if out == a || out == b {
            return Err(Error::Invalid);
        }
        let j = Job {
            ctx: c,
            a,
            b,
            out,
            program: Some(program),
            gpu: false,
            transport: false,
        };
        if self.jobs.values().any(|k| j.conflicts(k)) {
            return Err(Error::Busy);
        }
        let id = self.fresh()?;
        self.jobs.insert(id, j);
        Ok(id)
    }
    fn submit_offset(&mut self, c: u64, a: u64, b: u64, out: u64) -> Result<u64> {
        self.context(c)?;
        let n = self.buffer(c, a)?.data.len();
        if n % 2 != 0 || self.buffer(c, b)?.data.len() != n || self.buffer(c, out)?.data.len() != n
        {
            return Err(Error::Bounds);
        }
        if out == a || out == b {
            return Err(Error::Invalid);
        }
        let j = Job {
            ctx: c,
            a,
            b,
            out,
            program: None,
            gpu: false,
            transport: false,
        };
        if self.jobs.values().any(|k| j.conflicts(k)) {
            return Err(Error::Busy);
        }
        let id = self.fresh()?;
        self.jobs.insert(id, j);
        Ok(id)
    }
    fn submit_transport(&mut self, c: u64, a: u64, b: u64, out: u64, gpu: bool) -> Result<u64> {
        if gpu && !cfg!(feature = "experimental-gpu") {
            return Err(Error::Unsupported);
        }
        self.context(c)?;
        let n = self.buffer(c, a)?.data.len();
        if self.buffer(c, b)?.data.len() != n || self.buffer(c, out)?.data.len() != n {
            return Err(Error::Bounds);
        }
        if out == a || out == b {
            return Err(Error::Invalid);
        }
        let j = Job {
            ctx: c,
            a,
            b,
            out,
            program: None,
            gpu,
            transport: true,
        };
        if self.jobs.values().any(|k| j.conflicts(k)) {
            return Err(Error::Busy);
        }
        let id = self.fresh()?;
        self.jobs.insert(id, j);
        Ok(id)
    }
    fn job(&self, c: u64, id: u64) -> Result<&Job> {
        self.jobs
            .get(&id)
            .filter(|j| j.ctx == c)
            .ok_or(Error::Invalid)
    }
    fn cancel(&mut self, c: u64, id: u64) -> Result<()> {
        self.job(c, id)?;
        self.jobs.remove(&id);
        Ok(())
    }
    fn wait(&mut self, c: u64, id: u64) -> Result<()> {
        self.job(c, id)?;
        // An event is consumed on success OR arithmetic failure. No output
        // is committed until every lane has succeeded. The mutex linearizes
        // submissions, accesses, cancellation, and completion.
        let j = self.jobs.remove(&id).ok_or(Error::Internal)?;
        let a = &self.buffer(c, j.a)?.data;
        let b = &self.buffer(c, j.b)?.data;
        let mut staged = Vec::new();
        staged
            .try_reserve_exact(a.len())
            .map_err(|_| Error::Exhausted)?;
        if j.transport {
            staged = transport_step(a, b, j.gpu)?;
        } else if let Some(program) = &j.program {
            for (&x, &y) in a.iter().zip(b) {
                staged.push(program.eval(x, y)?);
            }
        } else {
            for (x, y) in a.chunks_exact(2).zip(b.chunks_exact(2)) {
                let x = interval::Interval::new(x[0] as i64, x[1] as i64)?;
                let y = interval::Interval::new(y[0] as i64, y[1] as i64)?;
                let (lo, hi) = interval::offset_excess(x, y)?.endpoints();
                staged.extend([lo as u64, hi as u64]);
            }
        }
        if j.gpu && !j.transport {
            #[cfg(feature = "experimental-gpu")]
            gpu_replay(j.program.as_ref().ok_or(Error::Internal)?, a, b, &staged)?;
            #[cfg(not(feature = "experimental-gpu"))]
            return Err(Error::Unsupported);
        }
        self.buffer_mut(c, j.out)?.data = staged;
        Ok(())
    }
}
// Periodic finite-volume transport of exact nonnegative mass quanta.
// Single event, two pointwise operations, one atomic publication. Global
// mass fitting u64 guarantees every valid cell result fits too (Lean
// Transport.admitted_machine_refinement). Actual code also checks the sum.
fn transport_step(mass: &[u64], outgoing: &[u64], gpu: bool) -> Result<Vec<u64>> {
    if mass.len() != outgoing.len() {
        return Err(Error::Bounds);
    }
    let total = mass
        .iter()
        .try_fold(0u64, |x, y| x.checked_add(*y).ok_or(Error::Overflow))?;
    let mut retained = Vec::new();
    retained
        .try_reserve_exact(mass.len())
        .map_err(|_| Error::Exhausted)?;
    let mut incoming = Vec::new();
    incoming
        .try_reserve_exact(mass.len())
        .map_err(|_| Error::Exhausted)?;
    let mut next = Vec::new();
    next.try_reserve_exact(mass.len())
        .map_err(|_| Error::Exhausted)?;
    for (&m, &f) in mass.iter().zip(outgoing) {
        if f > m {
            return Err(Error::Invalid);
        }
        retained.push(checked_binary(Op::Sub, m, f)?);
    }
    if let Some(&last) = outgoing.last() {
        incoming.push(last);
        incoming.extend_from_slice(&outgoing[..outgoing.len() - 1]);
    }
    for (&m, &f) in retained.iter().zip(&incoming) {
        next.push(checked_binary(Op::Add, m, f)?);
    }
    if next
        .iter()
        .try_fold(0u64, |x, y| x.checked_add(*y).ok_or(Error::Overflow))?
        != total
    {
        return Err(Error::Internal);
    }
    if gpu {
        #[cfg(feature = "experimental-gpu")]
        {
            let sub = Program::checked(vec![Op::A, Op::B, Op::Sub])?;
            let add = Program::checked(vec![Op::A, Op::B, Op::Add])?;
            gpu_replay(&sub, mass, outgoing, &retained)?;
            gpu_replay(&add, &retained, &incoming, &next)?;
        }
        #[cfg(not(feature = "experimental-gpu"))]
        return Err(Error::Unsupported);
    }
    Ok(next)
}

#[cfg(feature = "experimental-gpu")]
fn gpu_replay(p: &Program, a: &[u64], b: &[u64], expected: &[u64]) -> Result<()> {
    unsafe extern "C" {
        fn tarskian_gpu_run(
            a: *const u64,
            b: *const u64,
            out: *mut u64,
            n: usize,
            op: *const u32,
            arg: *const u64,
            count: u32,
        ) -> i32;
    }
    let mut codes = Vec::new();
    let mut args = Vec::new();
    for o in &p.code {
        let (c, v) = match o {
            Op::A => (1, 0),
            Op::B => (2, 0),
            Op::Lit(v) => (3, *v),
            Op::Add => (4, 0),
            Op::Mul => (5, 0),
            Op::Sub => (6, 0),
        };
        codes.push(c);
        args.push(v);
    }
    let mut observed = Vec::new();
    observed
        .try_reserve_exact(a.len())
        .map_err(|_| Error::Exhausted)?;
    observed.resize(a.len(), 0);
    // SAFETY CONTRACT: all pointers refer to live distinct sized Rust
    // allocations except a,b may be identical read-only buffers; CUDA
    // adapter is trusted native code and must not retain pointers.
    let rc = unsafe {
        tarskian_gpu_run(
            a.as_ptr(),
            b.as_ptr(),
            observed.as_mut_ptr(),
            a.len(),
            codes.as_ptr(),
            args.as_ptr(),
            codes.len() as u32,
        )
    };
    if rc != 0 || observed != expected {
        return Err(Error::Internal);
    }
    Ok(())
}

static RUNTIME: OnceLock<Mutex<Runtime>> = OnceLock::new();
thread_local! {static LAST:Cell<Error>=const{Cell::new(Error::Ok)};}
fn ffi(f: impl FnOnce(&mut Runtime) -> Result<u64>) -> u64 {
    let result = catch_unwind(AssertUnwindSafe(|| {
        let mut r = RUNTIME
            .get_or_init(|| Mutex::new(Runtime::default()))
            .lock()
            .map_err(|_| Error::Internal)?;
        f(&mut r)
    }))
    .unwrap_or(Err(Error::Internal));
    match result {
        Ok(v) => {
            LAST.set(Error::Ok);
            v
        }
        Err(e) => {
            LAST.set(e);
            0
        }
    }
}
fn status(f: impl FnOnce(&mut Runtime) -> Result<()>) -> u32 {
    ffi(|r| f(r).map(|_| 1));
    LAST.get() as u32
}

#[unsafe(no_mangle)]
pub extern "C" fn tarskian_backend_flags() -> u32 {
    u32::from(cfg!(feature = "native-x86")) | (u32::from(cfg!(feature = "experimental-gpu")) << 1)
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_abi_version() -> u32 {
    1
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_last_error() -> u32 {
    LAST.get() as u32
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_context_new() -> u64 {
    ffi(Runtime::new_context)
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_context_drop(c: u64) -> u32 {
    status(|r| r.drop_context(c))
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_alloc(c: u64, n: u64) -> u64 {
    ffi(|r| r.alloc(c, n))
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_free(c: u64, b: u64) -> u32 {
    status(|r| r.free(c, b))
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_get(c: u64, b: u64, i: u64) -> u64 {
    ffi(|r| r.get(c, b, i))
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_set(c: u64, b: u64, i: u64, v: u64) -> u32 {
    status(|r| r.set(c, b, i, v))
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_program_new(c: u64) -> u64 {
    ffi(|r| r.new_program(c))
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_program_push(c: u64, p: u64, code: u32, arg: u64) -> u32 {
    status(|r| r.push(c, p, Op::decode(code, arg)?))
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_program_seal(c: u64, p: u64) -> u32 {
    status(|r| r.seal(c, p))
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_program_drop(c: u64, p: u64) -> u32 {
    status(|r| r.drop_program(c, p))
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_submit(c: u64, p: u64, a: u64, b: u64, out: u64) -> u64 {
    ffi(|r| r.submit(c, p, a, b, out))
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_submit_offset(c: u64, a: u64, b: u64, out: u64) -> u64 {
    ffi(|r| r.submit_offset(c, a, b, out))
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_submit_transport(
    c: u64,
    mass: u64,
    outgoing: u64,
    out: u64,
    backend: u32,
) -> u64 {
    ffi(|r| match backend {
        0 => r.submit_transport(c, mass, outgoing, out, false),
        1 => r.submit_transport(c, mass, outgoing, out, true),
        _ => Err(Error::Unsupported),
    })
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_submit_gpu_checked(c: u64, p: u64, a: u64, b: u64, out: u64) -> u64 {
    #[cfg(feature = "experimental-gpu")]
    {
        ffi(|r| {
            let id = r.submit(c, p, a, b, out)?;
            r.jobs.get_mut(&id).ok_or(Error::Internal)?.gpu = true;
            Ok(id)
        })
    }
    #[cfg(not(feature = "experimental-gpu"))]
    {
        let _ = (c, p, a, b, out);
        ffi(|_| Err(Error::Unsupported))
    }
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_wait(c: u64, e: u64) -> u32 {
    status(|r| r.wait(c, e))
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_cancel(c: u64, e: u64) -> u32 {
    status(|r| r.cancel(c, e))
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn arithmetic() {
        let p = Program::checked(vec![Op::A, Op::B, Op::Mul, Op::Lit(3), Op::Sub]).unwrap();
        assert_eq!(p.eval(7, 9), Ok(60));
        assert_eq!(p.eval(1, 2), Err(Error::Overflow));
        assert_eq!(p.eval(u64::MAX, 2), Err(Error::Overflow));
        assert_eq!(
            Program::checked(vec![Op::Add]).unwrap_err(),
            Error::BadProgram
        );
        assert_eq!(
            Program::checked(vec![Op::A, Op::B]).unwrap_err(),
            Error::BadProgram
        );
    }
    #[test]
    fn lifecycle() {
        let mut r = Runtime::default();
        let c = r.new_context().unwrap();
        let d = r.new_context().unwrap();
        let a = r.alloc(c, 2).unwrap();
        let b = r.alloc(c, 2).unwrap();
        let o = r.alloc(c, 2).unwrap();
        let q = r.alloc(c, 2).unwrap();
        let p = r.new_program(c).unwrap();
        r.push(c, p, Op::A).unwrap();
        r.push(c, p, Op::B).unwrap();
        r.push(c, p, Op::Add).unwrap();
        r.seal(c, p).unwrap();
        r.set(c, a, 0, 2).unwrap();
        r.set(c, b, 0, 9).unwrap();
        r.set(c, a, 1, u64::MAX).unwrap();
        r.set(c, b, 1, 1).unwrap();
        r.set(c, o, 0, 77).unwrap();
        assert_eq!(r.get(d, a, 0), Err(Error::Invalid));
        let j = r.submit(c, p, a, b, o).unwrap();
        let k = r.submit(c, p, a, b, q).unwrap();
        assert_eq!(r.get(c, o, 0), Err(Error::Busy));
        assert_eq!(r.free(c, a), Err(Error::Busy));
        assert_eq!(r.set(c, a, 0, 0), Err(Error::Busy));
        assert_eq!(r.submit(c, p, a, o, q), Err(Error::Busy));
        assert_eq!(r.wait(d, j), Err(Error::Invalid));
        assert_eq!(r.get(c, a, 0), Ok(2));
        assert_eq!(r.wait(c, j), Err(Error::Overflow));
        assert_eq!(r.get(c, o, 0), Ok(77));
        assert_eq!(r.wait(c, j), Err(Error::Invalid));
        assert_eq!(r.set(c, a, 1, 3), Err(Error::Busy));
        r.cancel(c, k).unwrap();
        r.set(c, a, 1, 3).unwrap();
        let j = r.submit(c, p, a, b, o).unwrap();
        r.drop_program(c, p).unwrap();
        r.wait(c, j).unwrap();
        assert_eq!(r.get(c, o, 0), Ok(11));
        assert_eq!(r.get(c, o, 1), Ok(4));
        r.free(c, a).unwrap();
        assert_eq!(r.free(c, a), Err(Error::Invalid));
        let a2 = r.alloc(c, 2).unwrap();
        assert_ne!(a, a2);
        assert_eq!(r.drop_context(c), Err(Error::Busy));
        for x in [a2, b, o, q] {
            r.free(c, x).unwrap()
        }
        r.drop_context(c).unwrap();
        assert_eq!(r.alloc(c, 1), Err(Error::Invalid));
    }
    #[test]
    fn exhaustion() {
        let mut r = Runtime {
            next: u64::MAX,
            ..Default::default()
        };
        assert_eq!(r.new_context(), Err(Error::Exhausted));
    }
    #[test]
    fn competing_foreign_threads() {
        use std::sync::{Arc, Barrier};
        let c = tarskian_context_new();
        let p = tarskian_program_new(c);
        for op in [1, 2, 4] {
            assert_eq!(tarskian_program_push(c, p, op, 0), 0);
        }
        assert_eq!(tarskian_program_seal(c, p), 0);
        let a = tarskian_alloc(c, 1);
        let b = tarskian_alloc(c, 1);
        let o = tarskian_alloc(c, 1);
        let gate = Arc::new(Barrier::new(8));
        let threads: Vec<_> = (0..8)
            .map(|_| {
                let gate = gate.clone();
                std::thread::spawn(move || {
                    gate.wait();
                    let e = tarskian_submit(c, p, a, b, o);
                    (e, tarskian_last_error())
                })
            })
            .collect();
        let outcomes: Vec<_> = threads.into_iter().map(|t| t.join().unwrap()).collect();
        assert_eq!(
            outcomes
                .iter()
                .filter(|(e, rc)| *e != 0 && *rc == 0)
                .count(),
            1
        );
        assert_eq!(
            outcomes
                .iter()
                .filter(|(e, rc)| *e == 0 && *rc == 2)
                .count(),
            7
        );
        let e = outcomes.iter().find(|(e, _)| *e != 0).unwrap().0;
        assert_eq!(tarskian_cancel(c, e), 0);
        for x in [a, b, o] {
            assert_eq!(tarskian_free(c, x), 0);
        }
        assert_eq!(tarskian_program_drop(c, p), 0);
        assert_eq!(tarskian_context_drop(c), 0);
    }
    #[test]
    fn differential() {
        let mut state = 1u64;
        for _ in 0..10000 {
            state = state.wrapping_mul(6364136223846793005).wrapping_add(1);
            let a = state;
            state = state.wrapping_mul(6364136223846793005).wrapping_add(1);
            let b = state;
            for op in [Op::Add, Op::Mul, Op::Sub] {
                let p = Program::checked(vec![Op::A, Op::B, op]).unwrap();
                let exact = match op {
                    Op::Add => Some(a as u128 + b as u128),
                    Op::Mul => Some(a as u128 * b as u128),
                    _ => (a as u128).checked_sub(b as u128),
                };
                assert_eq!(
                    p.eval(a, b),
                    exact
                        .and_then(|x| u64::try_from(x).ok())
                        .ok_or(Error::Overflow)
                );
            }
        }
    }
}
