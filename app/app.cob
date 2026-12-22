*> CGI entry point: one process per request.
identification division.
program-id. codehoc.
data division.
working-storage section.
01  part-1              pic x(32).
01  part-2              pic x(32).
01  part-3              pic x(32).
01  part-4              pic x(32).
01  part-5              pic x(32).
01  origin              pic x(200).
01  host-name           pic x(200).
01  lesson-index        pic 9(3).
01  i                   pic 9(3).
copy "common.cpy".
procedure division.
    call "read-request"

    if req-method = "POST"
        move spaces to origin host-name
        accept origin from environment "HTTP_ORIGIN"
        accept host-name from environment "HTTP_HOST"
        if origin not = spaces
                and origin not = function concatenate("http://", function trim(host-name))
                and origin not = function concatenate("https://", function trim(host-name))
            call "fail-page" using "403 Forbidden" "Yêu cầu đến từ trang khác bị từ chối."
            stop run
        end-if
    end-if

    move spaces to part-1 part-2 part-3 part-4 part-5
    unstring req-path(2:199) delimited by "/" into part-1 part-2 part-3 part-4 part-5

    evaluate true
        when part-1 = spaces
            call "load-course"
            call "home-page"
        when part-1 = "dashboard" and part-2 = spaces
            call "load-course"
            call "dashboard-page"
        when part-1 = "courses" and part-2 = spaces
            call "load-course"
            call "courses-page"
        when part-1 = "sources" and part-2 = spaces
            call "load-course"
            call "sources-page"
        when part-1 = "courses" and part-2 = "cobol" and part-3 = spaces
            call "load-course"
            call "roadmap-page"
        when part-1 = "courses" and part-2 = "cobol" and part-5 = spaces
            call "load-course"
            perform find-lesson
            evaluate true
                when lesson-index = 0
                    perform not-found
                when req-method = "GET" and part-4 = spaces
                    call "lesson-page" using lesson-index
                when req-method = "POST" and part-4 = "practice"
                    call "practice-action" using lesson-index
                when req-method = "POST" and part-4 = "toggle"
                    call "toggle-action" using lesson-index
                when other
                    perform not-found
            end-evaluate
        when other
            perform not-found
    end-evaluate
    stop run.

*> Only ids listed in course.dat are accepted, so paths cannot be forged.
find-lesson.
    move 0 to lesson-index
    perform varying i from 1 by 1 until i > lesson-count
        if part-3 = l-id(i)
            move i to lesson-index
            exit perform
        end-if
    end-perform.

not-found.
    call "fail-page" using "404 Not Found" "Không tìm thấy trang.".
end program codehoc.
