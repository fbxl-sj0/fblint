' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_trim_any_duplicate_unsafe.bas
'
' Purpose:
'
'     Exercise duplicate characters in literal Any trim patterns.
'
' Responsibilities:
'
'     - cover the built-in String and WString Trim variants
'     - keep the findings limited to repeated ASCII characters in Any sets
'
' This file intentionally does NOT contain:
'
'     - compiler-less expectations
'     - dynamic trim-pattern diagnostics

#lang "fb"

Sub ExerciseDuplicateTrimPatterns()
    Dim As String FileName = "archive.txt"
    Dim As String InputText = "ffxpayloadaa"
    Dim As WString * 32 WideText = "..wide.."

    ' fblint: disable-next-line FBL516 -- this fixture deliberately covers the Trim overload.
    FileName = Trim(FileName, Any ".txt") ' EXPECT: FBL-STR-016
    InputText = LTrim(InputText, Any "ffx") ' EXPECT: FBL-STR-016
    InputText = RTrim(InputText, Any "aaba") ' EXPECT: FBL-STR-016
    ' fblint: disable-next-line FBL516 -- this fixture deliberately covers the WString Trim overload.
    WideText = Trim(WideText, Any ".tt") ' EXPECT: FBL-STR-016
End Sub

' end of test_trim_any_duplicate_unsafe.bas
