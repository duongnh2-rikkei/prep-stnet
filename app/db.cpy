*> Parameters and result of the last query (see db.cob).
01  db-area external.
    05  db-sql              pic x(1200).
    05  db-nparams          pic 9.
    05  db-param            pic x(30001) occurs 4 times.
    05  db-ok               pic x.
    05  db-rows             pic 9(5).
    05  db-row              pic 9(5).
    05  db-col              pic 9(2).
    05  db-value            pic x(30000).
    05  db-value-len        pic 9(6).
