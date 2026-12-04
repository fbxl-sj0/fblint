' Project: fb-linter integer erasing tests
' File: test_integer_erasing_formal_modes.bas
' Purpose: Confirm diagnostics do not authorize removing reference copies.
' Responsibilities: Explicit/default formals and C varargs with erased values.
' This file intentionally does NOT implement automatic argument substitution.
#lang "fb"
Sub ReferenceSink(ByRef ArgumentValue As Integer)
    ArgumentValue = 1
End Sub
Sub ValueSink(ByVal ArgumentValue As Integer)
    Print ArgumentValue
End Sub
Sub DefaultSink(ArgumentValue As Integer)
    Print ArgumentValue
End Sub
Declare Sub VariableSink Cdecl (ByVal FirstValue As Integer, ...)
Dim NumberValue As Integer
ReferenceSink NumberValue * 0 ' EXPECT-ERASING@27
ValueSink NumberValue And 0 ' EXPECT-ERASING@23
DefaultSink 0 \ NumberValue ' EXPECT-ERASING@15
VariableSink 7, NumberValue * 0 ' EXPECT-ERASING@29
' end of test_integer_erasing_formal_modes.bas
