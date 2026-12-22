#!/bin/bash
# End-to-end tests against the running site (content, progress, security, sandbox).
B=http://web
pass=0; fail=0
ok()   { pass=$((pass+1)); }
bad()  { fail=$((fail+1)); echo "FAIL: $1"; }
has()  { case "$1" in *"$2"*) ok;; *) bad "$3 (missing: $2)";; esac; }
hasnt(){ case "$1" in *"$2"*) bad "$3 (unexpected: $2)";; *) ok;; esac; }
status() { curl -s -o /dev/null -w '%{http_code}' "$@"; }
is()   { [ "$1" = "$2" ] && ok || bad "$3 (got $1, want $2)"; }

jar=$(mktemp); tmp=$(mktemp -d)
get()  { curl -s -b "$jar" -c "$jar" "$B$1"; }
# act LESSON ACTION CODEFILE [STDINFILE]
act()  { curl -s -b "$jar" -c "$jar" --data-urlencode "action=$2" --data-urlencode "code@$3" \
           --data-urlencode "stdin@${4:-/dev/null}" "$B/courses/cobol/$1/practice"; }
section() { awk -v n="@@$2" '/^@@/{on=($0==n && !done); if(on)done=1; next} on' "/app/content/cobol/$1.lesson"; }

echo "== pages"
for p in / /dashboard /courses /courses/cobol /sources /courses/cobol/d1h1 "/courses/cobol/d1h1?tab=practice" /static/style.css /static/editor.js; do
    is "$(status "$B$p")" 200 "GET $p"
done
for p in /nope /courses/java /courses/cobol/d9h9 "/courses/cobol/..%2F..%2Fetc" /courses/cobol/d1h1/x/y; do
    is "$(status "$B$p")" 404 "GET $p"
done
get / >/dev/null

echo "== content: examples run, solutions pass, starters do not"
ids=$(cut -d'|' -f1 /app/content/cobol/course.dat)
total=$(echo "$ids" | wc -l)
is "$total" 30 "lesson count"
for id in $ids; do
    theory=$(get "/courses/cobol/$id")
    has "$theory" 'class="sources"' "$id theory has sources"
    has "$theory" '<li><a href="https://' "$id source link"
    for s in example starter solution; do section $id $s > "$tmp/$s"; done
    section $id example-stdin > "$tmp/in"
    has "$(act $id run "$tmp/example" "$tmp/in")" 'Chạy thành công' "$id example runs"
    has "$(act $id submit "$tmp/starter")" 'Chưa đạt' "$id starter does not pass"
    r=$(act $id submit "$tmp/solution")
    has "$r" '✓ Đạt' "$id solution passes"
    [[ $r == *'✓ Đạt'* ]] || echo "$r" | sed -n '/id="result"/,/<\/section>/p'
    awk 'length($0) > 72 { exit 1 }' "$tmp/solution" "$tmp/starter" "$tmp/example" && ok || bad "$id line over column 72"
done

echo "== progress"
has "$(get /dashboard)" '<strong>100%</strong>' "all passed"
loc=$(curl -s -o /dev/null -w '%{redirect_url}' -b "$jar" -d back=roadmap "$B/courses/cobol/d1h1/toggle")
is "$loc" "$B/courses/cobol" "toggle redirects to roadmap"
has "$(get /courses/cobol)" "Đã xong $((total-1))/$total" "unmark"
curl -s -o /dev/null -b "$jar" -d back=theory "$B/courses/cobol/d1h1/toggle"
has "$(get /courses/cobol)" "Đã xong $total/$total" "mark by hand"
has "$(get /dashboard)" 'Tự đánh dấu' "activity shows manual mark"
has "$(curl -s $B/courses/cobol)" "Đã xong 0/$total" "another learner starts empty"

echo "== drafts"
printf '      * MY DRAFT </textarea><script>alert(1)</script>\n'"      * ' OR 1=1; DROP TABLE progress;--\n" > "$tmp/evil"
act d1h1 run "$tmp/evil" >/dev/null
r=$(get "/courses/cobol/d1h1?tab=practice")
has "$r" 'MY DRAFT &lt;/textarea&gt;&lt;script&gt;' "draft saved and escaped"
hasnt "$r" '<script>alert' "no script injection"
has "$r" 'DROP TABLE progress' "quote stored literally"
has "$(get /dashboard)" '<strong>100%</strong>' "tables intact"
curl -s -o /dev/null -b "$jar" -d action=reset "$B/courses/cobol/d1h1/practice"
hasnt "$(get "/courses/cobol/d1h1?tab=practice")" 'MY DRAFT' "reset restores starter"

