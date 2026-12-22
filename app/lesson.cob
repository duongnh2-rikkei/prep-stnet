*> Lesson page, running and grading code, and marking lessons done.
identification division.
program-id. lesson-page.
data division.
working-storage section.
01  tab-name            pic x(8).
01  tab-count           pic 99.
copy "common.cpy".
linkage section.
01  idx                 pic 9(3).
procedure division using idx.
    move 0 to tab-count
    inspect req-query tallying tab-count for all "tab=practice"
    move "theory" to tab-name
    if tab-count > 0
        move "practice" to tab-name
    end-if
    call "render-lesson" using idx tab-name "none"
    goback.
end program lesson-page.

identification division.
program-id. render-lesson.
data division.
working-storage section.
01  cls-theory          pic x(8).
01  cls-practice        pic x(8).
01  base-url            pic x(40).
01  other-idx           pic 9(3).
01  example-code        pic x(8000).
01  example-len         pic 9(6).
01  stdin-len           pic 9(6).
01  stdin-text          pic x(2000).
01  code-len            pic 9(6).
01  code-text           pic x(30000).
copy "common.cpy".
copy "sec.cpy".
copy "db.cpy".
copy "form.cpy".
copy "result.cpy".
linkage section.
01  idx                 pic 9(3).
01  tab-name            pic x any length.
*> "none", "run" or "submit": which result block to show.
01  shown               pic x any length.
procedure division using idx tab-name shown.
    move function concatenate("/courses/cobol/", function trim(l-id(idx))) to base-url
    move function concatenate("/app/content/cobol/", function trim(l-id(idx)), ".lesson") to sec-file
    move 1 to sec-nth
    call "page-start" using l-title(idx) "courses"

    display '<p class="crumb"><a href="/courses/cobol">← Lộ trình</a> · Ngày ' function trim(l-day-text(idx)) ', giờ ' l-hour(idx) '</p>'
    display '<div class="title-row"><h1>' with no advancing
    call "esc" using l-title(idx) omitted
    display '</h1><form method="post" action="' function trim(base-url) '/toggle">'
    display '<input type="hidden" name="back" value="' function trim(tab-name) '">'
    if l-done(idx) = spaces
        display '<button class="check">Đánh dấu xong</button></form></div>'
    else
        display '<button class="check on" title="Bấm để bỏ đánh dấu">✓ Đã xong</button></form></div>'
    end-if

    move spaces to cls-theory cls-practice
    if tab-name = "practice"
        move "active" to cls-practice
    else
        move "active" to cls-theory
    end-if
    display '<div class="tabs"><a class="' function trim(cls-theory) '" href="' function trim(base-url) '?tab=theory">Lý thuyết</a>'
    display '<a class="' function trim(cls-practice) '" href="' function trim(base-url) '?tab=practice">Thực hành</a></div>'

    if tab-name = "practice"
        perform practice-tab
    else
        perform theory-tab
    end-if

    display '<nav class="pager">'
    if idx > 1
        compute other-idx = idx - 1
        display '<a class="btn" href="/courses/cobol/' function trim(l-id(other-idx)) '">← Phần trước</a>'
    else
        display '<span></span>'
    end-if
    if idx < lesson-count
        compute other-idx = idx + 1
        display '<a class="btn" href="/courses/cobol/' function trim(l-id(other-idx)) '">Phần tiếp →</a>'
    end-if
    display '</nav>'
    call "page-end"
    goback.

theory-tab.
    display '<article class="card theory">'
    move "theory" to sec-name
    call "load-section"
    if sec-len > 0
        display sec-text(1:sec-len)
    end-if
    display '</article><div class="card"><h3>Nguồn tham khảo</h3>'
    call "source-list"
    display '</div><p><a class="btn primary" href="' function trim(base-url) '?tab=practice">Sang phần thực hành →</a></p>'.

