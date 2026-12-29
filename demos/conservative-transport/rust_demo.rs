use std::{env,fs};
#[link(name="tarskian")] unsafe extern "C" {
    fn tarskian_context_new()->u64;
    fn tarskian_context_drop(c:u64)->u32;
    fn tarskian_alloc(c:u64,n:u64)->u64;
    fn tarskian_free(c:u64,b:u64)->u32;
    fn tarskian_get(c:u64,b:u64,i:u64)->u64;
    fn tarskian_set(c:u64,b:u64,i:u64,v:u64)->u32;
    fn tarskian_submit_transport(c:u64,m:u64,f:u64,o:u64,backend:u32)->u64;
    fn tarskian_wait(c:u64,event:u64)->u32;
}
fn main(){unsafe{
    let args:Vec<_>=env::args().collect();let backend:u32=args[1].parse().unwrap();
    let n=256u64;let steps=32;
    let c=tarskian_context_new();let mut m=tarskian_alloc(c,n);let f=tarskian_alloc(c,n);let mut o=tarskian_alloc(c,n);
    let init:Vec<_>=(0..n).map(|i|((i*13+7)%1000)*1024+i%17).collect();let mut cur=init.clone();
    for i in 0..n {assert_eq!(tarskian_set(c,m,i,cur[i as usize]),0)}
    for _ in 0..steps {
        for i in 0..n {assert_eq!(tarskian_set(c,f,i,cur[i as usize]/4),0)}
        let e=tarskian_submit_transport(c,m,f,o,backend);assert_ne!(e,0);assert_eq!(tarskian_wait(c,e),0);
        cur=(0..n).map(|i|tarskian_get(c,o,i)).collect();
        std::mem::swap(&mut m,&mut o);
        assert_eq!(cur.iter().sum::<u64>(),init.iter().sum::<u64>());
    }
    fs::write(&args[2],cur.iter().map(|v|format!("{v}\n")).collect::<String>()).unwrap();
    for b in [m,f,o]{assert_eq!(tarskian_free(c,b),0)}
    assert_eq!(tarskian_context_drop(c),0);
    println!("Rust: {n} cells, {steps} steps, backend {backend}");
}}
