' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_empty_branches_unsafe.bas
'
' Purpose:
'
'     Exercise empty multiline If, ElseIf, Else, and Case branch diagnostics.
'
' Responsibilities:
'
'     - mark exact empty branch headers expected to be reported
'     - keep nested and string-colon cases near the unsafe examples
'
' This file intentionally does NOT contain:
'
'     - production code
'     - compiler-semantic assumptions about block nesting

#lang "fb"

Sub EmptyBranchCases()
    Dim As Integer Value = 1

    If Value = 1 Then ' EXPECT: FBL-CF-008
        ' Comment-only branch.
    Else ' EXPECT: FBL-CF-009
        ' Comment-only branch.
    End If

    If Value = 1 Then
        Value += 1
    ElseIf Value = 2 Then ' EXPECT: FBL-CF-008
        ' Comment-only branch.
    Else
        Value += 1
    End If

    If Value > 0 Then ' EXPECT: FBL-CF-008
        Rem Comment text: Else is not a branch delimiter.
    End If

    Select Case Value
    Case 1 ' EXPECT: FBL-CASE-010
        ' Comment-only branch.
    Case 2
        Print "colon: inside a string"
    Case Else ' EXPECT: FBL-CASE-010
        ' Comment-only branch.
    End Select

    If Value > 0 Then
        If Value = 2 Then ' EXPECT: FBL-CF-008
        End If
    End If

    If Value > 0 Then
        Print "quoted colon: and doubled quote "" stay inside the string"
    End If
End Sub

End

' end of test_empty_branches_unsafe.bas
