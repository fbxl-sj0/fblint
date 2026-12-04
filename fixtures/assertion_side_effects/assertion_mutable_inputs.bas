' Project: fb-linter assertion mutable-input qualification
' File: assertion_mutable_inputs.bas
' Purpose: Separate selected mutable formals from readonly and value inputs.
' Responsibilities: References, pointer levels, receivers and indirect calls.
' This file intentionally does NOT execute assertions or dereference live pointers.
#lang "fb"
#cmdline "-eassert"

Function MutableRef(ByRef value As Long) As Long
    value += 1
    Return value
End Function

Function ReadonlyRef(ByRef value As Const Long) As Long
    Return value
End Function

Function ValueInput(ByVal value As Long) As Long
    Return value
End Function

Function MutablePointer(ByVal value As Long Ptr) As Long
    Return *value
End Function

Function ReadonlyPointer(ByVal value As Const Long Ptr) As Long
    Return *value
End Function

Function ConstPointerValue(ByVal value As Long Const Ptr) As Long
    Return *value
End Function

Function RebindReadonlyPointer(ByRef value As Const Long Ptr) As Long
    Return *value
End Function

Function ReadonlyPointerRef(ByRef value As Const Long Const Ptr) As Long
    Return *value
End Function

Function MutableArray(values() As Long) As Long
    Return values(0)
End Function

Type Counter
    Value As Long
    Declare Function MutableView() As Long
    Declare Const Function ReadonlyView() As Long
End Type

Function Counter.MutableView() As Long
    Return This.Value
End Function

Const Function Counter.ReadonlyView() As Long
    Return This.Value
End Function

Sub CheckMutableInputs(ByVal input_value As Long)
    Dim As Long value = input_value
    Dim As Long Ptr pointer_value = @value
    Dim As Const Long Ptr readonly_pointer = @value
    Dim As Long values(0 To 1)
    Dim As Counter instance
    Dim indirect_mutable As Function(ByRef As Long) As Long = @MutableRef
    Dim indirect_readonly As Function(ByRef As Const Long) As Long = @ReadonlyRef
    Assert(MutableRef(value) > 0) ' MUTABLE: Assert
    Assert(ReadonlyRef(value) > 0) ' READONLY: Assert
    Assert(ValueInput(value) > 0) ' READONLY: Assert
    Assert(MutablePointer(pointer_value) > 0) ' MUTABLE: Assert
    Assert(ReadonlyPointer(pointer_value) > 0) ' READONLY: Assert
    Assert(ConstPointerValue(pointer_value) > 0) ' MUTABLE: Assert
    Assert(RebindReadonlyPointer(readonly_pointer) > 0) ' MUTABLE: Assert
    Assert(ReadonlyPointerRef(readonly_pointer) > 0) ' READONLY: Assert
    Assert(MutableArray(values()) > 0) ' MUTABLE: Assert
    Assert(instance.MutableView() > 0) ' MUTABLE: Assert
    Assert(instance.ReadonlyView() > 0) ' READONLY: Assert
    Assert(indirect_mutable(value) > 0) ' MUTABLE: Assert
    Assert(indirect_readonly(value) > 0) ' READONLY: Assert
    Assert(ValueInput(MutableRef(value)) > 0) ' MUTABLE: Assert
    Assert(ReadonlyRef(value) + ValueInput(value) > 0) ' READONLY: Assert
    Assert(Len("readonly literal") > 0)
    Assert(SizeOf(MutableRef(value)) > 0)
    Assert(IIf(0, MutableRef(value), 1) > 0)
End Sub

' end of assertion_mutable_inputs.bas
