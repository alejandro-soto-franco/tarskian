// Independent runtime bridge for the restricted byte-verified native leaves.
// It refuses an unexpected loaded instruction prefix; only the three fixed
// symbols are permitted. A hostile process is not an isolation boundary.
include!(concat!(env!("TARSKIAN_X86_BUILD"), "/bytes.rs"));
#[repr(C)]
#[derive(Clone,Copy,Debug,PartialEq,Eq)]
pub struct Ret { pub value:u64, pub ok:u64 }
#[link(name="tarskian_leaf")]
unsafe extern "C" {
    fn tarskian_leaf_add(a:u64,b:u64)->Ret;
    fn tarskian_leaf_sub(a:u64,b:u64)->Ret;
    fn tarskian_leaf_mul(a:u64,b:u64)->Ret;
}
type Leaf=unsafe extern "C" fn(u64,u64)->Ret;
fn select(op:u32)->Option<(Leaf,&'static [u8])> {
    match op {
        4=>Some((tarskian_leaf_add,&ADD_BYTES)),
        5=>Some((tarskian_leaf_mul,&MUL_BYTES)),
        6=>Some((tarskian_leaf_sub,&SUB_BYTES)),
        _=>None,
    }
}
#[unsafe(no_mangle)]
pub extern "C" fn tarskian_native_apply(op:u32,a:u64,b:u64)->Ret {
    let Some((f,expected))=select(op) else{return Ret{value:0,ok:2}};
    // SAFETY CONTRACT: these are statically generated, linked functions of
    // precisely the manifest's length; the executable verifier additionally
    // checks ELF symbol sizes, loaded bytes, executable nonwritable mapping.
    // Trust loader, process integrity, SysV ABI and valid readable text.
    let actual=unsafe{std::slice::from_raw_parts(f as *const u8,expected.len())};
    if actual!=expected{return Ret{value:0,ok:2}}
    // SAFETY CONTRACT: fixed checked function bytes and SysV scalar ABI.
    unsafe{f(a,b)}
}
