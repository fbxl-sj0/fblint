' Project: fb-linter upstream audit
' File: declarations_qb_resize.bas
' Purpose: Measure the QB DIM-on-COMMON resize exception.
' Responsibilities: Existing array identity and actual type/declaration decisions.
' This file intentionally does NOT treat every DIM token as a fresh declaration.
#Lang "qb"
DefInt A-Z
Common common_values() As Integer
Dim common_values(0 To 2)
' end of declarations_qb_resize.bas
