*> Raw request body and the last decoded form field (see http.cob).
01  form-area external.
    05  body-len            pic 9(6).
    05  body-text           pic x(100000).
    05  field-name          pic x(16).
    05  field-len           pic 9(6).
    05  field-value         pic x(30000).
