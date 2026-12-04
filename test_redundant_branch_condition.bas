' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_redundant_branch_condition.bas
'
' Purpose:
'
'     Verify duplicate local Boolean checks in direct nested true branches.
'
' Responsibilities:
'
'     - report compiler-confirmed repeats on the same resolved local symbol
'     - exercise nested tracking without inferring from identifier spelling
'
' This file intentionally does NOT contain:
'
'     - calls or writes to the checked symbols
'     - compiler-less expectations
'
#lang "fb"

Sub RepeatedDirectTrueBranch()
    Dim As Boolean enabled = True

    If enabled Then
        If enabled Then ' EXPECT: FBL-BOOL-022
            Print "enabled"
        End If
    End If
End Sub

Sub RepeatedAfterCommentAndBlankLine()
    Dim As Boolean available = True

    If available Then
        ' Non-code lines do not interrupt the direct nesting relationship.

        If available Then ' EXPECT: FBL-BOOL-022
            Print "available"
        End If
    End If
End Sub

Sub RepeatedNestedTrueBranch()
    Dim As Boolean outerEnabled = True
    Dim As Boolean innerEnabled = True

    If outerEnabled Then
        If innerEnabled Then
            If innerEnabled Then ' EXPECT: FBL-BOOL-022
                Print "inner enabled"
            End If
        End If
    End If
End Sub

' end of test_redundant_branch_condition.bas
