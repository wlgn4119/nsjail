# Recorded execution

Selected fresh run: results/run-20270101T141516Z-YUFTF9/.

Build and policy harness exit 0; 10,240 synthetic checks and patched-filter normal smoke pass. Exact default config has eight failures: four exit 139 (old API), four exit 255 (new API). Diagnostic /bin/true exits 0 twice; /bin/bash -s exits 1 twice. Runner exits 1 with failed_checks=10.

See VALIDATION.md for interpretation and direct evidence links. No full-configuration compatibility claim is supported. Earlier full-config raw logs are preserved separately in prior-full-config-run/.
