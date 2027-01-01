The restrictions proposed in #457 cover TextProto examples but omit `configs/bash-with-fake-geteuid.json`. This PR applies them to that ProtoJSON example (related: #374).

- Return `EPERM` from `clone` and `unshare` when either `CLONE_NEWUSER` or `CLONE_NEWNET` is requested.
- Return `ENOSYS` from `clone3`; classic seccomp cannot inspect its pointed-to flags, and fallback-capable callers can retry with `clone`.

Only this file's `seccompString` changes. Applications requiring nested user/network namespaces or clone3-only features may be affected. Existing capabilities remain; this is not a general network-isolation guarantee.

### Validation

At nsjail `d86985bdfbf28669d56418ca09d99d994df70885` with pinned Kafel `df38168919485d6dbc51cf69f440f08ef72d7fc8`, x86_64 Ubuntu 24.04 WSL2, glibc 2.39:

- Exact build, JSON/non-policy equality, patch apply/reverse byte equality, and `git diff --check` pass.
- Baseline and patched filters compile for x86_64, AArch64, RISC-V64, and M68K. Both already have unsupported syscall-table entries for ARM, i386, MIPS and MIPS64.
- 10,240 synthetic x86_64 filter checks and ordinary fork/wait, pthread, posix_spawn and shell smoke with the patched filter pass.
- **The complete default-config run with the old mount API passes for both baseline and patched**, including configured interactive bash and a workload that exercises threads, fork, posix_spawn, and shell completion markers.
- The experimental new mount API fails identically for both at `open_tree('.dyn.1')` while attaching mandatory `/etc/resolv.conf`, before workload exec. This is an environment limitation observed on WSL2 and is not introduced by this JSON change; behavior on other Linux hosts is untested.

The initial failed run captured child output to regular files. Because `rlimitFsize` is zero, that harness triggered `EFBIG`/`SIGXFSZ`; the system-call trace identified the mistake. The runner now captures through pipes, and the passing old-mount results above come from its fresh rerun.

### Reproduction and raw results

- [Validation report](https://github.com/wlgn4119/nsjail/blob/REPLACE/validation/VALIDATION.md)
- [Reproduction instructions](https://github.com/wlgn4119/nsjail/blob/REPLACE/validation/README.md)
- [Runner](https://github.com/wlgn4119/nsjail/blob/REPLACE/validation/run.sh), [policy harness](https://github.com/wlgn4119/nsjail/blob/REPLACE/validation/validate_policy.c), [normal workload](https://github.com/wlgn4119/nsjail/blob/REPLACE/validation/normal-workload.sh)
- [Raw policy output](https://github.com/wlgn4119/nsjail/blob/REPLACE/validation/{run}/policy.stdout.txt) and [exit code](https://github.com/wlgn4119/nsjail/blob/REPLACE/validation/{run}/policy.exitcode)
- [Full-config result table](https://github.com/wlgn4119/nsjail/blob/REPLACE/validation/{run}/results.tsv), [baseline output](https://github.com/wlgn4119/nsjail/blob/REPLACE/validation/{run}/baseline-old-normal_workload.stdout.txt), [patched output](https://github.com/wlgn4119/nsjail/blob/REPLACE/validation/{run}/patched-old-normal_workload.stdout.txt)
- [Complete ZIP bundle](https://github.com/wlgn4119/nsjail/raw/REPLACE/nsjail-validation.zip)
