*> Data shared by all programs of one request.
01  req-info external.
    05  req-method          pic x(8).
    05  req-path            pic x(200).
    05  req-query           pic x(200).
    05  learner-id          pic x(36).
    05  new-learner         pic x.
01  course-info external.
    05  lesson-count        pic 9(3).
    05  done-count          pic 9(3).
    05  max-day             pic 99.
    05  lesson-entry occurs 40 times.
        10  l-id            pic x(16).
        10  l-day           pic 99.
        10  l-day-text      pic x(2).
        10  l-hour          pic 9.
        10  l-title         pic x(120).
        10  l-summary       pic x(240).
        10  l-done          pic x(6).
