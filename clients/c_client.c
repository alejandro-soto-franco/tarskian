#include "tarskian.h"
#include <assert.h>
#include <stdio.h>
int main(void){
    assert(tarskian_abi_version()==1);
    uint64_t c=tarskian_context_new(),p=tarskian_program_new(c),a=tarskian_alloc(c,2),b=tarskian_alloc(c,2),o=tarskian_alloc(c,2);
    assert(c&&p&&a&&b&&o);
    assert(!tarskian_program_push(c,p,TARSKIAN_A,0));
    assert(!tarskian_program_push(c,p,TARSKIAN_B,0));
    assert(!tarskian_program_push(c,p,TARSKIAN_MUL,0));
    assert(!tarskian_program_seal(c,p));
    assert(!tarskian_set(c,a,0,7));assert(!tarskian_set(c,b,0,9));
    uint64_t e=tarskian_submit(c,p,a,b,o);assert(e);
    assert(tarskian_free(c,a)==TARSKIAN_BUSY);
    assert(!tarskian_wait(c,e));assert(tarskian_get(c,o,0)==63);assert(!tarskian_last_error());
    assert(!tarskian_free(c,a));assert(!tarskian_free(c,b));assert(!tarskian_free(c,o));
    assert(!tarskian_program_drop(c,p));assert(!tarskian_context_drop(c));
    puts("C ABI: PASS");
}
