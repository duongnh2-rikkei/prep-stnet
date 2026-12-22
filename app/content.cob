*> Reads lesson files. A file is split by lines of the form "@@name";
*> sec-nth picks the n-th section with the requested name.
identification division.
program-id. load-section.
environment division.
input-output section.
file-control.
    select lesson-file assign to sec-file
        organization line sequential file status is file-status.
data division.
file section.
fd  lesson-file.
01  file-line           pic x(1024).
working-storage section.
01  file-status         pic xx.
01  inside              pic x.
01  seen                pic 99.
01  n                   pic 9(4).
copy "sec.cpy".
procedure division.
    move "N" to sec-found inside
    move 0 to sec-len seen
    move spaces to sec-text
    open input lesson-file
    if file-status(1:1) not = "0"
        goback
    end-if
    perform until file-status(1:1) not = "0"
        move spaces to file-line
        read lesson-file
        if file-status(1:1) = "0"
            if file-line(1:2) = "@@"
                move "N" to inside
                if file-line(3:16) = sec-name
                    add 1 to seen
                    if seen = sec-nth
                        move "Y" to inside sec-found
                    end-if
                end-if
            else
                if inside = "Y"
                    perform add-line
                end-if
            end-if
        end-if
    end-perform
    close lesson-file
    goback.

add-line.
    perform varying n from 1024 by -1 until n = 0
        if file-line(n:1) not = space
            exit perform
        end-if
    end-perform
    if sec-len + n + 1 <= 30000
        if n > 0
            move file-line(1:n) to sec-text(sec-len + 1:n)
            add n to sec-len
        end-if
        add 1 to sec-len
        move x"0A" to sec-text(sec-len:1)
    end-if.
end program load-section.

*> Loads the lesson list of the COBOL course and this learner's progress.
identification division.
program-id. load-course.
environment division.
input-output section.
file-control.
    select course-file assign to "/app/content/cobol/course.dat"
        organization line sequential file status is file-status.
data division.
file section.
fd  course-file.
01  course-line         pic x(600).
working-storage section.
01  file-status         pic xx.
01  i                   pic 9(3).
01  r                   pic 9(5).
01  day-edit            pic z9.
copy "common.cpy".
copy "db.cpy".
procedure division.
    move 0 to lesson-count done-count max-day
    open input course-file
    perform until file-status(1:1) not = "0"
        move spaces to course-line
        read course-file
        if file-status(1:1) = "0" and course-line not = spaces
            add 1 to lesson-count
            move spaces to l-done(lesson-count)
            unstring course-line delimited by "|" into
                l-id(lesson-count) l-day(lesson-count) l-hour(lesson-count)
                l-title(lesson-count) l-summary(lesson-count)
            move l-day(lesson-count) to day-edit
            move function trim(day-edit) to l-day-text(lesson-count)
            if l-day(lesson-count) > max-day
                move l-day(lesson-count) to max-day
            end-if
        end-if
    end-perform
    close course-file

    move "select lesson_id, source from progress where learner_id = $1 and course_id = 'cobol'" to db-sql
    move 1 to db-nparams
    move function concatenate(learner-id, x"00") to db-param(1)
    call "db-query"
    perform varying r from 1 by 1 until r > db-rows
        move r to db-row
        move 1 to db-col
        call "db-get"
        perform varying i from 1 by 1 until i > lesson-count
            if l-id(i) = db-value(1:16)
                move 2 to db-col
                call "db-get"
                move db-value(1:6) to l-done(i)
                add 1 to done-count
                exit perform
            end-if
        end-perform
    end-perform
    goback.
end program load-course.