practice-tab.
    display '<div class="split"><section class="card"><h3>Đề bài</h3>'
    move "task" to sec-name
    call "load-section"
    if sec-len > 0
        display sec-text(1:sec-len)
    end-if
    move "example" to sec-name
    call "load-section"
    display '<details><summary>Xem ví dụ mẫu</summary><pre><code>' with no advancing
    move sec-len to example-len
    call "esc" using sec-text example-len
    display '</code></pre></details>'
    move "example-stdin" to sec-name
    call "load-section"
    if sec-len > 0
        move sec-len to stdin-len
        display '<p class="muted">Dữ liệu nhập mẫu cho ví dụ:</p><pre>' with no advancing
        call "esc" using sec-text stdin-len
        display '</pre>'
    end-if
    display '</section><section class="card">'

    *> Code to show: what was just posted, else the saved draft, else the starter.
    move 0 to code-len stdin-len
    move spaces to code-text stdin-text
    if shown = "none"
        move "select code from draft where learner_id = $1 and course_id = 'cobol' and lesson_id = $2" to db-sql
        move 2 to db-nparams
        move function concatenate(learner-id, x"00") to db-param(1)
        move function concatenate(function trim(l-id(idx)), x"00") to db-param(2)
        call "db-query"
        if db-rows > 0
            move 1 to db-row db-col
            call "db-get"
            move db-value to code-text
            move db-value-len to code-len
        else
            move "starter" to sec-name
            call "load-section"
            move sec-text to code-text
            move sec-len to code-len
        end-if
    else
        move "code" to field-name
        call "form-field"
        move field-value to code-text
        move field-len to code-len
        move "stdin" to field-name
        call "form-field"
        move field-value to stdin-text
        move field-len to stdin-len
    end-if

    display '<form method="post" action="' function trim(base-url) '/practice#result">'
    display '<label for="code">Mã nguồn COBOL</label>'
    display '<div class="editor"><textarea id="code" name="code" class="code" rows="18" wrap="off" spellcheck="false" maxlength="20000">'
    call "esc" using code-text code-len
    display '</textarea></div>'
    display '<label for="stdin">Dữ liệu nhập cho ACCEPT (mỗi dòng một giá trị)</label>'
    display '<textarea id="stdin" name="stdin" rows="3" spellcheck="false" maxlength="2000">' with no advancing
    call "esc" using stdin-text stdin-len
    display '</textarea><div class="actions">'
    display '<button class="btn" name="action" value="run">▶ Chạy</button>'
    display '<button class="btn primary" name="action" value="submit">Nộp bài</button>'
    display '<button class="btn ghost" name="action" value="reset">Làm lại từ đầu</button></div></form>'
    if shown not = "none"
        perform show-result
    end-if
    display '</section></div>'.

show-result.
    display '<div id="result" class="result">'
    if shown = "submit"
        if res-passed = "Y"
            display '<h3 class="ok">✓ Đạt ' res-passed-count '/' res-total ' bộ kiểm tra. Phần học đã được đánh dấu xong.</h3>'
        else
            display '<h3 class="bad">Chưa đạt (' res-passed-count '/' res-total ' bộ kiểm tra)</h3>'
        end-if
    end-if
    if shown = "run" or res-status not = "OK"
        evaluate res-status
            when "OK"            display '<h3 class="ok">Chạy thành công</h3>'
            when "COMPILE_ERROR" display '<h3 class="bad">Lỗi biên dịch</h3>'
            when "RUNTIME_ERROR" display '<h3 class="bad">Lỗi khi chạy</h3>'
            when "TIMEOUT"       display '<h3 class="bad">Quá thời gian (có thể bị lặp vô hạn)</h3>'
            when "OUTPUT_LIMIT"  display '<h3 class="bad">Output quá dài</h3>'
            when "BUSY"          display '<h3 class="bad">Hệ thống đang bận, hãy thử lại</h3>'
            when other           display '<h3 class="bad">Dịch vụ chạy code chưa sẵn sàng</h3>'
        end-evaluate
    end-if
    if res-err-len > 0
        display '<pre class="bad">' with no advancing
        call "esc" using res-err res-err-len
        display '</pre>'
    end-if
    if shown = "run"
        if res-out-len > 0
            display '<pre>' with no advancing
            call "esc" using res-out res-out-len
            display '</pre>'
        end-if
    else
        if res-passed not = "Y" and res-status not = "COMPILE_ERROR"
            if res-in-len > 0
                display '<h4>Dữ liệu nhập</h4><pre>' with no advancing
                call "esc" using res-in res-in-len
                display '</pre>'
            end-if
            display '<h4>Kết quả mong đợi</h4><pre>' with no advancing
            call "esc" using res-expected res-expected-len
            display '</pre><h4>Kết quả của bạn</h4><pre>' with no advancing
            call "esc" using res-out res-out-len
            display '</pre>'
        end-if
    end-if
    display '</div>'.
end program render-lesson.

