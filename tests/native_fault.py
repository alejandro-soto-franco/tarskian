"""Run in a fresh process loading a deliberately mutated but nonexecuted leaf.
The verified bridge must reject its bytes, not run the wrong arithmetic."""
import ctypes as C,os
L=C.CDLL(os.environ["TARSKIAN_LIB"]);U=C.c_uint64;S=C.c_uint32
def bind(name,ty,*args):
    f=getattr(L,"tarskian_"+name);f.restype=ty;f.argtypes=args;return f
new=bind("context_new",U);drop=bind("context_drop",S,U);alloc=bind("alloc",U,U,U)
free=bind("free",S,U,U);put=bind("set",S,U,U,U,U);get=bind("get",U,U,U,U)
pnew=bind("program_new",U,U);push=bind("program_push",S,U,U,S,U);seal=bind("program_seal",S,U,U);pdrop=bind("program_drop",S,U,U)
submit=bind("submit",U,U,U,U,U,U);wait=bind("wait",S,U,U);flags=bind("backend_flags",S)
assert flags()&1
c=new();p=pnew(c);a,b,o=(alloc(c,2) for _ in range(3))
for op in [1,2,4]:assert push(c,p,op,0)==0
assert seal(c,p)==0
assert put(c,a,0,3)==put(c,b,0,2)==put(c,o,0,91)==put(c,o,1,92)==0
e=submit(c,p,a,b,o);assert e and wait(c,e)==7
assert get(c,o,0)==91 and get(c,o,1)==92
assert wait(c,e)==1
for x in [a,b,o]:assert free(c,x)==0
assert pdrop(c,p)==drop(c)==0
print("PASS mutated ADD bytes rejected before call, transaction unchanged")
