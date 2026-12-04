' Project: fb-linter regression fixtures
' File: test_fixed_string_capacity_semantics.bas
' Purpose: Preserve exact literal contents and selected character capacities.
' Responsibilities: Local and shared initializers, fields, arrays and controls.
' This file intentionally does NOT execute or depend on truncated contents.
#lang "fb"
Dim Shared As ZString * 4 SharedTooSmall = "ABCD"
Dim Shared As ZString * 5 SharedFits = "ABCD"
Sub ReviewFixedBuffers()
    Dim As ZString * 4 LocalTooSmall = "ABCD"
    Dim As ZString * 5 LocalFits = "ABCD"
    Dim As ZString * 4 FoldedTooSmall = "AB" + "CD"
    Dim As ZString * 4 EscapedFits = !"A\nB"
    Dim As String * 4 FixedStringFits = "ABCD"
    Dim As WString * 4 WideTooSmall = WStr("ABCD")
    Dim As WString * 5 WideFits = WStr("ABCD")
    Dim ArrayText(0 To 1) As ZString * 4 = {"ABCD", "AB"}
    Dim As ZString * 4 EmbeddedTerminator = !"A\0BCD"
    Dim As ZString * 1 EmptyFits = ""
End Sub
Type TextRecord
    LabelText As ZString * 3
End Type
Sub ReviewRecord()
    Dim As TextRecord RecordValue = ("ABC")
End Sub
#define OVERFLOW_LITERAL "ABCD"
Sub ReviewMacro()
    Dim As ZString * 4 MacroTooSmall = OVERFLOW_LITERAL
End Sub
' end of test_fixed_string_capacity_semantics.bas
