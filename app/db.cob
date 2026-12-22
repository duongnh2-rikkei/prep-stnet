*> PostgreSQL access through libpq. Values are always sent as
*> parameters ($1, $2, ...), never concatenated into the SQL.
identification division.
program-id. db-query.
data division.
working-storage section.
01  conn                usage pointer value null.
01  result              usage pointer value null.
01  null-ptr            usage pointer value null.
01  value-ptrs.
    05  value-ptr       usage pointer occurs 4 times.
01  conninfo            pic x(400).
01  c-int               usage binary-long.
01  c-nparams           usage binary-long.
01  c-zero              usage binary-long value 0.
01  c-row               usage binary-long.
01  c-col               usage binary-long.
01  str-ptr             usage pointer.
01  str-len             usage binary-long.
01  i                   pic 9.
01  conninfo-status     pic xx.
copy "db.cpy".
linkage section.
01  c-string            pic x(30000).
procedure division.
    move "N" to db-ok
    move 0 to db-rows
    if conn = null
        perform connect-db
    end-if
    if result not = null
        call "PQclear" using by value result
        set result to null
    end-if
    perform varying i from 1 by 1 until i > 4
        set value-ptr(i) to address of db-param(i)
    end-perform
    move db-nparams to c-nparams
    move function concatenate(function trim(db-sql), x"00") to db-sql
    call "PQexecParams" using
        by value conn
        by reference db-sql
        by value c-nparams
        by value null-ptr
        by reference value-ptrs
        by value null-ptr
        by value null-ptr
        by value c-zero
        returning result
    end-call
    call "PQresultStatus" using by value result returning c-int
    evaluate c-int
        when 1
            move "Y" to db-ok
        when 2
            move "Y" to db-ok
            call "PQntuples" using by value result returning c-int
            move c-int to db-rows
        when other
            call "PQerrorMessage" using by value conn returning str-ptr
            perform report-error
    end-evaluate
    goback.

*> Reads column db-col of row db-row (both start at 1) into db-value.
entry "db-get".
    move spaces to db-value
    compute c-row = db-row - 1
    compute c-col = db-col - 1
    call "PQgetvalue" using by value result by value c-row by value c-col
        returning str-ptr
    call "strlen" using by value str-ptr returning str-len
    if str-len > 30000
        move 30000 to str-len
    end-if
    move str-len to db-value-len
    if str-len > 0
        set address of c-string to str-ptr
        move c-string(1:str-len) to db-value
    end-if
    goback.

connect-db.
    move spaces to conninfo
    call "read-first-line" using "/tmp/db.conninfo" conninfo
    move function concatenate(function trim(conninfo), x"00") to conninfo
    call "PQconnectdb" using by reference conninfo returning conn
    call "PQstatus" using by value conn returning c-int
    if c-int not = 0
        call "PQerrorMessage" using by value conn returning str-ptr
        perform report-error
        call "fail-page" using "503 Service Unavailable"
            "Kh&ocirc;ng k&#7871;t n&#7889;i &#273;&#432;&#7907;c c&#417; s&#7903; d&#7919; li&#7879;u."
        stop run
    end-if.

report-error.
    call "strlen" using by value str-ptr returning str-len
    if str-len > 0
        set address of c-string to str-ptr
        display "db error: " c-string(1:str-len) upon syserr
    end-if.
end program db-query.

identification division.
program-id. read-first-line.
environment division.
input-output section.
file-control.
    select text-file assign to path-name
        organization line sequential file status is text-status.
data division.
file section.
fd  text-file.
01  text-line           pic x(400).
working-storage section.
01  path-name           pic x(200).
01  text-status         pic xx.
linkage section.
01  in-path             pic x any length.
01  out-line            pic x any length.
procedure division using in-path out-line.
    move in-path to path-name
    open input text-file
    if text-status(1:1) = "0"
        read text-file
        if text-status(1:1) = "0"
            move text-line to out-line
        end-if
        close text-file
    end-if
    goback.
end program read-first-line.
