# ProtoJSON namespace policy validation evidence

This branch contains supporting evidence for the JSON-only policy patch. It is separate from the upstream PR branch.

**Policy checks passed; full default-configuration compatibility remains unverified because both baseline and patched configurations failed.**

- [Detailed report and raw-log links](validation/VALIDATION.md)
- [Reproduction instructions and evidence map](validation/README.md)
- [Runner](validation/run.sh), [policy harness](validation/validate_policy.c), [normal workload](validation/normal-workload.sh)
- [Raw policy output](validation/results/run-20270101T141516Z-YUFTF9/policy.stdout.txt)
- [Full configuration result table](validation/results/run-20270101T141516Z-YUFTF9/results.tsv)
- [Downloadable original bundle](nsjail-validation.zip)

The validation folder preserves the original local bundle, including its pre-publication PR draft and instructions. Those historical files do not indicate the publication status of this branch. The actual PR body links to this published evidence.

ZIP SHA256: f19f2a4e02e989edbd0e214890bb0be26813c42f77f9c4913da927cd992c31c0.
