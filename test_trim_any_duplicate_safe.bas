' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_trim_any_duplicate_safe.bas
'
' Purpose:
'
'     Guard the duplicate-character Any trim rule against unrelated forms.
'
' Responsibilities:
'
'     - cover unique character sets and exact trimming
'     - cover variable patterns and text outside compiler-resolved calls
'
' This file intentionally does NOT contain:
'
'     - repeated literal Any patterns
'     - unsafe fixture expectations

#lang "fb"

Sub ExerciseSafeTrimPatterns()
    Dim As String FileName = "archive.txt"
    Dim As String Pattern = ".txp"

    ' fblint: disable-next-line FBL516 -- unique two-ended trim-set use is intentional.
    FileName = Trim(FileName, Any ".txp")
    FileName = Trim(FileName, ".txt")
    FileName = LTrim(FileName, Any Pattern)
    FileName = RTrim(FileName, Any "xyz")
    Print "Trim(FileName, Any "".tt"")"
    ' Trim(FileName, Any ".tt")
End Sub

' end of test_trim_any_duplicate_safe.bas
