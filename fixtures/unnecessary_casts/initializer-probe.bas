' Project: fb-linter native conversion audit
' File: initializer-probe.bas
' Purpose: Observe casts used by native compile-time and default initializers.
' Responsibilities: Constants, variables, statics, defaults and unevaluated controls.
' This file intentionally does NOT guess whether an absent node is unevaluated.
#lang "fb"
Const NumberValue As Integer = CInt(1) ' EXPECT-CAST@32
Dim As Integer InitializedValue = CInt(2) ' EXPECT-CAST@35
Sub DefaultValue(ByVal Item As Integer = CInt(3)) ' EXPECT-CAST@42
    Static As Integer StaticValue = CInt(4) ' EXPECT-CAST@37
    Dim As Integer LocalValue = CInt(5) ' EXPECT-CAST@33
    Print Item, StaticValue, LocalValue
End Sub
Const SizeValue As Integer = SizeOf(CInt(6)) ' EXPECT-CAST@37
Dim As TypeOf(CInt(7)) TypedValue ' EXPECT-CAST@15
Print NumberValue, InitializedValue, TypedValue
DefaultValue()
' end of initializer-probe.bas
