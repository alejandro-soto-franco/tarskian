#ifndef TARSKIAN_EXEC_H
#define TARSKIAN_EXEC_H
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
/* All handles are process-local, globally non-reused UInt64 identifiers.
 * 0 means failure for handle calls; get may validly return zero, so read
 * last_error on the same native thread immediately after that call.
 * Status-returning calls return 0 on success.
 * submit reserves source read/destination write leases until wait or cancel.
 * wait executes synchronously and consumes the event, including on arithmetic
 * failure. No result is published on failure. No caller pointers cross ABI.
 * This is NOT an authentication boundary between hostile in-process clients. */
enum tarskian_status { TARSKIAN_OK=0,TARSKIAN_INVALID=1,TARSKIAN_BUSY=2,TARSKIAN_BOUNDS=3,
 TARSKIAN_OVERFLOW=4,TARSKIAN_BAD_PROGRAM=5,TARSKIAN_EXHAUSTED=6,TARSKIAN_INTERNAL=7,TARSKIAN_UNSUPPORTED=8 };
enum tarskian_op { TARSKIAN_A=1,TARSKIAN_B=2,TARSKIAN_LITERAL=3,TARSKIAN_ADD=4,TARSKIAN_MUL=5,TARSKIAN_SUB=6 };
uint32_t tarskian_abi_version(void);
/* bit0 native-x86 checked leaves, bit1 experimental GPU adapter */
uint32_t tarskian_backend_flags(void);
uint32_t tarskian_last_error(void);
uint64_t tarskian_context_new(void);
uint32_t tarskian_context_drop(uint64_t ctx);
uint64_t tarskian_alloc(uint64_t ctx,uint64_t n);
uint32_t tarskian_free(uint64_t ctx,uint64_t buffer);
uint64_t tarskian_get(uint64_t ctx,uint64_t buffer,uint64_t index);
uint32_t tarskian_set(uint64_t ctx,uint64_t buffer,uint64_t index,uint64_t value);
uint64_t tarskian_program_new(uint64_t ctx);
uint32_t tarskian_program_push(uint64_t ctx,uint64_t prog,uint32_t op,uint64_t arg);
uint32_t tarskian_program_seal(uint64_t ctx,uint64_t prog);
uint32_t tarskian_program_drop(uint64_t ctx,uint64_t prog);
uint64_t tarskian_submit(uint64_t ctx,uint64_t prog,uint64_t a,uint64_t b,uint64_t out);
/* Q32.32 signed endpoint bit patterns, pairs [lo,hi]. All rows must pass domain/rounding checks. */
uint64_t tarskian_submit_offset(uint64_t ctx,uint64_t a,uint64_t b,uint64_t out);
/* Periodic conservative transport, mass quanta uint64; backend 0 CPU, 1 GPU replay. */
uint64_t tarskian_submit_transport(uint64_t ctx,uint64_t mass,uint64_t outgoing,uint64_t out,uint32_t backend);
/* Disabled in default build. Experimental GPU computes and compares with CPU;
 * no proof of actual native CUDA code. */
uint64_t tarskian_submit_gpu_checked(uint64_t ctx,uint64_t prog,uint64_t a,uint64_t b,uint64_t out);
uint32_t tarskian_wait(uint64_t ctx,uint64_t event);
uint32_t tarskian_cancel(uint64_t ctx,uint64_t event);
#ifdef __cplusplus
}
#endif
#endif
