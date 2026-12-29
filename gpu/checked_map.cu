// Experimental native CUDA adapter. NOT an ISA refinement proof.
// Called only with runtime-owned contiguous arrays, never raw caller pointers.
#include <cuda_runtime.h>
#include <cstdint>
#include <cstddef>
#include <limits>
#include <new>
constexpr unsigned MAX_OPS=1024;
constexpr size_t MAX_WORDS=1u<<20;
template<class T> struct Device {
    T* p=nullptr;
    cudaError_t alloc(size_t n) {return cudaMalloc(reinterpret_cast<void**>(&p), n*sizeof(T));}
    ~Device(){if(p) cudaFree(p);}
    Device()=default;
    Device(const Device&)=delete;
    Device& operator=(const Device&)=delete;
};
__global__ void run_kernel(const uint64_t* a,const uint64_t* b,uint64_t* out,
                           uint8_t* flags,size_t n,const uint32_t* op,
                           const uint64_t* arg,unsigned count) {
    const size_t i=static_cast<size_t>(blockIdx.x)*blockDim.x+threadIdx.x;
    if(i>=n) return;
    uint64_t stack[MAX_OPS]; unsigned d=0;
    flags[i]=5;
    if(count==0||count>MAX_OPS) return;
    for(unsigned j=0;j<count;++j) {
        const uint32_t o=op[j];
        if(o>=1&&o<=3) {
            if(d==MAX_OPS) return;
            stack[d++]=o==1?a[i]:o==2?b[i]:arg[j];
        } else {
            if(d<2||o<4||o>6) return;
            const uint64_t y=stack[--d],x=stack[d-1];
            if((o==4 && x>UINT64_MAX-y)||(o==5 && y!=0 && x>UINT64_MAX/y)||(o==6 && x<y)){
                flags[i]=4;return;
            }
            stack[d-1]=o==4?x+y:o==5?x*y:x-y;
        }
    }
    if(d!=1)return;
    out[i]=stack[0];flags[i]=0;
}
extern "C" int tarskian_gpu_run(const uint64_t* a,const uint64_t* b,uint64_t* out,
                               size_t n,const uint32_t* op,const uint64_t* arg,unsigned count) {
    if(n>MAX_WORDS||count==0||count>MAX_OPS||!op||!arg) return 5;
    unsigned depth=0;
    for(unsigned i=0;i<count;++i) {
        if(op[i]!=3&&arg[i]!=0)return 5;
        if(op[i]>=1&&op[i]<=3) ++depth;
        else if(op[i]>=4&&op[i]<=6&&depth>=2) --depth;
        else return 5;
    }
    if(depth!=1) return 5;
    if(n==0)return 0;
    if(!a||!b||!out)return 1;
    Device<uint64_t> da,db,dy,darg;Device<uint32_t> dop;Device<uint8_t> df;
    #define CUDA(expr) do { if((expr)!=cudaSuccess) return 7; } while(0)
    CUDA(da.alloc(n));CUDA(db.alloc(n));CUDA(dy.alloc(n));CUDA(df.alloc(n));CUDA(dop.alloc(count));CUDA(darg.alloc(count));
    CUDA(cudaMemcpy(da.p,a,n*sizeof(uint64_t),cudaMemcpyHostToDevice));
    CUDA(cudaMemcpy(db.p,b,n*sizeof(uint64_t),cudaMemcpyHostToDevice));
    CUDA(cudaMemcpy(dop.p,op,count*sizeof(uint32_t),cudaMemcpyHostToDevice));
    CUDA(cudaMemcpy(darg.p,arg,count*sizeof(uint64_t),cudaMemcpyHostToDevice));
    constexpr unsigned block=128;
    run_kernel<<<(n+block-1)/block,block>>>(da.p,db.p,dy.p,df.p,n,dop.p,darg.p,count);
    CUDA(cudaGetLastError());CUDA(cudaDeviceSynchronize());
    // Copy flags back before exposing any result. Host storage is allocated
    // using nothrow; no C++ exception can escape this C ABI.
    uint8_t* flags=new(std::nothrow) uint8_t[n];
    if(!flags)return 6;
    auto err=cudaMemcpy(flags,df.p,n,cudaMemcpyDeviceToHost);
    if(err!=cudaSuccess){delete[] flags;return 7;}
    for(size_t i=0;i<n;++i) if(flags[i]!=0){const int rc=flags[i];delete[] flags;return rc;}
    delete[] flags;
    CUDA(cudaMemcpy(out,dy.p,n*sizeof(uint64_t),cudaMemcpyDeviceToHost));
    return 0;
    #undef CUDA
}
