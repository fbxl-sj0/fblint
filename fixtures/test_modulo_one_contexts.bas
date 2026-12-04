' Project: fb-linter modulo unit tests
' File: test_modulo_one_contexts.bas
' Purpose: Preserve storage and conversion evaluation around a unit remainder.
' Responsibilities: Fields, indices, references, calls and nominal exclusions.
' This file intentionally does NOT execute unsafe fixture bodies.
#lang "fb"
Enum SourceEnum
    SourceMember = 7
End Enum
Type ConvertibleValue
    Value As Long
    Declare Operator Cast() As Long
End Type
Operator ConvertibleValue.Cast() As Long
    Return This.Value
End Operator
Type RecordValue
    WholeNumber As LongInt
End Type
' The shared storage only backs compile-time reference-return controls. Tests
' never concurrently access it or run the potentially faulting Mod bodies.
Dim Shared WholeStorage As LongInt
Function StorageReference() ByRef As LongInt
    Return WholeStorage
End Function
Function IndexValue() As Integer
    Return 0
End Function
Function ValueWithEffect() As LongInt
    Print "value evaluated"
    Return 7
End Function
Sub ObserveReference(ByRef NumberValue As LongInt)
    NumberValue += 1
End Sub
Sub CheckContexts(ByRef RecordInput As RecordValue, ByVal PointerValue As LongInt Ptr, _
    ByVal EnumValue As SourceEnum, ByRef ObjectValue As ConvertibleValue)
    Dim As LongInt BufferValues(0 To 1)
    Print RecordInput.WholeNumber Mod 1 ' EXPECT-MODULO@35:1
    Print BufferValues(IndexValue()) Mod 1 ' EXPECT-MODULO@38:1
    Print *PointerValue Mod 1 ' EXPECT-MODULO@25:1
    Print StorageReference() Mod -1 ' EXPECT-MODULO@30:3
    Print ValueWithEffect() Mod 1 ' EXPECT-MODULO@29:1
    ObserveReference BufferValues(0) Mod 1 ' EXPECT-MODULO@38:1
    RecordInput.WholeNumber Mod= -1 ' EXPECT-MODULO@29:3
    BufferValues(IndexValue()) Mod= 1 ' EXPECT-MODULO@32:1
    *PointerValue Mod= -1 ' EXPECT-MODULO@19:3
    StorageReference() Mod= 1 ' EXPECT-MODULO@24:1
    Print EnumValue Mod 1, ObjectValue Mod 1
    Print EnumValue * 0, ObjectValue * 0
    Print EnumValue + 0, ObjectValue + 0
End Sub
' end of test_modulo_one_contexts.bas
