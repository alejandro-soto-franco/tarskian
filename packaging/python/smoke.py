"""Run in fresh venv from installed wheel, not in source checkout."""
import tarskian as t
from importlib.metadata import version
import hashlib, os, random, subprocess, sys
def check(c):
    if not c: raise RuntimeError("smoke check failed")

check(t.__version__ == version("tarskian") == "0.1.0a1")
check(t.abi_version()==1 and t.backend_flags()==0)
check(os.path.realpath(t.__file__).startswith(os.path.realpath(sys.prefix)+os.sep))
check(hashlib.sha256(open(t.library_path(),"rb").read()).hexdigest()==os.environ["EXPECTED_TARSKIAN_SHA256"])
c=t.context_new()
a,b,o=(t.alloc(c,2) for _ in range(3))
p=t.program_new(c)
for op,arg in ((1,0),(2,0),(5,0),(3,3),(6,0)):check(t.program_push(c,p,op,arg)==0)
check(t.program_seal(c,p)==0)
for i,x in enumerate((7,8)):check(t.set(c,a,i,x)==t.set(c,b,i,9)==0)
for fn,args,exc in [(t.set,(c,a,0,-1),OverflowError),(t.set,(c,a,0,2**64),OverflowError),(t.program_push,(c,p,2**32,0),OverflowError),(t.set,(c,a,0,1.5),TypeError),(t.set,(c,a,0,True),TypeError),(t.get,(c,a),TypeError)]:
    try:fn(*args)
    except exc:pass
    else:raise RuntimeError("word narrowing accepted")
check(t.get(c,a,0)==7)
check(t.wait(c,t.submit(c,p,a,b,o))==0)
check([t.get(c,o,i) for i in range(2)]==[60,69])
check(t.set(c,a,1,0)==0)
check(t.wait(c,t.submit(c,p,a,b,o))==4)
check([t.get(c,o,i) for i in range(2)]==[60,69])
for h in (a,b,o):check(t.free(c,h)==0)
check(t.program_drop(c,p)==t.context_drop(c)==0)
print("Installed wheel: ABI1 CPU, exact results, six Python boundary rejections, atomic late failure, runtime hash")
