*> Home, dashboard, course list, roadmap and sources.
identification division.
program-id. home-page.
data division.
working-storage section.
01  d                   pic z9.
01  h                   pic zz9.
copy "common.cpy".
procedure division.
    call "page-start" using "Trang chủ" "home"
    move max-day to d
    move lesson-count to h
    display '<section class="hero"><p class="eyebrow">Học bằng cách viết code</p>'
    display '<h1>COBOL cấp tốc<br>trong <em>' function trim(d) ' ngày</em></h1>'
    display '<p class="lead">' function trim(h) ' giờ học, mỗi giờ một phần lý thuyết và một bài thực hành chạy ngay trên trình duyệt. Trang web này cũng được viết bằng COBOL.</p>'
    display '<p><a class="btn primary" href="/courses/cobol">Xem lộ trình</a> <a class="btn" href="/dashboard">Dashboard của tôi</a></p>'
    display '<pre class="sample"><code>       IDENTIFICATION DIVISION.' x"0A" '       PROGRAM-ID. HELLO.' x"0A" '       PROCEDURE DIVISION.' x"0A" '           DISPLAY "HELLO, WORLD!".' x"0A" '           STOP RUN.</code></pre></section>'
    display '<section class="grid three">'
    display '<div class="card"><h3>Lộ trình rõ ràng</h3><p>Chia theo ngày và giờ, biết chính xác hôm nay học gì.</p></div>'
    display '<div class="card"><h3>Lý thuyết có nguồn</h3><p>Giải thích bằng tiếng Việt, dẫn tới tài liệu GnuCOBOL, IBM và Open Mainframe Project.</p></div>'
    display '<div class="card"><h3>Thực hành thật</h3><p>Biên dịch bằng GnuCOBOL và chấm bài tự động.</p></div>'
    display '</section>'
    call "page-end"
    goback.
end program home-page.

identification division.
program-id. courses-page.
data division.
working-storage section.
01  n                   pic zz9.
01  m                   pic zz9.
01  d                   pic z9.
copy "common.cpy".
procedure division.
    call "page-start" using "Danh sách khóa học" "courses"
    move lesson-count to n
    move done-count to m
    move max-day to d
    display '<h1>Danh sách khóa học</h1><div class="grid two">'
    display '<a class="card course" href="/courses/cobol"><span class="tag">Người mới</span><h2>COBOL cấp tốc</h2>'
    display '<p>Từ Hello World đến chương trình xử lý file và báo cáo.</p>'
    display '<p class="muted">' function trim(d) ' ngày · ' function trim(n) ' giờ · đã xong ' function trim(m) '</p>'
    display '<progress value="' function trim(m) '" max="' function trim(n) '"></progress></a></div>'
    call "page-end"
    goback.
end program courses-page.

