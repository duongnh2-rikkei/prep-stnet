#!/bin/bash
# Usage: sandbox.sh JOBDIR   (JOBDIR holds program.cbl and stdin.txt)
# Compiles and runs one program as a throwaway user. Prints:
#   status \n stdout-bytes \n stderr-bytes \n <stdout><stderr>
job=$1
out=$job/out; err=$job/err
: > "$out"; : > "$err"

reply() {
    printf '%s\n%s\n%s\n' "$1" "$(stat -c %s "$out")" "$(stat -c %s "$err")"
    cat "$out" "$err"
}

# One user id per concurrent run, so runs cannot see or signal each other.
uid=
for n in 0 1 2 3; do
    exec 9> "/tmp/slot-$n"
    if flock -n 9; then uid=$((20000 + n)); break; fi
done
if [ -z "$uid" ]; then
    exec 9> /tmp/slot-0
    if flock -w 20 9; then uid=20000; else reply BUSY; exit 0; fi
fi

as_user() { setpriv --reuid=$uid --regid=$uid --clear-groups --no-new-privs -- "$@"; }
cleanup() {
    as_user bash -c 'kill -9 -1' 2>/dev/null
    as_user bash -c "chmod -R u+rwX /tmp/run-$uid /dev/shm/* 2>/dev/null; find /tmp /dev/shm -mindepth 1 -user $uid -delete 2>/dev/null" 9>&-
}
trap cleanup EXIT
cleanup

dir=/tmp/run-$uid
as_user mkdir -m 700 "$dir" || { reply RUNTIME_ERROR; exit 0; }
as_user bash -c "cat > $dir/program.cbl" < "$job/program.cbl"

run() { # run SECONDS COMMAND...
    local seconds=$1; shift
    as_user env -i PATH=/usr/bin:/bin HOME=$dir TMPDIR=$dir LANG=C.UTF-8 \
        bash -c 'cd "$1" && shift && exec "$@"' bash "$dir" timeout -s KILL "$seconds" "$@" 9>&-
}

run 15 cobc -x -I /app/copy -o program program.cbl > /dev/null 2> "$err"
code=$?
if [ $code -ne 0 ]; then
    truncate -s '<32768' "$err"
    if [ $code -eq 137 ]; then reply TIMEOUT; else reply COMPILE_ERROR; fi
    exit 0
fi

: > "$err"
# The file size limit caps stdout and stderr (and any file the program writes).
run 5 prlimit --cpu=5 --fsize=65536 --nproc=32 -- ./program < "$job/stdin.txt" > "$out" 2> "$err"
code=$?
if [ "$(stat -c %s "$out")" -ge 65536 ] || [ "$(stat -c %s "$err")" -ge 65536 ] || [ $code -eq 153 ]; then
    reply OUTPUT_LIMIT
elif [ $code -eq 137 ] || [ $code -eq 152 ] || [ $code -eq 124 ]; then
    reply TIMEOUT
elif [ $code -ne 0 ]; then
    reply RUNTIME_ERROR
else
    reply OK
fi
