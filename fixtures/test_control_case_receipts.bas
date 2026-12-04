' Project: fb-linter regression tests
' File: test_control_case_receipts.bas
' Purpose: Require every source CASE entry in a retained compiler jump table.
' Responsibilities: An interior fallthrough case whose omission changes flow.
' This file intentionally does NOT execute the public test procedure.
#Lang "fb"

Sub InteriorCase(ByVal FlagValue As Integer, ByVal SelectorValue As Integer)
    If FlagValue Then
        Select Case As Const SelectorValue
        Case 0
            Return
        Case 1
            Print "this case can finish normally"
        Case 2
            Return
        Case Else
            Return
        End Select
    Else
        Print "this alternative is necessary"
    End If
    Print "returns are not redundant before this work"
End Sub

Print "interior CASE receipt fixture parsed"
' end of test_control_case_receipts.bas
