'
' Project: fb-linter regression suite
' -----------------------------------
'
' File: test_dynamic_array_erase.bas
'
' Purpose:
'
'     Verify that reusing a dynamic array after Erase without ReDim remains a
'     stale-bounds diagnostic.
'
' This file intentionally does NOT contain a fixed-array exception.
'

#Lang "fb"

Dim values() As Integer
ReDim values(0 To 3)
Erase values
values(0) = 1

' end of test_dynamic_array_erase.bas
