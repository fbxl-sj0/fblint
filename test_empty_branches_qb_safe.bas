' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_empty_branches_qb_safe.bas
'
' Purpose:
'
'     Protect QB-dialect single-line If behavior from multiline diagnostics.
'
' Responsibilities:
'
'     - keep a colon-separated single-line If on one physical line
'
' This file intentionally does NOT contain:
'
'     - production code
'     - multiline If syntax

#lang "qb"

Sub SingleLineIf()
    Dim As Integer Value
    Value = 1
    If Value Then : Value = Value + 1
End Sub

End

' end of test_empty_branches_qb_safe.bas
