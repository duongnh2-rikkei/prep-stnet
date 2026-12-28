*> Sends a program to the runner container over its Unix socket.
identification division.
program-id. run-code.
data division.
working-storage section.
01  dir-template        pic x(32) value z"/tmp/web-XXXXXX".
01  work-dir            pic x(15).
01  made                usage pointer.
01  request-len         pic 9(6).
01  request             pic x(40000).
01  response-len        pic 9(6).
01  response            pic x(140000).
01  source-lines        pic 9(5).
01  count-text          pic z(4)9.
01  i                   pic 9(6).
01  scan-pos                 pic 9(6).
01  line-end            pic 9(6).
01  header-line         pic x(20).
01  out-size            pic 9(6).
01  err-size            pic 9(6).
01  file-handle              usage pointer.
01  path-z              pic x(64).
01  c-one               usage binary-double value 1.
01  c-size              usage binary-double.
01  c-read              usage binary-double.
01  shell-line          pic x(300).
copy "result.cpy".
linkage section.
01  code-text           pic x any length.
01  code-len            pic 9(6).
01  input-text          pic x any length.
01  input-len           pic 9(6).
procedure division using code-text code-len input-text input-len.
    move "UNAVAILABLE" to res-status
    move 0 to res-out-len res-err-len
    move spaces to res-out res-err

    move z"/tmp/web-XXXXXX" to dir-template
    call "mkdtemp" using dir-template returning made
    if made = null
        goback
    end-if
    move dir-template(1:15) to work-dir
    perform build-request
    perform write-request
    string "socat -t 45 - UNIX-CONNECT:/ipc/runner.sock < " work-dir "/req > " work-dir "/res"
        delimited by size into shell-line
    call "SYSTEM" using shell-line
    perform read-response
    move spaces to shell-line
    string "rm -rf " work-dir delimited by size into shell-line
    call "SYSTEM" using shell-line
    move 0 to return-code
    perform parse-response
    goback.

build-request.
    move 0 to source-lines
    perform varying i from 1 by 1 until i > code-len
        if code-text(i:1) = x"0A"
            add 1 to source-lines
        end-if
    end-perform
    if code-len = 0 or code-text(code-len:1) not = x"0A"
        add 1 to source-lines
    end-if
    move source-lines to count-text
    move 1 to scan-pos
    string function trim(count-text) x"0A" delimited by size into request with pointer scan-pos
    if code-len > 0
        string code-text(1:code-len) delimited by size into request with pointer scan-pos
    end-if
    if code-len = 0 or code-text(code-len:1) not = x"0A"
        string x"0A" delimited by size into request with pointer scan-pos
    end-if
    if input-len > 0
        string input-text(1:input-len) x"0A" delimited by size into request with pointer scan-pos
    end-if
    compute request-len = scan-pos - 1.

write-request.
    move spaces to path-z
    string work-dir "/req" x"00" delimited by size into path-z
    call "fopen" using path-z z"w" returning file-handle
    move request-len to c-size
    call "fwrite" using request by value c-one by value c-size by value file-handle
    call "fclose" using by value file-handle.

read-response.
    move 0 to response-len
    move spaces to path-z
    string work-dir "/res" x"00" delimited by size into path-z
    call "fopen" using path-z z"r" returning file-handle
    if file-handle not = null
        move 140000 to c-size
        call "fread" using response by value c-one by value c-size by value file-handle
            returning c-read
        move c-read to response-len
        call "fclose" using by value file-handle
    end-if.

parse-response.
    if response-len = 0
        exit paragraph
    end-if
    move 1 to scan-pos
    perform next-line
    move header-line to res-status
    perform next-line
    move function numval(header-line) to out-size
    perform next-line
    move function numval(header-line) to err-size
    if out-size > 70000
        move 70000 to out-size
    end-if
    if err-size > 70000
        move 70000 to err-size
    end-if
    if out-size > 0
        move response(scan-pos:out-size) to res-out
    end-if
    move out-size to res-out-len
    add out-size to scan-pos
    if err-size > 0
        move response(scan-pos:err-size) to res-err
    end-if
    move err-size to res-err-len.

next-line.
    move spaces to header-line
    perform varying line-end from scan-pos by 1
            until line-end > response-len or response(line-end:1) = x"0A"
        continue
    end-perform
    if line-end > scan-pos and line-end - scan-pos <= 20
        move response(scan-pos:line-end - scan-pos) to header-line
    end-if
    compute scan-pos = line-end + 1.
end program run-code.

*> Drops trailing spaces on every line, CR characters and trailing blank lines.
identification division.
program-id. normalize.
data division.
working-storage section.
01  i                   pic 9(6).
01  n                   pic 9(6).
01  clean               pic x(70000).
linkage section.
01  buffer              pic x any length.
01  buffer-len          pic 9(6).
procedure division using buffer buffer-len.
    move 0 to n
    perform varying i from 1 by 1 until i > buffer-len
        evaluate buffer(i:1)
            when x"0D"
                continue
            when x"0A"
                perform trim-spaces
                add 1 to n
                move x"0A" to clean(n:1)
            when other
                add 1 to n
                move buffer(i:1) to clean(n:1)
        end-evaluate
    end-perform
    perform until n = 0 or (clean(n:1) not = space and clean(n:1) not = x"0A")
        subtract 1 from n
    end-perform
    if n > 0
        move clean(1:n) to buffer(1:n)
    end-if
    move n to buffer-len
    goback.

trim-spaces.
    perform until n = 0 or clean(n:1) not = space
        subtract 1 from n
    end-perform.
end program normalize.
