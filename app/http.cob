*> Request parsing, response headers and HTML escaping.
identification division.
program-id. read-request.
data division.
working-storage section.
01  uri                 pic x(400).
01  cookies             pic x(2000).
01  text-length         pic x(10).
01  cookie-pos          pic 9(4).
01  i                   pic 9(4).
01  is-valid               pic x.
01  offset              pic 9(6).
01  c-fd                usage binary-long value 0.
01  c-want              usage binary-double.
01  c-got               usage binary-long.
copy "common.cpy".
copy "form.cpy".
procedure division.
    accept req-method from environment "REQUEST_METHOD"
    move spaces to uri req-path req-query
    accept uri from environment "REQUEST_URI"
    unstring uri delimited by "?" into req-path req-query

    move spaces to cookies learner-id
    accept cookies from environment "HTTP_COOKIE"
    move 0 to cookie-pos
    inspect cookies tallying cookie-pos for characters before initial "cid="
    move "N" to is-valid
    if cookie-pos < 1900
        move cookies(cookie-pos + 5:36) to learner-id
        move "Y" to is-valid
        perform varying i from 1 by 1 until i > 36
            if not (learner-id(i:1) = "-" or (learner-id(i:1) >= "0" and <= "9")
                    or (learner-id(i:1) >= "a" and <= "f"))
                move "N" to is-valid
            end-if
        end-perform
    end-if
    move "N" to new-learner
    if is-valid = "N"
        move spaces to learner-id
        call "read-first-line" using "/proc/sys/kernel/random/uuid" learner-id
        move "Y" to new-learner
    end-if

    move 0 to body-len
    move spaces to text-length
    accept text-length from environment "CONTENT_LENGTH"
    if req-method = "POST" and text-length not = spaces
        if function numval(text-length) > 100000
            call "fail-page" using "413 Content Too Large" "N&#7897;i dung g&#7917;i l&ecirc;n qu&aacute; l&#7899;n."
            stop run
        end-if
        move function numval(text-length) to body-len
        move 1 to offset
        perform until offset > body-len
            compute c-want = body-len - offset + 1
            call "read" using by value c-fd by reference body-text(offset:)
                by value c-want returning c-got
            if c-got <= 0
                exit perform
            end-if
            add c-got to offset
        end-perform
        compute body-len = offset - 1
    end-if
    goback.
end program read-request.

*> Decodes the form field named field-name into field-value / field-len.
identification division.
program-id. form-field.
data division.
working-storage section.
01  i                   pic 9(6).
01  j                   pic 9(6).
01  name-len            pic 99.
01  cur-char                  pic x.
01  code-point          pic 9(3).
01  hex-digits          pic x(16) value "0123456789ABCDEF".
01  h                   pic 99.
01  k                   pic 9.
copy "form.cpy".
procedure division.
    move 0 to field-len
    move spaces to field-value
    move function length(function trim(field-name)) to name-len
    perform varying i from 1 by 1 until i > body-len
        if (i = 1 or body-text(i - 1:1) = "&")
                and i + name-len <= body-len
                and body-text(i:name-len) = field-name(1:name-len)
                and body-text(i + name-len:1) = "="
            compute j = i + name-len + 1
            perform decode-value
            exit perform
        end-if
    end-perform
    goback.

decode-value.
    perform until j > body-len or body-text(j:1) = "&" or field-len >= 30000
        move body-text(j:1) to cur-char
        if cur-char = "+"
            move space to cur-char
        end-if
        if cur-char = "%" and j + 2 <= body-len
            move 0 to code-point
            perform varying k from 1 by 1 until k > 2
                perform varying h from 1 by 1 until h > 16
                    if function upper-case(body-text(j + k:1)) = hex-digits(h:1)
                        compute code-point = code-point * 16 + h - 1
                    end-if
                end-perform
            end-perform
            move function char(code-point + 1) to cur-char
            add 2 to j
        end-if
        if cur-char not = x"0D" and cur-char not = x"00"
            add 1 to field-len
            move cur-char to field-value(field-len:1)
        end-if
        add 1 to j
    end-perform.
end program form-field.

identification division.
program-id. send-headers.
data division.
working-storage section.
copy "common.cpy".
linkage section.
01  status-text         pic x any length.
procedure division using status-text.
    display "Status: " status-text
    display "Content-Type: text/html; charset=utf-8"
    display "Cache-Control: no-store"
    display "X-Content-Type-Options: nosniff"
    display "Content-Security-Policy: default-src 'self'; frame-ancestors 'none'; form-action 'self'"
    if new-learner = "Y"
        display "Set-Cookie: cid=" learner-id "; Path=/; Max-Age=31536000; HttpOnly; SameSite=Lax"
    end-if
    display x"0A" with no advancing
    goback.
end program send-headers.

identification division.
program-id. redirect.
data division.
working-storage section.
copy "common.cpy".
linkage section.
01  location-url        pic x any length.
procedure division using location-url.
    display "Status: 303 See Other"
    display "Location: " function trim(location-url)
    if new-learner = "Y"
        display "Set-Cookie: cid=" learner-id "; Path=/; Max-Age=31536000; HttpOnly; SameSite=Lax"
    end-if
    display x"0A" with no advancing
    goback.
end program redirect.

*> Writes text with HTML special characters escaped.
identification division.
program-id. esc.
data division.
working-storage section.
01  i                   pic 9(6).
01  start-pos           pic 9(6).
01  total               pic 9(6).
linkage section.
01  in-text             pic x any length.
01  in-len              pic 9(6).
procedure division using in-text optional in-len.
    if in-len is omitted
        move function length(function trim(in-text trailing)) to total
        if in-text = spaces
            move 0 to total
        end-if
    else
        move in-len to total
    end-if
    move 1 to start-pos
    perform varying i from 1 by 1 until i > total
        evaluate in-text(i:1)
            when "&"
                perform flush-plain
                display "&amp;" with no advancing
            when "<"
                perform flush-plain
                display "&lt;" with no advancing
            when ">"
                perform flush-plain
                display "&gt;" with no advancing
            when '"'
                perform flush-plain
                display "&quot;" with no advancing
        end-evaluate
    end-perform
    if start-pos <= total
        display in-text(start-pos:total - start-pos + 1) with no advancing
    end-if
    goback.

flush-plain.
    if i > start-pos
        display in-text(start-pos:i - start-pos) with no advancing
    end-if
    compute start-pos = i + 1.
end program esc.
