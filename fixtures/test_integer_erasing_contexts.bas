' Project: fb-linter integer erasing tests
' File: test_integer_erasing_contexts.bas
' Purpose: Distinguish erased values from removable expression evaluation.
' Responsibilities: Calls, storage, selected formals, conversion and nominal operators.
' This file intentionally does NOT dereference the uninitialized test pointer.
#lang "fb"
Type CustomValue
    Value As Integer
End Type
Operator * (ByRef LeftValue As CustomValue, ByVal RightValue As Integer) As Integer
    Return LeftValue.Value + RightValue
End Operator
Operator And (ByRef LeftValue As CustomValue, ByVal RightValue As Integer) As Integer
    Return LeftValue.Value + RightValue
End Operator
Dim Shared StableValue As Integer
Function ReferenceValue() ByRef As Integer
    Return StableValue
End Function
Function ValueCall() As Integer
    Return 7
End Function
Sub ReferenceSink(ByRef ArgumentValue As Integer)
    ArgumentValue = 3
End Sub
Sub ValueSink(ByVal ArgumentValue As Integer)
    Print ArgumentValue
End Sub
Dim NumberValue As Integer
Dim DataPointer As Integer Ptr
Dim Values(0 To 1) As Integer
Dim Custom As CustomValue
ReferenceSink NumberValue * 0 ' EXPECT-ERASING@27
ReferenceSink Values(ValueCall()) And 0 ' EXPECT-ERASING@35
ReferenceSink *DataPointer * 0 ' EXPECT-ERASING@28
ReferenceSink ReferenceValue() * 0 ' EXPECT-ERASING@32
ValueSink ValueCall() * 0 ' EXPECT-ERASING@23
Print Custom.Value * 0 ' EXPECT-ERASING@20
Print IIf(ValueCall(), NumberValue, 7) * 0 ' EXPECT-ERASING@40
Print CInt(*DataPointer) And 0 ' EXPECT-ERASING@26
Print 0 \ CInt(*DataPointer) ' EXPECT-ERASING@9
Print Custom * 0, Custom And 0
Print DataPointer + 0
Print NumberValue * IIf(ValueCall(), 0, 0)
' end of test_integer_erasing_contexts.bas
