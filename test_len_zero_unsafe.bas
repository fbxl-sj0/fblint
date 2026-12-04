' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_len_zero_unsafe.bas
'
' Purpose:
'
'     Exercise direct dynamic String length checks against zero.
'
' Responsibilities:
'
'     - cover parameters, globals and suffix-typed dynamic Strings
'     - cover equality and inequality checks, operand order and parentheses
'
' This file intentionally does NOT contain:
'
'     - fixed-width string or pointer length checks
'     - comparisons against computed or non-zero values

#lang "fblite"

Dim Shared As String GlobalText

Sub CheckDynamicStringLength(ByRef TextValue As String)
    Dim SuffixText$ = ""

    If Len(TextValue) = 0 Then ' EXPECT: FBL-STR-017
        Print "empty"
    End If

    If 0 <> Len(TextValue) Then ' EXPECT: FBL-STR-017
        Print "not empty"
    End If

    If (Len((TextValue))) <> (0) Then ' EXPECT: FBL-STR-017
        Print "not empty"
    End If

    If Len(GlobalText) = 0 Then ' EXPECT: FBL-STR-017
        Print "global"
    End If

    If Len(SuffixText$) = 0 Then ' EXPECT: FBL-STR-017
        Print "suffix"
    End If
End Sub

' end of test_len_zero_unsafe.bas
