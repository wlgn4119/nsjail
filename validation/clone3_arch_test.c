#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <linux/audit.h>
#include <linux/filter.h>
#include <linux/seccomp.h>
#include "kafel.h"
#include "interpreter.h"
int main(int argc, char **argv) {
 if (argc != 2) return 2;
 FILE *source = fopen(argv[1], "r");
 if (!source) return 2;
 char policy[4096]; size_t n = fread(policy, 1, sizeof(policy)-1, source); fclose(source); policy[n] = 0;
 const char *name[]={"arm","aarch64","x86","x86_64","mips","mips64","riscv64","m68k"};
 const uint32_t mask[]={KAFEL_TARGET_ARCH_ARM,KAFEL_TARGET_ARCH_AARCH64,KAFEL_TARGET_ARCH_X86,KAFEL_TARGET_ARCH_X86_64,KAFEL_TARGET_ARCH_MIPS,KAFEL_TARGET_ARCH_MIPS64,KAFEL_TARGET_ARCH_RISCV64,KAFEL_TARGET_ARCH_M68K};
 const uint32_t audit[]={AUDIT_ARCH_ARM,AUDIT_ARCH_AARCH64,AUDIT_ARCH_I386,AUDIT_ARCH_X86_64,AUDIT_ARCH_MIPS,AUDIT_ARCH_MIPS64,AUDIT_ARCH_RISCV64,AUDIT_ARCH_M68K};
 const int nr[]={435,435,435,435,4435,5435,435,435};
 for(int i=0;i<8;i++) {
  kafel_ctxt_t c=kafel_ctxt_create(); struct sock_fprog p={0}; kafel_set_target_archs(c,mask[i]); kafel_set_input_string(c,policy);
  if(kafel_compile(c,&p)){fprintf(stderr,"%s compile failed: %s\n",name[i],kafel_error_msg(c));return 1;}
  struct seccomp_data d={.nr=nr[i],.arch=audit[i]}; interpreter_ctxt_t x={0};
  if(!interpreter_run(&x,&p,&d)||x.result!=(SECCOMP_RET_ERRNO|38)){fprintf(stderr,"%s clone3 nr %d not denied result=%x\n",name[i],nr[i],x.result);return 2;}
  d.nr=nr[i]+1; x=(interpreter_ctxt_t){0};
  if(!interpreter_run(&x,&p,&d)||x.result!=SECCOMP_RET_ALLOW){fprintf(stderr,"%s adjacent nr %d unexpectedly blocked result=%x\n",name[i],nr[i]+1,x.result);return 3;}
  printf("%s clone3=%d ERRNO(38), adjacent=%d ALLOW PASS\n",name[i],nr[i],nr[i]+1);
  free(p.filter);kafel_ctxt_destroy(&c);
 }
 return 0;
}
