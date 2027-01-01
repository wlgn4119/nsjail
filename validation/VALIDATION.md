# nsjail JSON policy validation

**The default (old) mount path passed for both baseline and patched configs, including the full normal shell workload. The experimental new mount path fails for both before the workload starts.**

Baseline: `d86985bdfbf28669d56418ca09d99d994df70885`. Pinned Kafel: `df38168919485d6dbc51cf69f440f08ef72d7fc8`. Environment: x86_64 Ubuntu 24.04 WSL2, kernel 6.6.87.2-microsoft-standard-WSL2, glibc 2.39, GCC 13.

Only `configs/bash-with-fake-geteuid.json` is modified in the source checkout: 7 insertions, 1 deletion in `seccompString`. `git diff --check` passes.

## Code and actual evidence

- [Instructions and evidence map](README.md), [runner](run.sh), [policy harness](validate_policy.c), [normal workload](normal-workload.sh).
- [Raw policy output](results/run-20270101T144308Z-MlZ8xR/policy.stdout.txt), [policy exit code](results/run-20270101T144308Z-MlZ8xR/policy.exitcode).
- [Integration result table](results/run-20270101T144308Z-MlZ8xR/results.tsv), [environment and input hashes](results/run-20270101T144308Z-MlZ8xR/environment.txt).
- Each run row has exact command, stdout, stderr and exit-code files in that directory.

## Results

| Check | Result |
|---|---|
| JSON parse, unchanged non-policy fields, patch apply/reverse byte equality | PASS |
| Pinned nsjail and Kafel build | PASS |
| Both filters compile: AArch64, x86_64, RISC-V64, M68K | PASS |
| Both filters compile: ARM, i386, MIPS, MIPS64 | Both fail as baseline already references unsupported `io_uring_setup`; patched also references unavailable `clone3` |
| Synthetic x86_64 filter comparison (1,024 syscall numbers × 10 argument-0 variants) | 10,240 PASS |
| Patched filter normal smoke in isolated child: fork/wait, pthread, posix_spawn, shell | PASS |
| **Exact default config, old mount API, EOF startup and normal workload, baseline and patched** | **All four PASS, exit 0** |
| Exact config, experimental new mount API, EOF and workload, baseline and patched | Four failures, exit 255 before exec |

The normal workload printed `SHELL_STARTED`, `PYTHON_THREAD_FORK_POSIX_SPAWN_PASS`, and `FULL_CONFIG_WORKLOAD_PASS` for both variants. See [baseline stdout](results/run-20270101T144308Z-MlZ8xR/baseline-old-normal_workload.stdout.txt) and [patched stdout](results/run-20270101T144308Z-MlZ8xR/patched-old-normal_workload.stdout.txt). The full normal bash startup used the JSON config's configured `/bin/bash -i` and its configured namespaces, mounts, limits, and seccomp policy; only stdin was supplied as a finite script.

For the experimental new mount API, both stderr logs show `open_tree('.dyn.1'): Invalid argument` while attaching mandatory `/etc/resolv.conf`, then `Failed to build mount tree` and child launch failure: [baseline](results/run-20270101T144308Z-MlZ8xR/baseline-new-normal_workload.stderr.txt), [patched](results/run-20270101T144308Z-MlZ8xR/patched-new-normal_workload.stderr.txt). That happens before exec and is shared by unmodified baseline and patch. This WSL run does not establish whether that API works on other Linux hosts.

## Corrected earlier test artifact

The previous full-config runner redirected jail stdout/stderr straight to regular files. This JSON sets `rlimitFsize` to 0; the system-call trace showed the child log write failing with `EFBIG`, `SIGXFSZ`, followed by the bash failure loop. The prior SIGSEGV classification was therefore an artifact of how the harness captured output, not a result from a valid normal I/O setup. The included runner now captures output through pipes and writes evidence files after each process exits. The pipe-based rerun is the result reported above.

Three independent reviews had verified scope, policy, compatibility, and the original harness's failure propagation. The additional system-call trace exposed the regular-file capture issue; the harness and evidence were updated and rerun. Earlier runs remain in `prior-full-config-run/` for audit, but are superseded by this pipe-captured run.

Runtime coverage is x86_64 only. Synthetic filter comparisons are sampled, not exhaustive. Other architecture targets were compiled, not executed. Existing capabilities remain (`keepCaps: true`); the patch does not claim general network isolation. Nested namespace use and clone3-only calls may be affected.