identification division.
program-id. dashboard-page.
data division.
working-storage section.
01  i                   pic 9(3).
01  r                   pic 9(5).
01  next-index          pic 9(3) value 0.
01  day-no              pic 99.
01  d                   pic z9.
01  last-day            pic z9.
01  day-total           pic 9(3).
01  day-done            pic 9(3).
01  days-done           pic 99 value 0.
01  streak              pic x(6) value "0".
01  percent             pic 9(3).
01  n                   pic zz9.
01  m                   pic zz9.
01  p                   pic zz9.
copy "common.cpy".
copy "db.cpy".
procedure division.
    move "with d as (select distinct (completed_at at time zone 'Asia/Ho_Chi_Minh')::date as day from progress where learner_id = $1), g as (select day, day + (row_number() over (order by day desc))::int as grp from d) select count(*) from g where grp = (select grp from g where day >= (now() at time zone 'Asia/Ho_Chi_Minh')::date - 1 order by day desc limit 1)" to db-sql
    move 1 to db-nparams
    move function concatenate(learner-id, x"00") to db-param(1)
    call "db-query"
    if db-rows > 0
        move 1 to db-row db-col
        call "db-get"
        move db-value(1:6) to streak
    end-if

    call "page-start" using "Dashboard" "dashboard"
    perform varying i from 1 by 1 until i > lesson-count
        if l-done(i) = spaces
            move i to next-index
            exit perform
        end-if
    end-perform
    perform varying day-no from 1 by 1 until day-no > max-day
        perform count-day
        if day-total > 0 and day-done = day-total
            add 1 to days-done
        end-if
    end-perform
    compute percent = done-count * 100 / lesson-count
    move percent to p
    move done-count to m
    move lesson-count to n

    display '<h1>Dashboard</h1><div class="grid four">'
    display '<div class="card stat"><span>Hoàn thành</span><strong>' function trim(p) '%</strong></div>'
    display '<div class="card stat"><span>Số giờ đã học</span><strong>' function trim(m) '<small>/' function trim(n) '</small></strong></div>'
    move days-done to m
    move max-day to last-day
    display '<div class="card stat"><span>Số ngày đã xong</span><strong>' function trim(m) '<small>/' function trim(last-day) '</small></strong></div>'
    display '<div class="card stat"><span>Chuỗi ngày học</span><strong>' function trim(streak) '</strong></div></div>'

    if next-index > 0
        display '<div class="card next"><div><span class="muted">Học tiếp · Ngày ' function trim(l-day-text(next-index)) ', giờ ' l-hour(next-index) '</span><h2>' with no advancing
        call "esc" using l-title(next-index) omitted
        display '</h2></div><a class="btn primary" href="/courses/cobol/' function trim(l-id(next-index)) '">Học tiếp →</a></div>'
    else
        display '<div class="card next"><h2>Bạn đã hoàn thành khóa học.</h2></div>'
    end-if

    display '<h2>Tiến độ theo ngày</h2><div class="card">'
    perform varying day-no from 1 by 1 until day-no > max-day
        perform count-day
        move day-done to m
        move day-total to n
        move day-no to d
        display '<div class="bar"><span>Ngày ' function trim(d) '</span><progress value="' function trim(m) '" max="' function trim(n) '"></progress><span>' function trim(m) '/' function trim(n) '</span></div>'
    end-perform
    display '</div><h2>Hoạt động gần đây</h2><div class="card">'
    move "select lesson_id, to_char(completed_at at time zone 'Asia/Ho_Chi_Minh', 'DD/MM HH24:MI'), case source when 'auto' then 'Đạt bài thực hành' else 'Tự đánh dấu' end from progress where learner_id = $1 order by completed_at desc limit 5" to db-sql
    move 1 to db-nparams
    move function concatenate(learner-id, x"00") to db-param(1)
    call "db-query"
    if db-rows = 0
        display '<p class="muted">Chưa có phần nào được hoàn thành.</p>'
    end-if
    perform varying r from 1 by 1 until r > db-rows
        move r to db-row
        move 1 to db-col
        call "db-get"
        perform varying i from 1 by 1 until i > lesson-count
            if l-id(i) = db-value(1:16)
                display '<div class="activity"><a href="/courses/cobol/' function trim(l-id(i)) '">' with no advancing
                call "esc" using l-title(i) omitted
                display '</a>' with no advancing
                exit perform
            end-if
        end-perform
        move 3 to db-col
        call "db-get"
        display '<span class="muted">' db-value(1:db-value-len) ' · ' with no advancing
        move 2 to db-col
        call "db-get"
        display db-value(1:db-value-len) '</span></div>'
    end-perform
    display '</div>'
    call "page-end"
    goback.

count-day.
    move 0 to day-total day-done
    perform varying i from 1 by 1 until i > lesson-count
        if l-day(i) = day-no
            add 1 to day-total
            if l-done(i) not = spaces
                add 1 to day-done
            end-if
        end-if
    end-perform.
end program dashboard-page.

