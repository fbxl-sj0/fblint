' Project: fb-linter ASCII comparison qualification
' File: test_ascii_comparison_runtime.bas
' Purpose: Prove the installed StrComp helper links and matches ASCII equality.
' Responsibilities: All byte pairs and length-delimited embedded NUL controls.
' This file intentionally does NOT assert locale or evaluation-effect equivalence.
#lang "fb"
#Include Once "string.bi"
Dim As String left_text, right_text
Dim As Long checks, folded_equal, compared_equal
For first_byte As Long = 0 To 255
    left_text = Chr(first_byte)
    For second_byte As Long = 0 To 255
        right_text = Chr(second_byte)
        compared_equal = (StrComp(left_text, right_text, fbTextCompare) = 0)
        folded_equal = (UCase(left_text, 1) = UCase(right_text, 1))
        If folded_equal <> compared_equal Then End 1
        folded_equal = (LCase(left_text, 1) = LCase(right_text, 1))
        If folded_equal <> compared_equal Then End 2
        checks += 2
    Next second_byte
Next first_byte
left_text = "a" & Chr(0) & "b"
right_text = "A" & Chr(0) & "B"
If StrComp(left_text, right_text, fbTextCompare) <> 0 Then End 3
right_text = "A" & Chr(0) & "C"
If StrComp(left_text, right_text, fbTextCompare) = 0 Then End 4
right_text = "A" & Chr(0) & "B" & Chr(0)
If StrComp(left_text, right_text, fbTextCompare) = 0 Then End 5
Print "ASCII_VALUE_CHECKS="; LTrim(Str(checks)); "+3"
' end of test_ascii_comparison_runtime.bas