echo "== request checks"
is "$(status -H 'Origin: http://evil.example' -d back=roadmap "$B/courses/cobol/d1h1/toggle")" 403 "cross origin POST"
is "$(status "$B/courses/cobol/d1h1/toggle")" 404 "GET cannot toggle"
head -c 150000 /dev/zero | tr '\0' a > "$tmp/big"
is "$(status --data-binary "@$tmp/big" "$B/courses/cobol/d1h1/practice")" 413 "huge body"
head -c 25000 /dev/zero | tr '\0' a > "$tmp/long"
is "$(status -d action=run --data-urlencode "code@$tmp/long" "$B/courses/cobol/d1h1/practice")" 413 "code too long"
has "$(curl -s -D - -o /dev/null -H "Cookie: cid=x' or '1'='1" $B/)" 'Set-Cookie: cid=' "bad cookie replaced"

echo "== sandbox"
prog() { printf '       IDENTIFICATION DIVISION.\n       PROGRAM-ID. T.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 WS-I PIC 9 VALUE 0.\n       PROCEDURE DIVISION.\n'
         for s in "$@"; do printf '           %s\n' "$s"; done; printf '           STOP RUN.\n'; }
shell_prog() { local c=$1
    printf '       IDENTIFICATION DIVISION.\n       PROGRAM-ID. T.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 WS-CMD PIC X(400) VALUE SPACES.\n       PROCEDURE DIVISION.\n           STRING\n'
    for ((i=0; i<${#c}; i+=40)); do printf "               '%s'\n" "${c:i:40}"; done
    printf '               DELIMITED BY SIZE INTO WS-CMD.\n           CALL "SYSTEM" USING WS-CMD.\n           MOVE 0 TO RETURN-CODE.\n           STOP RUN.\n'; }
out() { act d1h1 run "$1" | sed -n '/id="result"/,/<\/section>/p'; }
sh_out() { shell_prog "$1" > "$tmp/p"; out "$tmp/p"; }

prog 'PERFORM UNTIL WS-I = 1' '    CONTINUE' 'END-PERFORM.' > "$tmp/p"
has "$(out "$tmp/p")" 'Quá thời gian' "infinite loop"
prog 'PERFORM UNTIL WS-I = 1' '    DISPLAY ALL "A"' 'END-PERFORM.' > "$tmp/p"
has "$(out "$tmp/p")" 'Output quá dài' "output flood"
echo '       THIS IS NOT COBOL.' > "$tmp/p"
has "$(out "$tmp/p")" 'Lỗi biên dịch' "compile error"
has "$(sh_out 'id -u')" '<pre>2000' "unprivileged user"
has "$(sh_out 'ls /sys/class/net | tr -d "\n"; echo .')" '<pre>lo.' "no network"
has "$(sh_out 'ls /ipc >/dev/null 2>&1 && echo OPEN || echo DENIED')" 'DENIED' "socket dir hidden"
has "$(sh_out 'touch /app/x 2>/dev/null && echo OPEN || echo DENIED')" 'DENIED' "read only fs"
sh_out 'echo x > /tmp/left; setsid sleep 60 >/dev/null 2>&1 &' >/dev/null
has "$(sh_out 'ls /tmp/left 2>/dev/null | wc -l')" '<pre>0' "no files left"
has "$(sh_out 'cat /proc/[0-9]*/comm 2>/dev/null | grep -c sleep')" '<pre>0' "no processes left"
sh_out 'kill -9 -1' >/dev/null
prog 'DISPLAY "STILL-ALIVE".' > "$tmp/p"
has "$(out "$tmp/p")" 'STILL-ALIVE' "runner survives"
for i in 1 2 3 4 5 6; do out "$tmp/p" > "$tmp/par$i" & done; wait
is "$(grep -l STILL-ALIVE "$tmp"/par* | wc -l)" 6 "six runs at once"

echo "passed=$pass failed=$fail"
[ $fail -eq 0 ]
