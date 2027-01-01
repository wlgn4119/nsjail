# Recorded execution

Selected run: `results/run-20270101T144308Z-MlZ8xR/`, from the included pipe-capturing runner.

The exact default config with the old mount API passed for baseline and patched in both EOF and normal workload cases (all exit 0, both workload completion markers present). The experimental new API failed four cases before execution at mandatory `/etc/resolv.conf` `open_tree` with EINVAL. Policy harness exit 0; 10,240 synthetic checks and patched-filter normal smoke pass. Overall runner exit 1 because new API cases fail.

The previous failure was caused by harness stdout/stderr redirected to regular files under `rlimitFsize=0`; the system call trace recorded EFBIG/SIGXFSZ. Current runner uses pipes. The report links the raw evidence.
