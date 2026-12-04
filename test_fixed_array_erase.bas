'
' Project: fb-linter regression suite
' -----------------------------------
'
' File: test_fixed_array_erase.bas
'
' Purpose:
'
'     Verify that a documented fixed-array Erase can be followed by normal
'     element reuse without a stale-bounds diagnostic.
'
' This file intentionally does NOT contain a dynamic array.
'

#Lang "fb"

Dim values(0 To 3) As Integer
Erase values ' Fixed-size array: Erase resets elements and preserves declared bounds.
values(0) = 1

' end of test_fixed_array_erase.bas
