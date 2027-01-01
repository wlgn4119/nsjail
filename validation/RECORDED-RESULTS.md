# Recorded execution

Selected final run: `results/run-20270101T150137Z-RgsBvP/`.

- clone3 ABI harness: exit 0. ARM, AArch64, x86, x86_64, RISC-V64, M68K use nr 435; MIPS o32 4435; MIPS64 n64 5435. All eight return ERRNO(38); adjacent numbers ALLOW.
- Full policy: AArch64, x86_64, RISC-V64, M68K compile on baseline and patched. ARM/i386/MIPS/MIPS64 both fail on pre-existing undefined io_uring_setup; the patched policy no longer has an undefined clone3 error.
- 10,240 synthetic x86_64 checks and patched-filter normal smoke pass.
- Complete old-mount config: baseline and patched both pass EOF and normal workload (4/4, exit 0, completion markers present).
- Experimental new-mount config: four failures, exit 255 before exec at mandatory /etc/resolv.conf open_tree EINVAL.
- Overall runner exit 1 due only to those four new-mount failures.

Earlier regular-file output capture violated `rlimitFsize=0`, triggering EFBIG/SIGXFSZ and false bash failures. The selected run uses pipes.
