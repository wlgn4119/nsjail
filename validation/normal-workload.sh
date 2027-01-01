set -e
printf 'SHELL_STARTED\n'
/bin/true
(exit 0)
/usr/bin/python3 - <<'PY'
import os, threading
values = []
t = threading.Thread(target=lambda: values.append(1))
t.start()
t.join(timeout=5)
assert not t.is_alive() and values == [1]
pid = os.fork()
if pid == 0:
    os._exit(0)
assert os.waitpid(pid, 0)[1] == 0
pid = os.posix_spawn('/bin/true', ['/bin/true'], os.environ)
assert os.waitpid(pid, 0)[1] == 0
print('PYTHON_THREAD_FORK_POSIX_SPAWN_PASS', flush=True)
PY
printf 'FULL_CONFIG_WORKLOAD_PASS\n'
exit 0
