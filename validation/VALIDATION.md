# nsjail JSON policy validation

**The configured default (old) mount path and normal workload pass for both baseline and patched configs. The experimental new mount path fails identically for both before exec. The clone3 rule now compiles and is behaviorally checked across all eight Kafel target ABIs.**

Baseline nsjail: `d86985bdfbf28669d56418ca09d99d994df70885`. Pinned Kafel: `df38168919485d6dbc51cf69f440f08ef72d7fc8`. Host: x86_64 Ubuntu 24.04 WSL2, kernel 6.6.87.2-microsoft-standard-WSL2, glibc 2.39, GCC 13.

Only `configs/bash-with-fake-geteuid.json` changes in nsjail: 9 added lines and 1 removed line relative to baseline, entirely within `seccompString`. Existing errors for `clone3` on less complete Kafel syscall tables are avoided with arch guards and explicit ABI syscall numbers: 435 for ARM/i386, 4435 for MIPS o32, 5435 for MIPS64 n64. The named syscall is used where pinned Kafel already defines it. The legacy `io_uring_setup` table incompatibility remains the same baseline and patched.

## Code and actual evidence

- [Instructions and evidence map](README.md), [runner](run.sh), [all-ABI clone3 test](clone3_arch_test.c), [policy harness](validate_policy.c), [normal workload](normal-workload.sh).
- [Raw ABI-specific clone3 results](results/run-20270101T150137Z-RgsBvP/clone3.stdout.txt), [clone3 test exit code](results/run-20270101T150137Z-RgsBvP/clone3.exitcode).
- [Raw policy output](results/run-20270101T150137Z-RgsBvP/policy.stdout.txt), [policy exit code](results/run-20270101T150137Z-RgsBvP/policy.exitcode).
- [Integration result table](results/run-20270101T150137Z-RgsBvP/results.tsv), [environment/input hashes](results/run-20270101T150137Z-RgsBvP/environment.txt).

Each integration row has exact command, stdout, stderr, and exit code files in the same directory. The runner exits 1 because four experimental new-mount cases fail. The architecture-specific clone3 test exits 0.

## Results

| Check | Result |
|---|---|
| JSON parse, unchanged non-policy fields, patch apply/reverse byte equality | PASS |
| Pinned nsjail and Kafel build | PASS |
| Full-policy compilation: AArch64, x86_64, RISC-V64, M68K | Baseline and patched PASS |
| Full-policy compilation: ARM, i386, MIPS, MIPS64 | Baseline and patched both fail only at existing `io_uring_setup` missing in the pinned syscall tables; no `clone3` identifier errors remain |
| Guarded `clone3` policy compile and exact decision, all eight Kafel targets | PASS: ARM/x86/AArch64/RISC-V64/M68K NR 435, MIPS o32 NR 4435, MIPS64 NR 5435 return `ERRNO(38)`; each following number is `ALLOW` |
| Synthetic x86_64 full-filter differential: 1,024 syscall numbers × 10 argument-0 variants | 10,240 PASS |
| Patched filter smoke: fork/wait, pthread, posix_spawn, shell | PASS |
| Full default JSON config, old mount API, EOF and normal workload, baseline and patched | **All four PASS, exit 0** |
| Experimental new mount API, EOF/workload, baseline and patched | Four exit 255 before exec at mandatory `/etc/resolv.conf` setup |

Both ordinary bash runs printed `SHELL_STARTED`, `PYTHON_THREAD_FORK_POSIX_SPAWN_PASS`, and `FULL_CONFIG_WORKLOAD_PASS`: [baseline output](results/run-20270101T150137Z-RgsBvP/baseline-old-normal_workload.stdout.txt), [patched output](results/run-20270101T150137Z-RgsBvP/patched-old-normal_workload.stdout.txt).

New-mount stderr for both variants shows `open_tree('.dyn.1'): Invalid argument`, followed by mount-tree failure for mandatory `/etc/resolv.conf` before exec: [baseline](results/run-20270101T150137Z-RgsBvP/baseline-new-normal_workload.stderr.txt), [patched](results/run-20270101T150137Z-RgsBvP/patched-new-normal_workload.stderr.txt). The cause of this experimental path failure is not established; it also occurs on the unmodified baseline in this WSL2 run. Other Linux hosts were not tested.

## Earlier harness correction

The first full-config runner sent jail stdout/stderr directly to regular files. This config sets `rlimitFsize` to zero, so a traced child log write hit `EFBIG`/`SIGXFSZ` and the bash process failed. The runner now captures child output through pipes and writes result files after exit. Those pipe-captured runs are the results above; earlier attempts are retained in `prior-full-config-run/` as superseded evidence.

The clone3 ABI test is generated from the JSON's guarded rule lines and evaluates the exact target number and the following number with Kafel's interpreter. It does not execute clone3 or create namespaces. Runtime validation was x86_64 only. The synthetic full-filter matrix is sampled. Existing capabilities remain; this patch does not claim general network isolation.
