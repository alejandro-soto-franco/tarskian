import copy,json,pathlib,subprocess,sys,tempfile
root=pathlib.Path(__file__).resolve().parent
source=root/"build/native-cpu/certificate.json"
data=json.loads(source.read_text())
controls=[
 ("middle-cell",lambda c:c["trajectory"][17].__setitem__(99,c["trajectory"][17][99]+1)),
 ("balanced-but-wrong",lambda c:(c["trajectory"][17].__setitem__(99,c["trajectory"][17][99]+1),c["trajectory"][17].__setitem__(100,c["trajectory"][17][100]-1))),
 ("wrong-scheme",lambda c:c.__setitem__("courant",[1,3])),
 ("range",lambda c:c["trajectory"][0].__setitem__(0,1<<64)),
 ("truncated",lambda c:c["trajectory"].pop()),
 ("wrong-total",lambda c:c["trajectory"][-1].__setitem__(0,0)),
]
for name,mutate in controls:
    c=copy.deepcopy(data);mutate(c)
    with tempfile.NamedTemporaryFile(mode="w") as f:
        json.dump(c,f);f.flush()
        p=subprocess.run([sys.executable,str(root/"check_certificate.py"),f.name],capture_output=True)
        assert p.returncode!=0,name
p=subprocess.run([sys.executable,"-O",str(root/"check_certificate.py"),str(source)],capture_output=True)
assert p.returncode!=0
print("PASS 6 certificate mutations + Python -O rejected")
