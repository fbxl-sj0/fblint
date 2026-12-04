' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_len_zero_safe.bas
'
' Purpose:
'
'     Exercise cases that must not be treated as dynamic String emptiness
'     checks.
'
' Responsibilities:
'
'     - keep fixed-width strings, pointer strings and arrays outside the rule
'     - include dynamic call results and compiler-valued zero comparisons
'
' This file intentionally does NOT contain:
'
'     - a direct Len(dynamic String variable) comparison with literal zero
'
#lang "fb"

Function MakeDynamicString() As String
    Return "value"
End Function

Sub CheckOtherStringLengths(ByRef DynamicText As String)
    Dim As String * 16 FixedText
    Dim As WString * 16 WideText
    Dim As ZString * 16 ZeroText
    Dim As String StringArray(0 To 1)

    If Len(FixedText) = 0 Then
        Print "fixed"
    End If

    If Len(WideText) = 0 Then
        Print "wide"
    End If

    If Len(ZeroText) = 0 Then
        Print "zero terminated"
    End If

    If Len(StringArray) = 0 Then
        Print "array"
    End If

    If Len(MakeDynamicString()) = 0 Then ' EXPECT: FBL-STR-017
        Print "function result"
    End If

    If Len(DynamicText) > 0 Then
        Print "non-zero comparison"
    End If

    If Len(DynamicText) = 1 Then
        Print "different literal"
    End If

    If Len(DynamicText) = 0 + 0 Then ' EXPECT: FBL-STR-017
        Print "computed literal"
    End If

    If DynamicText = "" Then
        Print "direct comparison"
    End If
End Sub

' end of test_len_zero_safe.bas
