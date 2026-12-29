import ctypes as C, os, random, pathlib, subprocess, tempfile
U=C.c_uint64; S=C.c_uint32;L=C.CDLL(os.environ["TARSKIAN_LIB"])
def bind(name,ty,*args):
    f=getattr(L,"tarskian_"+name);f.restype=ty;f.argtypes=args;return f
new=bind("context_new",U);drop=bind("context_drop",S,U);alloc=bind("alloc",U,U,U)
free=bind("free",S,U,U);put=bind("set",S,U,U,U,U);get=bind("get",U,U,U,U)
pnew=bind("program_new",U,U);push=bind("program_push",S,U,U,S,U);seal=bind("program_seal",S,U,U);pdrop=bind("program_drop",S,U,U)
submit=bind("submit",U,U,U,U,U,U);wait=bind("wait",S,U,U)
rng=random.Random(8713);mask=(1<<64)-1
c=new();a,b,o=(alloc(c,1) for _ in range(3));cases=[];actual=[]
def expression(depth):
    if not depth or rng.random()<.45:return [rng.choice(["a","b",str(rng.randrange(2**16)),str(mask)])]
    return expression(depth-1)+expression(depth-1)+[rng.choice(["+","-","*"])]
for i in range(2500):
    x,y=(rng.randrange(1<<64) if i%3==0 else rng.randrange(1<<16) for _ in range(2))
    code=expression(4)
    if i%10==0:code+=["a"] # malformed final stack
    if i%11==0:code=["+"]+code # malformed prefix
    cases.append("ir "+str(x)+" "+str(y)+" "+" ".join(code))
    p=pnew(c)
    for op in code:assert push(c,p,*({"a":(1,0),"b":(2,0),"+":(4,0),"*":(5,0),"-":(6,0)}.get(op,(3,int(op) if op.isdecimal() else 0))))==0
    if seal(c,p)!=0:actual.append("reject")
    else:
        assert put(c,a,0,x)==put(c,b,0,y)==0
        e=submit(c,p,a,b,o);assert e
        rc=wait(c,e)
        actual.append(str(get(c,o,0)) if rc==0 else "reject")
    assert pdrop(c,p)==0
for x in (a,b,o):assert free(c,x)==0
assert drop(c)==0
root=pathlib.Path(__file__).resolve().parents[1]
with tempfile.NamedTemporaryFile(mode="w") as f:
    f.write("\n".join(cases)+"\n");f.flush()
    p=subprocess.run([os.environ["TARSKIAN_LEAN"],"--run","Reference.lean",f.name],cwd=root/"proof",
        env={**os.environ,"LEAN_PATH":"."},check=True,capture_output=True,text=True)
assert p.stdout.splitlines()==actual
print(f"Lean IR/Rust ABI: {len(cases)} exact result/rejection matches")
