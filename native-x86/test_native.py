"""Verify file and loaded actual symbol bytes before exercising native ABI."""
import ctypes as C, os, pathlib, random, subprocess, tempfile, re
root=pathlib.Path(__file__).resolve().parent
build=root/"build"
manifest={p[0]:bytes(map(int,p[1:])) for line in (build/"manifest.txt").read_text().splitlines() if (p:=line.split())}
assert set(manifest)=={"add","sub","mul"}
class Ret(C.Structure):
    _fields_=[("value",C.c_uint64),("ok",C.c_uint64)]
leaf=C.CDLL(str(build/"libtarskian_leaf.so"))
info=subprocess.check_output(["readelf","-Ws",str(build/"libtarskian_leaf.so")],text=True)
maps=pathlib.Path("/proc/self/maps").read_text().splitlines()
for op,expected in manifest.items():
    symbol="tarskian_leaf_"+op
    f=getattr(leaf,symbol);f.argtypes=[C.c_uint64,C.c_uint64];f.restype=Ret
    addr=C.cast(f,C.c_void_p).value
    rows=[l.split() for l in info.splitlines() if l.split() and l.split()[-1]==symbol]
    assert rows and all(int(row[2])==len(expected) and row[3]=="FUNC" for row in rows)
    assert C.string_at(addr,len(expected))==expected
    m=next(l for l in maps if int(l.split()[0].split("-")[0],16)<=addr<int(l.split()[0].split("-")[1],16))
    assert "x" in m.split()[1] and "w" not in m.split()[1],m
    assert expected[6:8]==b"\x73\x05" and expected[8:13]==b"\x31\xc0\x31\xd2\xc3"
    print(symbol,len(expected),"actual loaded bytes, RX mapping and ELF symbol verified")
# Independently show the ELF bytes before relocation with objdump disassembly.
disasm=subprocess.check_output(["objdump","-d",str(build/"libtarskian_leaf.so")],text=True)
(build/"disassembly.txt").write_text(disasm)
for op in manifest: assert re.search(r"<tarskian_leaf_"+op+r">:",disasm)
bridge=C.CDLL(str(build/"libtarskian_native.so"))
f=bridge.tarskian_native_apply;f.argtypes=[C.c_uint32,C.c_uint64,C.c_uint64];f.restype=Ret
assert f(999,1,1).ok==2
rng=random.Random(7201);M=(1<<64)-1
edges=[0,1,2,3,15,16,2**31-1,2**31,2**32-1,2**32,2**63-1,2**63,M-1,M]
pairs=[(a,b) for a in edges for b in edges]
pairs += [(rng.randrange(1<<64),rng.randrange(1<<64)) for _ in range(10000)]
pairs += [(rng.randrange(1<<32),rng.randrange(1<<32)) for _ in range(10000)]
# Carefully distinguish unsigned carry from signed overflow.
pairs += [(2**63-1,1),(M,1),(2**63,2**63),(0,1)]
ops={"add":(4,lambda a,b:a+b),"sub":(6,lambda a,b:a-b),"mul":(5,lambda a,b:a*b)}
lines=[];actual=[]
for a,b in pairs:
    for op,(opcode,exact) in ops.items():
        v=exact(a,b);want=(v,1) if 0<=v<=M else (0,0)
        r=f(opcode,a,b)
        assert (r.value,r.ok)==want,(op,a,b,want,r.value,r.ok)
        direct=getattr(leaf,"tarskian_leaf_"+op)(a,b)
        assert (direct.value,direct.ok)==want
        # Reference replay is independent of Rust/CPU dispatch.
        lines.append(f"{op} {a} {b}");actual.append(f"{r.value} {r.ok}")
with tempfile.NamedTemporaryFile(mode="w") as temp:
    temp.write("\n".join(lines)+"\n");temp.flush()
    p=subprocess.run([os.environ["TARSKIAN_LEAN"],"--run","Oracle.lean",temp.name],
        cwd=root,env={**os.environ,"LEAN_PATH":f"{build}:{root.parent/'proof'}"},check=True,capture_output=True,text=True)
    assert p.stdout.splitlines()==actual,"Lean byte emulator differs from actual CPU"
print(f"{len(lines)} exact cases: Python integer oracle, loaded native leaves, checked Rust bridge, Lean byte decoder all match")
