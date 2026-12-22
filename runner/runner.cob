*> Code runner. socat starts one copy per connection.
*> Request on stdin:  <source line count> \n <source lines> <stdin lines>
*> The reply is printed by sandbox.sh.
identification division.
program-id. runner.
environment division.
input-output section.
file-control.
    select request assign to keyboard
        organization line sequential file status is request-status.
    select source-file assign to source-path organization line sequential.
    select input-file assign to input-path organization line sequential.
data division.
file section.
fd  request.
01  request-line            pic x(1024).
fd  source-file.
01  source-line             pic x(1024).
fd  input-file.
01  input-line              pic x(1024).
working-storage section.
01  request-status          pic xx.
01  source-count            pic 9(5).
01  line-number             pic 9(5) value 0.
01  job-template            pic x(32) value z"/tmp/job-XXXXXX".
01  job-dir                 pic x(15).
01  source-path             pic x(64).
01  input-path              pic x(64).
01  shell-line              pic x(200).
01  made                    usage pointer.
procedure division.
    call "mkdtemp" using job-template returning made
    if made = null
        stop run returning 1
    end-if
    move job-template(1:15) to job-dir
    string job-dir "/program.cbl" delimited by size into source-path
    string job-dir "/stdin.txt" delimited by size into input-path

    open input request
    read request
    if request-status(1:1) not = "0"
        stop run returning 1
    end-if
    move function numval(request-line) to source-count

    open output source-file
    open output input-file
    perform until request-status(1:1) not = "0"
        move spaces to request-line
        read request
        if request-status(1:1) = "0"
            add 1 to line-number
            if line-number <= source-count
                write source-line from request-line
            else
                write input-line from request-line
            end-if
        end-if
    end-perform
    close source-file input-file request

    string "/app/sandbox.sh " job-dir "; rm -rf " job-dir delimited by size into shell-line
    call "SYSTEM" using shell-line
    stop run returning 0.
