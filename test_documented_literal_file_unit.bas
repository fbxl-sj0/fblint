'
' Project: fb-linter regression suite
' -----------------------------------
'
' File: test_documented_literal_file_unit.bas
'
' Purpose:
'
'     Verify that an explicitly documented FBXL literal-file-unit boundary is
'     not reported as an unexplained hard-coded file unit.
'
' This file intentionally does NOT contain production file I/O.
'

#Lang "fb"

' FBXL requires a literal file unit for packaged binary asset access.
Dim openResult As Integer
openResult = Open("fixture.bin" For Binary Access Read As #3)
If openResult = 0 Then Close #3

' end of test_documented_literal_file_unit.bas
