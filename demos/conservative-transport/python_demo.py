"""Portable transport demonstration. Uses no NumPy, only scalar C ABI."""
import ctypes as C, os, sys, json, hashlib, pathlib
L=C.CDLL(os.environ["TARSKIAN_LIB"]);U=C.c_uint64;S=C.c_uint32
def bind(name,ty,*args):
    f=getattr(L,"tarskian_"+name);f.restype=ty;f.argtypes=args;return f
new=bind("context_new",U);drop=bind("context_drop",S,U);alloc=bind("alloc",U,U,U)
free=bind("free",S,U,U);put=bind("set",S,U,U,U,U);get=bind("get",U,U,U,U)
submit=bind("submit_transport",U,U,U,U,U,S);wait=bind("wait",S,U,U)
err=bind("last_error",S);flags=bind("backend_flags",S)
backend=int(sys.argv[1]);output=pathlib.Path(sys.argv[2]);n=int(sys.argv[3]) if len(sys.argv)>3 else 256
steps=32
initial=[((i*13+7)%1000)*1024+(i%17) for i in range(n)]
c=new();m,f,o=(alloc(c,n) for _ in range(3));assert c and m and f and o
trajectory=[initial]
try:
    for i,v in enumerate(initial):assert put(c,m,i,v)==0
    current=initial
    for _ in range(steps):
        flux=[v//4 for v in current]
        for i,v in enumerate(flux):assert put(c,f,i,v)==0
        e=submit(c,m,f,o,backend);assert e and wait(c,e)==0
        current=[get(c,o,i) for i in range(n)]
        assert err()==0
        trajectory.append(current)
        m,o=o,m
    # Failure after a long valid prefix must preserve output.
    old=[get(c,o,i) for i in range(n)]
    for i,v in enumerate(current):assert put(c,f,i,0 if i<n-1 else v+1)==0
    e=submit(c,m,f,o,backend);assert e and wait(c,e)==1
    assert [get(c,o,i) for i in range(n)]==old
    # An exact global total >=2^64 is outside the machine contract, even
    # when all individual words would fit. No output may be changed.
    if n>=2:
        assert put(c,m,0,(1<<64)-1)==put(c,m,1,1)==0
        for i in range(2,n):assert put(c,m,i,0)==0
        for i in range(n):assert put(c,f,i,0)==0
        e=submit(c,m,f,o,backend);assert e and wait(c,e)==4
        assert [get(c,o,i) for i in range(n)]==old
finally:
    for b in (m,f,o):assert free(c,b)==0
    assert drop(c)==0
certificate={"schema":"tarskian.periodic-transport.v1","courant":[1,4],"mass_unit":"integer quantum",
    "steps":steps,"n":n,"backend":backend,"backend_flags":flags(),"trajectory":trajectory,
    "runtime_sha256":hashlib.sha256(pathlib.Path(os.environ["TARSKIAN_LIB"]).read_bytes()).hexdigest()}
output.mkdir(parents=True,exist_ok=True)
(output/"certificate.json").write_text(json.dumps(certificate,separators=(",",":"))+"\n")
(output/"final.txt").write_text("".join(f"{v}\n" for v in trajectory[-1]))
print(f"Python: {n} cells, {steps} steps, backend {backend}, exact total {sum(initial)}, certificate saved")