identification division.
program-id. practice-action.
data division.
working-storage section.
01  action-name         pic x(8).
01  code-len            pic 9(6).
01  code-text           pic x(30000).
01  stdin-len           pic 9(6).
01  stdin-text          pic x(2000).
01  test-no             pic 99.
01  expected-len        pic 9(6).
01  expected-text       pic x(30000).
01  input-len           pic 9(6).
01  input-text          pic x(2000).
copy "common.cpy".
copy "sec.cpy".
copy "db.cpy".
copy "form.cpy".
copy "result.cpy".
linkage section.
01  idx                 pic 9(3).
procedure division using idx.
    move "action" to field-name
    call "form-field"
    move field-value(1:8) to action-name
    move "code" to field-name
    call "form-field"
    move field-value to code-text
    move field-len to code-len
    move "stdin" to field-name
    call "form-field"
    move field-value to stdin-text
    move field-len to stdin-len
    if code-len > 20000 or stdin-len > 2000
        call "fail-page" using "413 Content Too Large" "Code hoặc dữ liệu nhập quá dài."
        goback
    end-if

    move 2 to db-nparams
    move function concatenate(learner-id, x"00") to db-param(1)
    move function concatenate(function trim(l-id(idx)), x"00") to db-param(2)
    if action-name = "reset"
        move "delete from draft where learner_id = $1 and course_id = 'cobol' and lesson_id = $2" to db-sql
        call "db-query"
        call "redirect" using function concatenate("/courses/cobol/", function trim(l-id(idx)), "?tab=practice")
        goback
    end-if

    move "insert into draft (learner_id, course_id, lesson_id, code) values ($1, 'cobol', $2, $3) on conflict (learner_id, course_id, lesson_id) do update set code = excluded.code, updated_at = now()" to db-sql
    move 3 to db-nparams
    move x"00" to db-param(3)
    if code-len > 0
        move function concatenate(code-text(1:code-len), x"00") to db-param(3)
    end-if
    call "db-query"

    initialize result-area
    if action-name = "submit"
        perform grade
        call "render-lesson" using idx "practice" "submit"
    else
        move stdin-len to input-len
        move stdin-text to input-text
        call "run-code" using code-text code-len input-text input-len
        call "render-lesson" using idx "practice" "run"
    end-if
    goback.

grade.
    move "N" to res-passed
    move 0 to res-passed-count res-total
    move function concatenate("/app/content/cobol/", function trim(l-id(idx)), ".lesson") to sec-file
    move "test-out" to sec-name
    perform varying test-no from 1 by 1 until test-no > 20
        move test-no to sec-nth
        call "load-section"
        if sec-found = "N"
            exit perform
        end-if
        add 1 to res-total
    end-perform

    perform varying test-no from 1 by 1 until test-no > res-total
        move test-no to sec-nth
        move "test-in" to sec-name
        call "load-section"
        move sec-text to input-text
        move sec-len to input-len
        move "test-out" to sec-name
        call "load-section"
        move sec-text to expected-text
        move sec-len to expected-len
        call "normalize" using expected-text expected-len
        call "run-code" using code-text code-len input-text input-len
        call "normalize" using res-out res-out-len
        if res-status not = "OK" or res-out-len not = expected-len
                or (expected-len > 0 and res-out(1:expected-len) not = expected-text(1:expected-len))
            move input-text to res-in
            move input-len to res-in-len
            move expected-text to res-expected
            move expected-len to res-expected-len
            exit paragraph
        end-if
        add 1 to res-passed-count
    end-perform

    if res-total > 0 and res-passed-count = res-total
        move "Y" to res-passed
        move "insert into progress (learner_id, course_id, lesson_id, source) values ($1, 'cobol', $2, 'auto') on conflict do nothing" to db-sql
        move 2 to db-nparams
        call "db-query"
        if l-done(idx) = spaces
            move "auto" to l-done(idx)
            add 1 to done-count
        end-if
    end-if.
end program practice-action.

identification division.
program-id. toggle-action.
data division.
working-storage section.
01  back                pic x(8).
01  target              pic x(80).
copy "common.cpy".
copy "db.cpy".
copy "form.cpy".
linkage section.
01  idx                 pic 9(3).
procedure division using idx.
    move 2 to db-nparams
    move function concatenate(learner-id, x"00") to db-param(1)
    move function concatenate(function trim(l-id(idx)), x"00") to db-param(2)
    if l-done(idx) = spaces
        move "insert into progress (learner_id, course_id, lesson_id, source) values ($1, 'cobol', $2, 'manual') on conflict do nothing" to db-sql
    else
        move "delete from progress where learner_id = $1 and course_id = 'cobol' and lesson_id = $2" to db-sql
    end-if
    call "db-query"
    move "back" to field-name
    call "form-field"
    move field-value(1:8) to back
    evaluate back
        when "practice"
            move function concatenate("/courses/cobol/", function trim(l-id(idx)), "?tab=practice") to target
        when "theory"
            move function concatenate("/courses/cobol/", function trim(l-id(idx)), "?tab=theory") to target
        when other
            move "/courses/cobol" to target
    end-evaluate
    call "redirect" using target
    goback.
end program toggle-action.
