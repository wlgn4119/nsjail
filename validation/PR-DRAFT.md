Suggested title: Apply namespace restrictions to the ProtoJSON bash example

The namespace restrictions discussed in #374 and proposed for the TextProto examples in #457 should also cover configs/bash-with-fake-geteuid.json. This patch changes only that example's seccompString:

- Return EPERM for clone and unshare when CLONE_NEWUSER or CLONE_NEWNET is set.
- Return ENOSYS for clone3, whose pointed-to flags cannot be inspected by classic seccomp, permitting fallback in callers that support it.

Other configuration fields are unchanged. Calls without the restricted flags retain their policy behavior, except for clone3. Nested-namespace applications and clone3-only features may be affected. Existing capabilities remain; this is not a general network-isolation guarantee.

Validation at nsjail d86985bdfbf28669d56418ca09d99d994df70885 with pinned Kafel df38168919485d6dbc51cf69f440f08ef72d7fc8, on x86_64 Ubuntu 24.04/WSL2, glibc 2.39:

- Exact source build, JSON/non-policy equality, patch apply/reverse byte equality, and git diff --check pass.
- Both policies compile for x86_64, AArch64, RISC-V64 and M68K. Both fail on ARM, i386, MIPS and MIPS64; the baseline already references unsupported io_uring entries in this pinned table.
- 10,240 synthetic x86_64 syscall/argument checks pass. Ordinary fork/wait, pthread_create/join, posix_spawn and shell execution pass with the patched filter installed in an isolated child.
- **Full default-config validation is blocked:** baseline and patched both exit 139 with the old mount API and 255 with the new API, for EOF and normal-workload runs. New-mount logs show mandatory /etc/resolv.conf preparation failing at open_tree before execution. The old-path SIGSEGV cause is undetermined. Matching failures do not establish full compatibility.
- Diagnostic /bin/true overrides succeed for both variants with the old API; /bin/bash -s exits 1 without completion markers. These are not default-config passes.

Keep this PR as a draft pending successful full-config validation. Other-architecture runtime and universal application compatibility are not claimed.

Verification attachment: **nsjail-validation.zip**. Upload this archive and insert its actual attachment URL before posting; no public attachment has been uploaded. It contains pinned source archives, exact configs, run.sh, policy/workload code, SHA256SUMS, and raw logs. In results/run-20270101T141516Z-YUFTF9/, policy.stdout.txt and policy.exitcode substantiate policy checks; results.tsv and each case's command/stdout/stderr/exitcode files substantiate integration results. README.md maps checks to code and evidence.
