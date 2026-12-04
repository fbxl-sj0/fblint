' Project: fb-linter regression tests
' File: test_field_initialization.bas
' Purpose: Exercise native aggregate initialization policy.
' Responsibilities: Accepted grammar and deliberate control cases.
' This file intentionally does NOT implement the lint rule.
#Lang "fb"
Type PlainRecord
    FirstValue As Long
    SecondValue As Long
End Type
Sub CheckPattern()
    Dim recordValue As PlainRecord
    recordValue.FirstValue = 10
    recordValue.SecondValue = 20
End Sub
CheckPattern()
' end of test_field_initialization.bas
