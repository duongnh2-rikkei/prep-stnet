*> Outcome of running (run.cob) and grading (lesson.cob) code.
01  result-area external.
    05  res-status          pic x(16).
    05  res-out-len         pic 9(6).
    05  res-out             pic x(70000).
    05  res-err-len         pic 9(6).
    05  res-err             pic x(70000).
    05  res-passed          pic x.
    05  res-passed-count    pic 99.
    05  res-total           pic 99.
    05  res-in-len          pic 9(6).
    05  res-in              pic x(2000).
    05  res-expected-len    pic 9(6).
    05  res-expected        pic x(30000).
