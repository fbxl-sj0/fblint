'
' Project: fb-linter regression suite
' -----------------------------------
'
' File: test_undocumented_literal_file_unit.bas
'
' Purpose:
'
'     Verify that a hard-coded file unit without a platform constraint remains
'     a strict diagnostic.
'
' This file intentionally does NOT contain a justified literal-unit boundary.
'

#Lang "fb"

Dim openResult As Integer
openResult = Open("fixture.bin" For Binary Access Read As #3)
If openResult = 0 Then Close #3

' end of test_undocumented_literal_file_unit.bas
