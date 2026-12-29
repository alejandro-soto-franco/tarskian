// Separate process consuming the C ABI, not the Rust library API.
#[link(name = "tarskian")]
unsafe extern "C" {
    fn tarskian_context_new() -> u64;
    fn tarskian_context_drop(c: u64) -> u32;
    fn tarskian_alloc(c: u64, n: u64) -> u64;
    fn tarskian_free(c: u64, b: u64) -> u32;
    fn tarskian_get(c: u64, b: u64, i: u64) -> u64;
    fn tarskian_set(c: u64, b: u64, i: u64, v: u64) -> u32;
    fn tarskian_program_new(c: u64) -> u64;
    fn tarskian_program_push(c: u64, p: u64, op: u32, arg: u64) -> u32;
    fn tarskian_program_seal(c: u64, p: u64) -> u32;
    fn tarskian_program_drop(c: u64, p: u64) -> u32;
    fn tarskian_submit(c: u64, p: u64, a: u64, b: u64, out: u64) -> u64;
    fn tarskian_wait(c: u64, e: u64) -> u32;
}
fn main() {
    unsafe {
        let c = tarskian_context_new();
        let p = tarskian_program_new(c);
        let a = tarskian_alloc(c, 2);
        let b = tarskian_alloc(c, 2);
        let o = tarskian_alloc(c, 2);
        for (op, arg) in [(1, 0), (2, 0), (5, 0), (3, 3), (6, 0)] {
            assert_eq!(tarskian_program_push(c, p, op, arg), 0)
        }
        assert_eq!(tarskian_program_seal(c, p), 0);
        for i in 0..2 {
            assert_eq!(tarskian_set(c, a, i, 7 + i), 0);
            assert_eq!(tarskian_set(c, b, i, 9), 0);
        }
        let e = tarskian_submit(c, p, a, b, o);
        assert_ne!(e, 0);
        assert_eq!(tarskian_wait(c, e), 0);
        assert_eq!(tarskian_get(c, o, 0), 60);
        assert_eq!(tarskian_get(c, o, 1), 69);
        for b in [a, b, o] {
            assert_eq!(tarskian_free(c, b), 0)
        }
        assert_eq!(tarskian_program_drop(c, p), 0);
        assert_eq!(tarskian_context_drop(c), 0);
        println!("Rust C ABI: PASS");
    }
}
