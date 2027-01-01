# ProtoJSON namespace policy validation evidence

The configured default old-mount path passed for baseline and patched configs with the normal shell workload. The experimental new mount path fails before exec for both. `clone3` decisions are checked across all eight Kafel ABIs.

- [Validation report](validation/VALIDATION.md)
- [Reproduction and evidence map](validation/README.md)
- [Runner](validation/run.sh), [clone3 all-ABI test](validation/clone3_arch_test.c), [full-policy harness](validation/validate_policy.c)
- [Raw clone3 decisions](validation/results/run-20270101T150137Z-RgsBvP/clone3.stdout.txt)
- [Full-config result table](validation/results/run-20270101T150137Z-RgsBvP/results.tsv)
- [Downloadable ZIP](nsjail-validation.zip)

Prior runs remain for audit; the report identifies the selected, superseding pipe-captured run. Supporting evidence for [PR #536](https://github.com/google/nsjail/pull/536).

ZIP SHA256: 50bdaca0ad8a35f2a8314e51b49b3b85956b1abd2aaeb17762dfb36f3d85b712.
