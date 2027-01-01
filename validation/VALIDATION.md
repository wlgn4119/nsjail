# nsjail JSON policy validation

**Policy checks passed. Full default-configuration compatibility remains unverified: baseline and patched both failed. Keep the PR as a draft.**

Baseline: d86985bdfbf28669d56418ca09d99d994df70885. Kafel: df38168919485d6dbc51cf69f440f08ef72d7fc8. Environment: x86_64 Ubuntu 24.04 WSL2, kernel 6.6.87.2-microsoft-standard-WSL2, glibc 2.39, GCC 13.

Only configs/bash-with-fake-geteuid.json changes: 7 insertions, 1 deletion, all in seccompString. No unrelated upstream code/configuration fields changed. git diff --check passed.

## Code and actual evidence

- [Instructions](README.md), [runner](run.sh), [policy harness](validate_policy.c), [normal workload](normal-workload.sh).
- [Raw policy output](results/run-20270101T141516Z-YUFTF9/policy.stdout.txt), [policy exit code](results/run-20270101T141516Z-YUFTF9/policy.exitcode).
- [Integration results](results/run-20270101T141516Z-YUFTF9/results.tsv), [environment and input hashes](results/run-20270101T141516Z-YUFTF9/environment.txt).

Each case has its exact command, separate stdout/stderr, and exit code alongside results.tsv. The bundled runner was executed and exited 1 (ten failed integration/diagnostic cases). The policy harness exited 0. No transcribed summary is used as raw evidence.

| Check | Observed result |
|---|---|
| JSON syntax, unchanged non-policy fields, patch apply/reverse byte equality | PASS |
| Exact pinned nsjail/Kafel build | PASS |
| Baseline/patched compile: AArch64, x86_64, RISC-V64, M68K | PASS |
| Compile: ARM, i386, MIPS, MIPS64 | Both fail; baseline undefined io_uring_setup, patched undefined clone3 |
| Synthetic x86_64 filter comparison: 1,024 syscall numbers x 10 argument-0 values | 10,240 PASS |
| Patched-filter child: fork/wait, pthread_create/join, ordinary posix_spawn, shell exit | PASS |
| Exact config, old mount API, EOF/workload, both variants | 4 failures, exit 139/SIGSEGV |
| Exact config, new mount API, EOF/workload, both variants | 4 failures, exit 255 |
| Diagnostic /bin/true override, old API, both variants | 2 PASS, exit 0 |
| Diagnostic /bin/bash -s override, old API, both variants | 2 failures, exit 1, no completion markers |

New-mount logs explicitly show open_tree('.dyn.1') failing with EINVAL while preparing mandatory /etc/resolv.conf, followed by a child error before execution: [baseline stderr](results/run-20270101T141516Z-YUFTF9/baseline-new-normal_workload.stderr.txt), [patched stderr](results/run-20270101T141516Z-YUFTF9/patched-new-normal_workload.stderr.txt).

Old-mount logs show SIGSEGV after optional mount/symlink warnings, without establishing cause or exact execution stage: [baseline stderr](results/run-20270101T141516Z-YUFTF9/baseline-old-normal_workload.stderr.txt), [patched stderr](results/run-20270101T141516Z-YUFTF9/patched-old-normal_workload.stderr.txt). Matching failures do not prove absence of regression. Diagnostic overrides cannot substitute for default-config success.

Three independent agents reviewed scope, policy, compatibility and failure propagation, with exchanged critiques. Review caught a baseline export newline mismatch; final bundled baseline uses archive bytes, and executed byte-equality checks passed. Policy strings are separately generated with LF.

Coverage is sampled, not exhaustive. Other architectures were compiled, not executed. Synthetic namespace-denial cases were not executed as live denial tests; full configuration testing performs its ordinary namespace setup. Live filter smoke tests only the patched filter.

Legitimate nested user/network namespaces and clone3-only features are restricted. ENOSYS supports callers implementing fallback, not every clone3 use. keepCaps:true retains permitted capabilities; this patch does not establish complete network isolation.

Successful baseline and patched default-configuration runs on a suitable Linux host, and an explanation or resolution of these failures, remain necessary before declaring full validation. No unrelated source or configuration was changed to manufacture a pass.
