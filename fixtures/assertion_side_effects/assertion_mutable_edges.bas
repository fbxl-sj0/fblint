' Project: fb-linter assertion mutable-input qualification
' File: assertion_mutable_edges.bas
' Purpose: Exercise selected overloads, virtual receivers and untyped varargs.
' Responsibilities: Keep immutable signatures quiet and mutable signatures visible.
' This file intentionally does NOT call the foreign declarations at runtime.
#lang "fb"
#cmdline "-eassert"

Declare Function ForeignReadonly Cdecl Alias "printf"(ByVal pattern As Const ZString Ptr, ...) As Long
Declare Function ForeignMutable Cdecl Alias "foreign_mutable"(ByVal value As Long Ptr, ...) As Long

Function SelectedInput Overload(ByRef value As Long) As Long
    Return value
End Function

Function SelectedInput Overload(ByRef value As Const String) As Long
    Return Len(value)
End Function

Type VirtualCounter Extends Object
    Value As Long
    Declare Virtual Function MutableView() As Long
    Declare Const Virtual Function ReadonlyView() As Long
End Type

Function VirtualCounter.MutableView() As Long
    Return This.Value
End Function

Const Function VirtualCounter.ReadonlyView() As Long
    Return This.Value
End Function

Sub CheckEdges(ByVal input_value As Long)
    Dim As Long value = input_value
    Dim As String text_value = "readonly"
    Dim As VirtualCounter instance
    Dim As VirtualCounter Ptr target = @instance
    Assert(ForeignReadonly(StrPtr("plain")) >= 0) ' READONLY: Assert
    Assert(ForeignReadonly(StrPtr("%ld"), value) >= 0) ' READONLY: Assert
    Assert(ForeignMutable(@value, value) >= 0) ' MUTABLE: Assert
    Assert(SelectedInput(value) > 0) ' MUTABLE: Assert
    Assert(SelectedInput(text_value) > 0) ' READONLY: Assert
    Assert(target->MutableView() > 0) ' MUTABLE: Assert
    AssertWarn(target->ReadonlyView() > 0) ' READONLY: AssertWarn
End Sub

' end of assertion_mutable_edges.bas
