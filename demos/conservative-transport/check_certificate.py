"""Independent standard-library checker for a portable numerical result.
Checks exact discrete equation, mass, positivity, machine range and
error relative to *exact rational upwind scheme*, not PDE/model fidelity.
No native runtime or GPU necessary."""
import json, pathlib, sys
if not __debug__:raise SystemExit("certificate checker must not run with Python assertions disabled")
path=pathlib.Path(sys.argv[1])
if path.stat().st_size>64*1024*1024:raise SystemExit("certificate too large")
M=1<<64; c=json.loads(path.read_text())
assert c["schema"]=="tarskian.periodic-transport.v1" and c["courant"]==[1,4]
# This provenance field records identity; it is not a signature.
assert type(c["runtime_sha256"]) is str and len(c["runtime_sha256"])==64
assert all(ch in "0123456789abcdef" for ch in c["runtime_sha256"])
n,steps=c["n"],c["steps"];rows=c["trajectory"]
assert type(n) is int and 0<n<=1<<20 and type(steps) is int and 0<=steps<=4096 and n*(steps+1)<=4_194_304 and len(rows)==steps+1
assert all(len(row)==n and all(type(x) is int and 0<=x<M for x in row) for row in rows)
total=sum(rows[0]);assert total<M
z=rows[0][:];den=1;maxerr=0
for t,(old,new) in enumerate(zip(rows,rows[1:]),1):
    f=[v//4 for v in old]; incoming=f[-1:]+f[:-1]
    assert all(fl<=m for fl,m in zip(f,old))
    assert new==[m-fl+g for m,fl,g in zip(old,f,incoming)]
    assert sum(new)==total
    z=[3*a+b for a,b in zip(z,z[-1:]+z[:-1])];den*=4
    deviation=max(abs(den*a-b) for a,b in zip(new,z))
    assert deviation<=t*den
    maxerr=max(maxerr, deviation/den)
print(f"PASS: {n*steps} exact cell updates, positivity, mass {total}, max rational-scheme error {maxerr:.6g} quanta <= {steps}")
