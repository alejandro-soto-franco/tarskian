const LIB=ENV["TARSKIAN_LIB"]
backend=parse(UInt32,ARGS[1]); dest=ARGS[2]; n=256; steps=32
c=ccall((:tarskian_context_new,LIB),UInt64,())
alloc(n)=ccall((:tarskian_alloc,LIB),UInt64,(UInt64,UInt64),c,n)
put(b,i,v)=ccall((:tarskian_set,LIB),UInt32,(UInt64,UInt64,UInt64,UInt64),c,b,i,v)
get(b,i)=ccall((:tarskian_get,LIB),UInt64,(UInt64,UInt64,UInt64),c,b,i)
m,f,o=alloc(n),alloc(n),alloc(n)
initial=UInt64[((i*13+7)%1000)*1024+(i%17) for i in 0:n-1]
cur=copy(initial)
for i in 0:n-1; @assert put(m,i,cur[i+1])==0; end
for _ in 1:steps
    global m,f,o,cur
    for i in 0:n-1; @assert put(f,i,cur[i+1]÷4)==0; end
    e=ccall((:tarskian_submit_transport,LIB),UInt64,(UInt64,UInt64,UInt64,UInt64,UInt32),c,m,f,o,backend)
    @assert e!=0 && ccall((:tarskian_wait,LIB),UInt32,(UInt64,UInt64),c,e)==0
    cur=[get(o,i) for i in 0:n-1]; m,o=o,m
    @assert sum(cur)==sum(initial)
end
open(dest,"w") do io; foreach(v->println(io,v),cur); end
for b in (m,f,o); @assert ccall((:tarskian_free,LIB),UInt32,(UInt64,UInt64),c,b)==0; end
@assert ccall((:tarskian_context_drop,LIB),UInt32,(UInt64,),c)==0
println("Julia: $n cells, $steps steps, backend $backend")
