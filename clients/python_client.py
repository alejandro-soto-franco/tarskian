import ctypes as C, os, random, sys
L=C.CDLL(os.environ["TARSKIAN_LIB"])
U=C.c_uint64; S=C.c_uint32
def bind(name,ty,*args):
    f=getattr(L,"tarskian_"+name);f.restype=ty;f.argtypes=args;return f
new=bind("context_new",U);drop=bind("context_drop",S,U)
alloc=bind("alloc",U,U,U);free=bind("free",S,U,U)
get=bind("get",U,U,U,U);put=bind("set",S,U,U,U,U)
err=bind("last_error",S)
pnew=bind("program_new",U,U);push=bind("program_push",S,U,U,S,U)
seal=bind("program_seal",S,U,U);pdrop=bind("program_drop",S,U,U)
submit=bind("submit",U,U,U,U,U,U);gpu=bind("submit_gpu_checked",U,U,U,U,U,U)
wait=bind("wait",S,U,U);cancel=bind("cancel",S,U,U)
N=4099
c=new();d=new();p=pnew(c);a,b,o,q=(alloc(c,N) for _ in range(4))
assert all((c,d,p,a,b,o,q))
for op,arg in ((1,0),(2,0),(5,0),(3,3),(6,0)):assert push(c,p,op,arg)==0
assert seal(c,p)==0
assert push(c,p,1,0)==5
rng=random.Random(774)
pairs=[(rng.randrange(3,2**31),rng.randrange(1,2**31)) for _ in range(N)]
for i,(x,y) in enumerate(pairs):assert put(c,a,i,x)==put(c,b,i,y)==0
assert get(d,a,0)==0 and err()==1
assert get(c,a,N)==0 and err()==3
assert submit(c,p,a,b,a)==0 and err()==1
e=submit(c,p,a,b,o);f=submit(c,p,a,b,q);assert e and f
assert free(c,a)==2 and put(c,a,0,0)==2 and get(c,o,0)==0 and err()==2
assert submit(c,p,o,b,q)==0 and err()==2
assert cancel(c,f)==0 and cancel(c,f)==1
assert wait(d,e)==1 and wait(c,e)==0 and wait(c,e)==1
for i,(x,y) in enumerate(pairs):assert get(c,o,i)==x*y-3 and err()==0
if '--gpu' in sys.argv:
    e=gpu(c,p,a,b,q);assert e and err()==0
    assert wait(c,e)==0
    for i,(x,y) in enumerate(pairs):assert get(c,q,i)==x*y-3 and err()==0
    print(f"GPU replay: {N} exact u64 lanes")
else:
    assert gpu(c,p,a,b,q)==0 and err()==8
# Invalidate a late lane, which must not change ANY prior output.
assert put(c,a,N-1,0)==0
e=submit(c,p,a,b,o);assert e and wait(c,e)==4
for i,(x,y) in enumerate(pairs):assert get(c,o,i)==x*y-3 and err()==0
assert drop(c)==2
for x in (a,b,o,q):assert free(c,x)==0
assert free(c,a)==1
z=alloc(c,1);assert z not in (a,b,o,q);assert free(c,z)==0
assert pdrop(c,p)==drop(c)==drop(d)==0
print(f"Python C ABI: {N} exact results + {N} unchanged on rejected transaction")
