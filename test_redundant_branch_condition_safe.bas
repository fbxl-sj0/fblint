' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_redundant_branch_condition_safe.bas
'
' Purpose:
'
'     Distinguish unstable storage and intervening code from an unchanged
'     local ByVal Boolean in a directly nested true block.
'
' Responsibilities:
'
'     - exclude by-reference, static, and shared variables
'     - exclude conditions separated by code or placed in an Else branch
'
' This file intentionally does NOT contain:
'
'     - calls between the two ByVal Boolean reads
'     - compiler-less expectations
'
#lang "fb"

Dim Shared As Boolean SharedEnabled = True

Sub SetEnabled(ByRef enabled As Boolean)
    enabled = False
End Sub

Sub RejectedCases(ByRef byReferenceEnabled As Boolean, _
    ByVal byValueEnabled As Boolean)

    Dim As Boolean changedEnabled = True
    Static As Boolean staticEnabled = True
    Dim As Boolean separatedEnabled = True
    Dim As Boolean elseEnabled = True

    If changedEnabled Then
        SetEnabled(changedEnabled)
        If changedEnabled Then
            Print "changed"
        End If
    End If

    If byReferenceEnabled Then
        If byReferenceEnabled Then
            Print "by reference"
        End If
    End If

    If byValueEnabled Then
        If byValueEnabled Then ' EXPECT: FBL-BOOL-022
            Print "by value"
        End If
    End If

    If staticEnabled Then
        If staticEnabled Then
            Print "static"
        End If
    End If

    If SharedEnabled Then
        If SharedEnabled Then
            Print "shared"
        End If
    End If

    If separatedEnabled Then
        Print "separated"
        If separatedEnabled Then
            Print "not direct"
        End If
    End If

    If elseEnabled Then
        Print "true"
    Else
        If elseEnabled Then
            Print "false"
        End If
    End If
End Sub

' end of test_redundant_branch_condition_safe.bas
