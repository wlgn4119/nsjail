# Reproducible nsjail configuration validation

This bundle contains the proposed JSON-only patch, exact source inputs, validation code, and captured command output. It is not a complete compatibility certification. Read the accompanying validation report before using its results in a PR.

## Inputs and scope

- nsjail: `d86985bdfbf28669d56418ca09d99d994df70885`, in `nsjail-baseline.tar`.
- Kafel gitlink: `df38168919485d6dbc51cf69f440f08ef72d7fc8`, in `kafel-source.tar`.
- `baseline.json`: exact bytes from the nsjail source archive.
- `patched.json`: proposed `configs/bash-with-fake-geteuid.json`.
- `nsjail-json-seccomp.patch`: only the JSON `seccompString` changes.
- Source archives retain their upstream license files. They are sufficient for the build without downloading repository code.

## Reproduce

Use a disposable **x86_64 Linux** validation host (the runtime harness is architecture-specific) with the privileges required by the supplied nsjail configuration. This runs nsjail and its existing mount/network-namespace setup; it does not change host security settings. The tested host was Ubuntu 24.04 under WSL2, x86_64, glibc 2.39.

Required build/runtime tools: bash, GNU make, GCC/G++, flex, bison, protobuf compiler and development headers, libnl-route-3 development headers, pkg-config, git, Python 3, tar, and GNU coreutils. On Ubuntu the relevant packages include `build-essential flex bison protobuf-compiler libprotobuf-dev libnl-route-3-dev pkg-config git python3`.

From the extracted bundle:

```sh
bash run.sh
```

In WSL, invoke the same command using the bundle's `/mnt/c/...` path. The script creates a unique native `/tmp/nsjail-validation.*` build directory and a unique `results/run-*` result directory. It does not overwrite prior results. Temporary build directories are retained for inspection; WSL may discard them between sessions.

Exit zero means every scheduled check passed. A nonzero exit is intentional when any policy/integration/diagnostic check fails. `runner.exitcode` records the actual result; prerequisite/build failures stop execution and must not be interpreted as executed tests.

## Code-to-evidence map

| Check | Code | Evidence inside each result directory |
|---|---|---|
| Exact inputs, non-policy equality, patch apply/reverse | `run.sh` | `environment.txt`, `runner.stdout.txt`, `runner.exitcode` |
| nsjail/Kafel build | `run.sh` | `build.command.txt`, `build.stdout.txt`, `build.stderr.txt`, `build.exitcode`, `binary.sha256` |
| clone3 all-ABI compile and exact/adjacent syscall decisions | `clone3_arch_test.c` | `clone3.command.txt`, stdout/stderr and exitcode |
| Policy harness build | `run.sh`, `validate_policy.c` | `policy-build.command.txt`, separate stdout/stderr and exitcode |
| Eight architecture compile comparison; 10,240 synthetic x86_64 decisions; normal process/thread smoke under the patched filter | `validate_policy.c` | `policy.command.txt`, `policy.stdout.txt`, `policy.stderr.txt`, `policy.exitcode` |
| Exact default config, both mount APIs, EOF and ordinary workload | `run.sh`, `normal-workload.sh` | `results.tsv`, `baseline-*` and `patched-*` command/stdout/stderr/exitcode files |
| Explicit executable/argument overrides for diagnosis | `run.sh` | `*-diagnostic_true.*`, `*-diagnostic_bash.*` |

Policy input text is regenerated from JSON with LF line endings, matching nsjail's joining of `seccompString` entries. Synthetic namespace-policy cases are not executed as live system calls. The ordinary-workload test requires both its Python and shell completion markers as well as exit zero. Child stdout/stderr are captured through pipes because the JSON sets `rlimitFsize` to zero; result files are written by the parent after child exit.

Architecture compilation is not runtime testing. The filter differential covers syscall numbers 0–1023 and ten argument-0 values on x86_64; it is sampled coverage. The live filter smoke tests only the patched filter in a short-lived child. Diagnostic executable overrides are not exact-default configuration passes.

## Recorded results and publication

`prior-full-config-run/` preserves the preceding actual full-config run, with eight failures. Its old `build.log` combines stdout/stderr. A separate diagnostic attempt could not find a WSL temporary build directory and executed no tests; it is not counted here. The older hand-transcribed policy summary is deliberately not used as raw evidence.

The `results/` directory contains fresh captures from this bundled runner. See `RECORDED-RESULTS.md` for the selected run and exact classifications. The old-mount default config passes on baseline and patched; the experimental new-mount path fails on both before exec. `SHA256SUMS` covers all bundled files except itself; it is generated after capturing results. Check it with `sha256sum -c SHA256SUMS` before a new run.

The archive and PR text are local deliverables, not public uploads. Upload the archive to the PR discussion and replace the attachment label in the draft with the actual resulting link. Do not claim a public verification link exists before upload.
