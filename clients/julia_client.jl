const LIB = ENV["TARSKIAN_LIB"]
c = ccall((:tarskian_context_new,LIB),UInt64,())
p = ccall((:tarskian_program_new,LIB),UInt64,(UInt64,),c)
alloc(n) = ccall((:tarskian_alloc,LIB),UInt64,(UInt64,UInt64),c,n)
a,b,o = alloc(2),alloc(2),alloc(2)
for (op,arg) in ((1,0),(2,0),(5,0),(3,3),(6,0))
    @assert ccall((:tarskian_program_push,LIB),UInt32,(UInt64,UInt64,UInt32,UInt64),c,p,op,arg)==0
end
@assert ccall((:tarskian_program_seal,LIB),UInt32,(UInt64,UInt64),c,p)==0
for i in UInt64(0):UInt64(1)
    @assert ccall((:tarskian_set,LIB),UInt32,(UInt64,UInt64,UInt64,UInt64),c,a,i,7+i)==0
    @assert ccall((:tarskian_set,LIB),UInt32,(UInt64,UInt64,UInt64,UInt64),c,b,i,9)==0
end
e=ccall((:tarskian_submit,LIB),UInt64,(UInt64,UInt64,UInt64,UInt64,UInt64),c,p,a,b,o)
@assert e!=0
@assert ccall((:tarskian_wait,LIB),UInt32,(UInt64,UInt64),c,e)==0
@assert ccall((:tarskian_get,LIB),UInt64,(UInt64,UInt64,UInt64),c,o,0)==60
@assert ccall((:tarskian_get,LIB),UInt64,(UInt64,UInt64,UInt64),c,o,1)==69
for x in (a,b,o)
    @assert ccall((:tarskian_free,LIB),UInt32,(UInt64,UInt64),c,x)==0
end
@assert ccall((:tarskian_program_drop,LIB),UInt32,(UInt64,UInt64),c,p)==0
@assert ccall((:tarskian_context_drop,LIB),UInt32,(UInt64,),c)==0
println("Julia C ABI: PASS")
