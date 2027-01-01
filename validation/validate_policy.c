#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <errno.h>
#include <string.h>
#include <unistd.h>
#include <pthread.h>
#include <spawn.h>
#include <signal.h>
#include <sched.h>
#include <sys/wait.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#include <linux/audit.h>
#include <linux/seccomp.h>
#include "kafel.h"
#include "interpreter.h"
extern char **environ;
static int compile(const char *path, unsigned arch, struct sock_fprog *p) {
  FILE *f=fopen(path,"r"); if(!f) exit(2);
  kafel_ctxt_t c=kafel_ctxt_create();
  kafel_set_input_file(c,f); kafel_set_target_archs(c,arch);
  int rc=kafel_compile(c,p);
  if(rc) printf("  compiler: %.150s\n",kafel_error_msg(c));
  kafel_ctxt_destroy(&c); fclose(f); return rc;
}
static unsigned eval(struct sock_fprog *p,int nr,uint64_t flags) {
  struct seccomp_data d={.nr=nr,.arch=AUDIT_ARCH_X86_64};
  d.args[0]=flags;
  interpreter_ctxt_t c={0};
  if(!interpreter_run(&c,p,&d)) { fprintf(stderr,"interpreter: %s\n",c.error_buf); exit(3); }
  return c.result;
}
static void *thread_fn(void *p) { return p; }
static int waited(pid_t p) { int s; return p>0 && waitpid(p,&s,0)==p && WIFEXITED(s) && WEXITSTATUS(s)==0; }
static int smoke(struct sock_fprog *p) {
  if(prctl(PR_SET_NO_NEW_PRIVS,1,0,0,0)||prctl(PR_SET_SECCOMP,SECCOMP_MODE_FILTER,p)) return 10;
  pid_t ch=fork(); if(ch==0) _exit(0); if(!waited(ch)) return 11;
  pthread_t t; void *r; int marker;
  if(pthread_create(&t,NULL,thread_fn,&marker)||pthread_join(t,&r)||r!=&marker) return 12;
  char *args[]={"/bin/true",NULL};
  if(posix_spawn(&ch,args[0],NULL,NULL,args,environ)||!waited(ch)) return 13;
  char *sh[]={"/bin/sh","-c","exit 0",NULL};
  if(posix_spawn(&ch,sh[0],NULL,NULL,sh,environ)||!waited(ch)) return 14;
  return 0;
}
int main(int argc,char **argv) {
  if(argc!=3) return 2;
  const char *names[]={"ARM","AARCH64","X86","X86_64","MIPS","MIPS64","RISCV64","M68K"};
  for(unsigned i=0;i<8;i++) {
    struct sock_fprog b={0},p={0};
    printf("architecture %s\n",names[i]);
    int rb=compile(argv[1],1u<<(i+1),&b),rp=compile(argv[2],1u<<(i+1),&p);
    printf("baseline=%s patched=%s\n",rb?"FAIL":"PASS",rp?"FAIL":"PASS");
    free(b.filter); free(p.filter); if(!rb&&rp) return 4;
  }
  struct sock_fprog b={0},p={0};
  if(compile(argv[1],KAFEL_TARGET_ARCH_X86_64,&b)||compile(argv[2],KAFEL_TARGET_ARCH_X86_64,&p)) return 5;
  uint64_t flags[]={0,SIGCHLD,CLONE_VM|CLONE_FS|CLONE_FILES|CLONE_SIGHAND|CLONE_THREAD,CLONE_NEWUSER,CLONE_NEWNET,CLONE_NEWUSER|CLONE_NEWNET,CLONE_NEWNS,CLONE_NEWUSER|CLONE_VM,CLONE_NEWNET|CLONE_FILES,UINT64_C(0x100000000)};
  unsigned n=0;
  for(int nr=0;nr<1024;nr++) for(unsigned i=0;i<sizeof(flags)/sizeof(flags[0]);i++) {
    unsigned expected=eval(&b,nr,flags[i]);
    if(nr==SYS_clone3) expected=SECCOMP_RET_ERRNO|ENOSYS;
    if((nr==SYS_clone||nr==SYS_unshare)&&(flags[i]&(CLONE_NEWUSER|CLONE_NEWNET))) expected=SECCOMP_RET_ERRNO|EPERM;
    if(eval(&p,nr,flags[i])!=expected) { fprintf(stderr,"policy mismatch nr=%d case=%u\n",nr,i); return 6; }
    n++;
  }
  printf("x86_64 compiled-filter differential checks: %u PASS\n",n); fflush(stdout);
  pid_t ch=fork(); if(ch==0) _exit(smoke(&p));
  int ok=waited(ch); printf("installed-filter fork/pthread/posix_spawn/shell smoke: %s\n",ok?"PASS":"FAIL");
  free(b.filter); free(p.filter); return ok?0:7;
}
