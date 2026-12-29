"""Exact Fraction oracle against the same C ABI used by foreign clients."""
import ctypes as C, os, random, pathlib, subprocess, tempfile
from fractions import Fraction as F
L=C.CDLL(os.environ["TARSKIAN_LIB"]);U=C.c_uint64;S=C.c_uint32
def bind(name,ty,*args):
    f=getattr(L,"tarskian_"+name);f.restype=ty;f.argtypes=args;return f
new=bind("context_new",U);drop=bind("context_drop",S,U);alloc=bind("alloc",U,U,U)
free=bind("free",S,U,U);put=bind("set",S,U,U,U,U);get=bind("get",U,U,U,U);err=bind("last_error",S)
submit=bind("submit_offset",U,U,U,U,U);wait=bind("wait",S,U,U)
s=1<<32; mask=(1<<64)-1
def encode(x):return x&mask
def decode(x):return x if x<1<<63 else x-(1<<64)
def true(a,b):
    return (a-b)**2*(a*a+a*b+b*b-a*a*b*b)/(2*(1-a*a)*(1-b*b))
rng=random.Random(11)
pairs=[(s//2,s//2,s//2,s//2),(0,0,0,0),(-s//2,-s//2,s//2,s//2),(s-1024,s-1024,-s+1024,-s+1024)]
for _ in range(4096):
    x=rng.randrange(-int(s*.95),int(s*.95));y=rng.randrange(-int(s*.95),int(s*.95))
    w1=rng.randrange(0,1<<15);w2=rng.randrange(0,1<<15)
    pairs.append((x-w1,x+w1,y-w2,y+w2))
# The near-double-focal case can be safely rejected; use a separate buffer
# so it doesn't abort the normal benchmark batch.
near=pairs.pop(3)
n=len(pairs);c=new();a,b,o=(alloc(c,2*n) for _ in range(3))
def store(i,row):
    for k,(buf,v) in enumerate(zip((a,a,b,b),row)):
        assert put(c,buf,2*i+(k%2),encode(v))==0
for i,row in enumerate(pairs):store(i,row)
e=submit(c,a,b,o);assert e and wait(c,e)==0
bounds=[];checks=0;worst=F(0)
for i,(al,ah,bl,bh) in enumerate(pairs):
    lo=F(decode(get(c,o,2*i)),s);hi=F(decode(get(c,o,2*i+1)),s)
    assert err()==0 and 0<=lo<=hi;bounds.extend((lo,hi));worst=max(worst,hi-lo)
    for x in (F(al,s),F(al+ah,2*s),F(ah,s)):
        for y in (F(bl,s),F(bl+bh,2*s),F(bh,s)):
            v=true(x,y);assert lo<=v<=hi,(i,x,y,lo,v,hi);checks+=1
# Compare actual Rust ABI results directly with executable Lean reference.
if os.environ.get("TARSKIAN_LEAN"):
    root=pathlib.Path(__file__).resolve().parents[1]
    with tempfile.NamedTemporaryFile(mode="w") as f:
        for row in pairs:f.write("offset "+" ".join(map(str,row))+"\n")
        f.flush()
        p=subprocess.run([os.environ["TARSKIAN_LEAN"],"--run","Reference.lean",f.name],
            cwd=root/"proof",env={**os.environ,"LEAN_PATH":"."},check=True,capture_output=True,text=True)
    expected=[" ".join(str(int(v*s)) for v in bounds[2*i:2*i+2]) for i in range(n)]
    assert p.stdout.splitlines()==expected,"Lean/Rust endpoint mismatch"
    print(f"Lean executable reference: {n} exact endpoint-pair matches")
# Malformed late input fails atomically.
store(n-1,(s,s,0,0));e=submit(c,a,b,o);assert e and wait(c,e)==1
for i,v in enumerate(bounds):assert F(decode(get(c,o,i)),s)==v
for buf in (a,b,o):assert free(c,buf)==0
a,b,o=(alloc(c,2) for _ in range(3));store(0,near);e=submit(c,a,b,o);assert e
rc=wait(c,e)
if rc==0:
    lo,hi=(F(decode(get(c,o,i)),s) for i in range(2));v=true(F(near[0],s),F(near[2],s));assert lo<=v<=hi
else:assert rc in (1,4)
for buf in (a,b,o):assert free(c,buf)==0
assert drop(c)==0
print(f"Offset interval ABI: {n} intervals, {checks} exact rational probes; late malformed input atomic; near-focal status {rc}; max interval width {float(worst):.8g}")
