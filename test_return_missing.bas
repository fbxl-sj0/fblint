'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_return_missing.bas
'
' Purpose:
'
'     Verify that FBL-RET-001 remains active for a function that never assigns
'     or returns its declared result.
'
' Responsibilities:
'
'     - declare one function with a missing result
'     - provide an executable body so the fixture is not an empty declaration
'
' This file intentionally does NOT contain:
'
'     - a Return expression
'     - a function-name result assignment
'

#Lang "fb"

Function MissingResult(ByVal Value As Integer) As String
    Print Value
End Function

' end of test_return_missing.bas
