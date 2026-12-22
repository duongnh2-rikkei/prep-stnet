*> Page frame: top navigation and footer.
identification division.
program-id. page-start.
data division.
working-storage section.
01  cls                 pic x(8).
linkage section.
01  page-title          pic x any length.
01  nav-active          pic x any length.
procedure division using page-title nav-active.
    call "send-headers" using "200 OK"
    display '<!doctype html><html lang="vi"><head><meta charset="utf-8">'
    display '<meta name="viewport" content="width=device-width, initial-scale=1">'
    display '<title>' with no advancing
    call "esc" using page-title omitted
    display ' · CobolLab</title><link rel="stylesheet" href="/static/style.css">'
    display '<script src="/static/editor.js" defer></script></head><body>'
    display '<header class="top"><a class="brand" href="/"><span>&gt;_</span> CobolLab</a><nav>'
    move spaces to cls
    if nav-active = "home" move "active" to cls end-if
    display '<a href="/" class="' function trim(cls) '">Trang chủ</a>'
    move spaces to cls
    if nav-active = "dashboard" move "active" to cls end-if
    display '<a href="/dashboard" class="' function trim(cls) '">Dashboard</a>'
    move spaces to cls
    if nav-active = "courses" move "active" to cls end-if
    display '<a href="/courses" class="' function trim(cls) '">Khóa học</a>'
    move spaces to cls
    if nav-active = "sources" move "active" to cls end-if
    display '<a href="/sources" class="' function trim(cls) '">Tài liệu</a>'
    display '</nav></header><main>'
    goback.
end program page-start.

identification division.
program-id. page-end.
procedure division.
    display '</main><footer>CobolLab · Máy chủ viết bằng GnuCOBOL</footer></body></html>'
    goback.
end program page-end.

identification division.
program-id. fail-page.
data division.
linkage section.
01  status-text         pic x any length.
01  message-html        pic x any length.
procedure division using status-text message-html.
    call "send-headers" using status-text
    display '<!doctype html><html lang="vi"><head><meta charset="utf-8"><title>Lỗi</title>'
    display '<link rel="stylesheet" href="/static/style.css"></head><body><main>'
    display '<h1>' status-text '</h1><p>' message-html '</p><p><a href="/">Về trang chủ</a></p></main></body></html>'
    goback.
end program fail-page.