identification division.
program-id. roadmap-page.
data division.
working-storage section.
01  i                   pic 9(3).
01  current-day         pic 99 value 0.
01  d                   pic z9.
01  n                   pic zz9.
01  m                   pic zz9.
copy "common.cpy".
procedure division.
    call "page-start" using "Lộ trình COBOL cấp tốc" "courses"
    move done-count to m
    move lesson-count to n
    move max-day to d
    display '<h1>Lộ trình COBOL cấp tốc</h1><p class="muted">' function trim(d) ' ngày, mỗi ngày 3 giờ. Đã xong ' function trim(m) '/' function trim(n) ' phần.</p>'
    display '<progress value="' function trim(m) '" max="' function trim(n) '"></progress><div class="timeline">'
    perform varying i from 1 by 1 until i > lesson-count
        if l-day(i) not = current-day
            if current-day > 0
                display '</ol></section>'
            end-if
            move l-day(i) to current-day
            move current-day to d
            display '<section><h2>Ngày ' function trim(d) '</h2><ol>'
        end-if
        if l-done(i) = spaces
            display '<li>' with no advancing
        else
            display '<li class="done">' with no advancing
        end-if
        display '<span class="hour">Giờ ' l-hour(i) '</span><a href="/courses/cobol/' function trim(l-id(i)) '"><strong>' with no advancing
        call "esc" using l-title(i) omitted
        display '</strong><span>' with no advancing
        call "esc" using l-summary(i) omitted
        display '</span></a>'
        display '<form method="post" action="/courses/cobol/' function trim(l-id(i)) '/toggle"><input type="hidden" name="back" value="roadmap">'
        if l-done(i) = spaces
            display '<button class="check" title="Đánh dấu hoàn thành">Đánh dấu xong</button></form></li>'
        else
            display '<button class="check on" title="Bỏ đánh dấu">✓ Đã xong</button></form></li>'
        end-if
    end-perform
    display '</ol></section></div>'
    call "page-end"
    goback.
end program roadmap-page.

identification division.
program-id. sources-page.
data division.
working-storage section.
01  i                   pic 9(3).
01  line-start          pic 9(5).
01  k                   pic 9(5).
01  url                 pic x(300).
01  label-text          pic x(300).
copy "common.cpy".
copy "sec.cpy".
procedure division.
    call "page-start" using "Tài liệu tham khảo" "sources"
    display '<h1>Tài liệu tham khảo</h1><p class="muted">Lý thuyết được biên soạn lại bằng tiếng Việt. Dưới đây là nguồn của từng phần học.</p>'
    perform varying i from 1 by 1 until i > lesson-count
        display '<div class="card"><h3>Ngày ' function trim(l-day-text(i)) ', giờ ' l-hour(i) ' · ' with no advancing
        call "esc" using l-title(i) omitted
        display '</h3>'
        move function concatenate("/app/content/cobol/", function trim(l-id(i)), ".lesson") to sec-file
        call "source-list"
        display '</div>'
    end-perform
    call "page-end"
    goback.
end program sources-page.

*> Renders the "@@sources" section of sec-file (one "url|label" per line).
identification division.
program-id. source-list.
data division.
working-storage section.
01  k                   pic 9(5).
01  start-pos           pic 9(5).
01  url                 pic x(300).
01  label-text          pic x(300).
copy "sec.cpy".
procedure division.
    move "sources" to sec-name
    move 1 to sec-nth
    call "load-section"
    display '<ul class="sources">'
    move 1 to start-pos
    perform varying k from 1 by 1 until k > sec-len
        if sec-text(k:1) = x"0A"
            if k > start-pos
                move spaces to url label-text
                unstring sec-text(start-pos:k - start-pos) delimited by "|" into url label-text
                display '<li><a href="' function trim(url) '" target="_blank" rel="noopener noreferrer">' function trim(label-text) '</a></li>'
            end-if
            compute start-pos = k + 1
        end-if
    end-perform
    display '</ul>'
    goback.
end program source-list.
