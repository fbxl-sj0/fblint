' Project: fb-linter ASCII comparison controls
' File: test_ascii_comparison.bas
' Purpose: Match actual ASCII-only case folding used for string equality.
' Responsibilities: Native identities, modes and canonical opposite constants.
' This file intentionally does NOT replace locale-sensitive comparisons.
#lang "fb"
#Include Once "string.bi"
Dim As String left_text, right_text
Dim As Long result_value, runtime_mode = 1
result_value = (UCase(left_text, 1) = UCase(right_text, 1)) ' ASCII: =
result_value = (LCase(left_text, 1) <> LCase(right_text, 1)) ' ASCII: <>
result_value = (UCase(left_text, 1) = "HELLO") ' ASCII-BYTE-LITERAL: =
result_value = ("hello" = LCase(left_text, 1)) ' ASCII-BYTE-LITERAL: =
result_value = (UCase(left_text, 1) = "hello")
result_value = (LCase(left_text, 1) = "HELLO")
result_value = (UCase(left_text, 1) = LCase(right_text, 1))
result_value = (UCase(left_text) = UCase(right_text))
result_value = (LCase(left_text, 0) = LCase(right_text, 0))
result_value = (UCase(left_text, runtime_mode) = UCase(right_text, runtime_mode))
result_value = (UCase(left_text, 1) > UCase(right_text, 1))
result_value = (UCase(left_text, 1) = right_text)
result_value = (UCase(left_text, 1) = "12345") ' ASCII-BYTE-LITERAL: =
result_value = (UCase(left_text, 1) = !"A\0B") ' ASCII-BYTE-LITERAL: =
result_value = (UCase(left_text, 1) = Chr(65, 0, 66)) ' ASCII: =
Const AsciiMode = 1
result_value = (UCase(left_text, AsciiMode) = UCase(right_text, 2 - 1)) ' ASCII: =
#Define ASCIIFOLD(value) UCase(value, 1)
result_value = (ASCIIFOLD(left_text) = ASCIIFOLD(right_text)) ' ASCII: =
Namespace FakeCase
    Function UCase(ByRef value As Const String, ByVal mode As Long) As String
        Return value
    End Function
    Function LCase(ByRef value As Const String, ByVal mode As Long) As String
        Return value
    End Function
End Namespace
result_value = (FakeCase.UCase(left_text, 1) = FakeCase.UCase(right_text, 1))
result_value = (FakeCase.LCase(left_text, 1) = "hello")
result_value = StrComp(left_text, right_text, fbTextCompare)
result_value = SizeOf(UCase(left_text, 1) = UCase(right_text, 1))
Dim As WString * 16 wide_left, wide_right
result_value = (UCase(wide_left, 1) = UCase(wide_right, 1)) ' ASCII: =
result_value = (UCase(left_text, 1) = WStr("HELLO"))
result_value = (UCase(left_text, 1) = !"A\0b")
Dim As UString unicode_left, unicode_right
result_value = (UCase(unicode_left, 1) = UCase(unicode_right, 1)) ' ASCII: =
result_value = (LCase(wide_left, 1) <> LCase(wide_right, 1)) ' ASCII: <>
result_value = (LCase(unicode_left, 1) <> LCase(unicode_right, 1)) ' ASCII: <>
result_value = (UCase(wide_left, 1) = WStr("HELLO")) ' ASCII: =
result_value = (UCase(wide_left, 1) = WStr("hello"))
result_value = (UCase(wide_left, 1) = WChr(65, 0, 98)) ' ASCII: =
result_value = (UCase(wide_left, 1) = LCase(wide_right, 1))
result_value = (UCase(unicode_left) = UCase(unicode_right))
result_value = (UCase(left_text, 1) = UCase(wide_right, 1))
result_value = (UCase(unicode_left, 1) = "HELLO") ' ASCII-BYTE-LITERAL: =
' end of test_ascii_comparison.bas
