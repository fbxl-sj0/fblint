' Project: fb-linter wide lexer behavior controls
' File: escape_spelling_wide_runtime.bas
' Purpose: Prove numeric escape widths in a BOM-encoded native source.
' Responsibilities: Actual wchar numeric and unknown escape results.
' This file intentionally does NOT emulate escaping or infer target octal intent.
#Lang "fblite"

Dim As WString * 16 DecimalText = !"\012345"
If DecimalText[0] <> 1234 OrElse DecimalText[1] <> 53 OrElse DecimalText[2] <> 0 Then End 1
Dim As WString * 16 HexText = !"\&h12345"
If HexText[0] <> &H1234 OrElse HexText[1] <> 53 OrElse HexText[2] <> 0 Then End 2
Dim As WString * 16 OctalText = !"\&o1234567"
If OctalText[0] <> &O123456 OrElse OctalText[1] <> 55 OrElse OctalText[2] <> 0 Then End 3
Dim As WString * 16 BinaryText = !"\&b00000000000000011"
If BinaryText[0] <> 1 OrElse BinaryText[1] <> 49 OrElse BinaryText[2] <> 0 Then End 4
Dim As WString * 16 UnknownText = !"\q\N"
If UnknownText <> "qN" Then End 5
Dim As WString * 16 LiteralText = !"\\033\\q"
If LiteralText <> $"\033\q" Then End 6
Option Escape
Dim As WString * 16 OptionText = "\033\q"
If OptionText[0] <> 33 OrElse OptionText[1] <> 113 Then End 7
Print "NATIVE_WIDE_ESCAPE_SPELLING_VALUES=PASS"
' end of escape_spelling_wide_runtime.bas
