#!/usr/bin/env bash
# Defensive functionality checks only. Run on a disposable Linux validation host.
set -euo pipefail
bundle=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$bundle/results"
result=$(mktemp -d "$bundle/results/run-$(date -u +%Y%m%dT%H%M%SZ)-XXXXXX")
task_dir=''
finish() {
  rc=$?
  trap - EXIT
  printf '%s\n' "$rc" > "$result/runner.exitcode"
  printf 'Results: %s\n' "$result"
  exit "$rc"
}
trap finish EXIT
task_dir=$(mktemp -d /tmp/nsjail-validation.XXXXXX)
printf '%s\n' "$task_dir" > "$result/build-directory.txt"
exec > >(tee "$result/runner.stdout.txt") 2> >(tee "$result/runner.stderr.txt" >&2)
mkdir -p "$task_dir/source" "$task_dir/inputs"
{
  date -u +%FT%TZ
  uname -a
  id
  getconf GNU_LIBC_VERSION
  g++ --version
  protoc --version
  pkg-config --modversion protobuf libnl-route-3.0
  sha256sum "$bundle"/*.tar "$bundle"/*.json "$bundle"/*.c "$bundle"/*.sh "$bundle"/*.patch
} > "$result/environment.txt" 2>&1
tar -xf "$bundle/nsjail-baseline.tar" -C "$task_dir/source"
tar -xf "$bundle/kafel-source.tar" -C "$task_dir/source/kafel"
cmp "$task_dir/source/configs/bash-with-fake-geteuid.json" "$bundle/baseline.json"
cp "$bundle/baseline.json" "$bundle/patched.json" "$bundle/normal-workload.sh" "$task_dir/inputs/"
cp "$bundle/validate_policy.c" "$bundle/clone3_arch_test.c" "$task_dir/"
python3 - "$task_dir/inputs" <<'PY'
import json, pathlib, sys
p = pathlib.Path(sys.argv[1])
b = json.loads((p/'baseline.json').read_text())
a = json.loads((p/'patched.json').read_text())
assert {k:v for k,v in b.items() if k != 'seccompString'} == {k:v for k,v in a.items() if k != 'seccompString'}
for name, config in [('before',b),('after',a)]:
    (p/f'policy-{name}.txt').write_bytes(('\n'.join(config['seccompString'])+'\n').encode())
clone = [x.strip().rstrip(',') for x in a['seccompString'] if x.strip().startswith('clone3 ON ') or x.strip().startswith('SYSCALL[')]
(p/'clone3-policy.txt').write_text('ERRNO(38) { '+ ', '.join(clone) + ' } DEFAULT ALLOW\n')
print('JSON parse and unchanged non-policy fields: PASS')
PY
cd "$task_dir/source"
git apply --check "$bundle/nsjail-json-seccomp.patch"
git apply "$bundle/nsjail-json-seccomp.patch"
cmp configs/bash-with-fake-geteuid.json "$bundle/patched.json"
git apply --reverse "$bundle/nsjail-json-seccomp.patch"
cmp configs/bash-with-fake-geteuid.json "$bundle/baseline.json"
printf '%s\n' 'Patch apply/reverse and byte equality: PASS'
printf '%s\n' 'make -j2' > "$result/build.command.txt"
set +e
make -j2 > "$result/build.stdout.txt" 2> "$result/build.stderr.txt"
build_rc=$?
set -e
printf '%s\n' "$build_rc" > "$result/build.exitcode"
[[ $build_rc -eq 0 ]] || exit 2
sha256sum nsjail > "$result/binary.sha256"
compile=(gcc -O2 -Wall -Wextra -pthread -Ikafel/include -Ikafel/test/runner "$task_dir/validate_policy.c" kafel/test/runner/interpreter.c kafel/libkafel.a -o "$task_dir/validate_policy")
printf '%q ' "${compile[@]}" > "$result/policy-build.command.txt"
printf '\n' >> "$result/policy-build.command.txt"
set +e
"${compile[@]}" > "$result/policy-build.stdout.txt" 2> "$result/policy-build.stderr.txt"
compile_rc=$?
set -e
printf '%s\n' "$compile_rc" > "$result/policy-build.exitcode"
[[ $compile_rc -eq 0 ]] || exit 2
policy=(timeout --kill-after=2s 60s "$task_dir/validate_policy" "$task_dir/inputs/policy-before.txt" "$task_dir/inputs/policy-after.txt")
printf '%q ' "${policy[@]}" > "$result/policy.command.txt"
printf '\n' >> "$result/policy.command.txt"
set +e
"${policy[@]}" > "$result/policy.stdout.txt" 2> "$result/policy.stderr.txt"
policy_rc=$?
set -e
printf '%s\n' "$policy_rc" > "$result/policy.exitcode"
cat "$result/policy.stdout.txt"
clone_compile=(gcc -O2 -Wall -Wextra -Ikafel/include -Ikafel/test/runner "$task_dir/clone3_arch_test.c" kafel/test/runner/interpreter.c kafel/libkafel.a -o "$task_dir/clone3_arch_test")
printf '%q ' "${clone_compile[@]}" > "$result/clone3-build.command.txt"
printf '\n' >> "$result/clone3-build.command.txt"
set +e
"${clone_compile[@]}" > "$result/clone3-build.stdout.txt" 2> "$result/clone3-build.stderr.txt"
clone_build_rc=$?
set -e
printf '%s\n' "$clone_build_rc" > "$result/clone3-build.exitcode"
[[ $clone_build_rc -eq 0 ]] || exit 2
clone_cmd=(timeout --kill-after=2s 30s "$task_dir/clone3_arch_test" "$task_dir/inputs/clone3-policy.txt")
printf '%q ' "${clone_cmd[@]}" > "$result/clone3.command.txt"
printf '\n' >> "$result/clone3.command.txt"
set +e
"${clone_cmd[@]}" > "$result/clone3.stdout.txt" 2> "$result/clone3.stderr.txt"
clone_rc=$?
set -e
printf '%s\n' "$clone_rc" > "$result/clone3.exitcode"
cat "$result/clone3.stdout.txt"
failures=0
[[ $clone_rc -eq 0 ]] || failures=$((failures+1))
[[ $policy_rc -eq 0 ]] || failures=$((failures+1))
printf 'variant\tmount_api\tcase\texit_code\tmarker\n' > "$result/results.tsv"
run_case() {
  local variant=$1 api=$2 case_name=$3 name stdin_file rc marker
  name="$variant-$api-$case_name"
  local cmd=(./nsjail --config "$task_dir/inputs/$variant.json" --experimental_mnt "$api")
  stdin_file=/dev/null
  case "$case_name" in
    upstream_eof) cmd+=(-q -t 1) ;;
    normal_workload) stdin_file="$task_dir/inputs/normal-workload.sh" ;;
    diagnostic_true) cmd+=(--exec_file /bin/true -- /bin/true) ;;
    diagnostic_bash) cmd+=(--exec_file /bin/bash -- /bin/bash -s); stdin_file="$task_dir/inputs/normal-workload.sh" ;;
  esac
  printf 'timeout --kill-after=2s 20s ' > "$result/$name.command.txt"
  printf '%q ' "${cmd[@]}" >> "$result/$name.command.txt"
  printf '< %q\n' "$stdin_file" >> "$result/$name.command.txt"
  set +e
  python3 - "$result/$name" "$stdin_file" timeout --kill-after=2s 20s "${cmd[@]}" <<'PY'
import pathlib, subprocess, sys
prefix, input_path = sys.argv[1:3]
try:
    with open(input_path, 'rb') as source:
        result = subprocess.run(sys.argv[3:], stdin=source, stdout=subprocess.PIPE,
                                stderr=subprocess.PIPE, timeout=30)
    rc = result.returncode
    out, err = result.stdout, result.stderr
except subprocess.TimeoutExpired as exc:
    rc = 124
    out, err = exc.stdout or b'', exc.stderr or b''
pathlib.Path(prefix + '.stdout.txt').write_bytes(out)
pathlib.Path(prefix + '.stderr.txt').write_bytes(err)
raise SystemExit(rc if rc >= 0 else 128 - rc)
PY
  rc=$?
  set -e
  marker=not_required
  if [[ $case_name == normal_workload || $case_name == diagnostic_bash ]]; then
    marker=FAIL
    if grep -Fxq FULL_CONFIG_WORKLOAD_PASS "$result/$name.stdout.txt" && grep -Fxq PYTHON_THREAD_FORK_POSIX_SPAWN_PASS "$result/$name.stdout.txt"; then marker=PASS; fi
  fi
  printf '%s\n' "$rc" > "$result/$name.exitcode"
  printf '%s\t%s\t%s\t%s\t%s\n' "$variant" "$api" "$case_name" "$rc" "$marker" | tee -a "$result/results.tsv"
  if [[ $rc -ne 0 || $marker == FAIL ]]; then failures=$((failures+1)); fi
}
for variant in baseline patched; do
  for api in old new; do
    run_case "$variant" "$api" upstream_eof
    run_case "$variant" "$api" normal_workload
  done
  run_case "$variant" old diagnostic_true
  run_case "$variant" old diagnostic_bash
done
printf 'failed_checks=%d\n' "$failures"
[[ $failures -eq 0 ]]
