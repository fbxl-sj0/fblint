' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_empty_branches_safe.bas
'
' Purpose:
'
'     Ensure nonempty nested If and Select Case blocks stay quiet.
'
' Responsibilities:
'
'     - cover executable statements after comment-only lines
'     - include colons in string literals to check statement splitting
'
' This file intentionally does NOT contain:
'
'     - production code
'     - assertions about intentional empty hardware waits

#lang "fb"

Sub NonemptyBranchCases()
    Dim As Integer Value = 1

    If Value = 1 Then
        ' A comment does not make the branch nonempty.
        Print "colon: inside a string"
    ElseIf Value = 2 Then
        Value += 1
    Else
        Value -= 1
    End If

    If Value > 0 AndAlso _
       Value < 3 Then
        Value += 1
    End If

    If Value > 0 Then
        If Value = 1 Then
            Value = 2
        End If
    End If

    Select Case Value
    Case 1
        ' Comment-only lines are ignored, not mistaken for code.
        Value += 1
    Case 2
        Print "doubled quote "" and colon: remain in the literal"
    Case Else
        Value = 0
    End Select

#if 0
    If Value Then
    End If
    Select Case Value
    Case 0
    Case Else
    End Select
#endif
End Sub

End

' end of test_empty_branches_safe.bas
