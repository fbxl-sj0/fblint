' Project: fb-linter large ByVal parameter boundaries
' File: byval_boundaries.bas
' Purpose: Exercise original writes, aliases, layout and public interface policy.
' Responsibilities: Safe reads and mutation or foreign-contract exclusions.
' This file intentionally does NOT execute escaped or effectful test paths.
Type LargeValue
    Values(0 To 511) As UByte
End Type
Type PointerPayload
    PointerValue As Integer Ptr
    PaddingBytes(0 To 511) As UByte
End Type
Type PointerSized
    Values(0 To 63) As Any Ptr
End Type
Private Function AliasRead(ByVal Value As LargeValue) As Integer ' LARGE: Value
    Dim ByRef Other As Const LargeValue = Value
    Return Other.Values(0)
End Function
Private Function PointerWrite(ByVal Value As PointerPayload) As Integer ' LARGE: Value
    *Value.PointerValue = 7
    Return 1
End Function
Private Function ComputedIndex(ByVal Value As LargeValue) As Integer ' LARGE: Value
    Dim Destinations(0 To 255) As Integer
    Destinations(Value.Values(0)) = 1
    Return Destinations(0)
End Function
Private Function TargetWidth(ByVal Value As PointerSized) As Integer ' LARGE64: Value
    Return 1
End Function
Private Function CompoundWrite(ByVal Value As LargeValue) As Integer
    Value.Values(0) += 1
    Return 1
End Function
Private Function LocalEscape(ByVal Value As LargeValue) As Integer
    Dim Other As LargeValue Ptr = @Value
    Other->Values(0) = 1
    Return 1
End Function
Private Function ReferenceEscape(ByVal Value As LargeValue) As Integer
    Dim ByRef Other As LargeValue = Value
    Other.Values(0) = 1
    Return 1
End Function
Private Function ForeignValue Cdecl(ByVal Value As LargeValue) As Integer
    Return Value.Values(0)
End Function
Type Worker
    StateValue As Integer
    Declare Function ReadValue(ByVal Value As LargeValue) As Integer
End Type
Function Worker.ReadValue(ByVal Value As LargeValue) As Integer
    Return Value.Values(0)
End Function
Type MethodValue
    Values(0 To 511) As UByte
    Declare Const Function ReadValue() As Integer
    Declare Function MutableRead() As Integer
End Type
Function MethodValue.ReadValue() As Integer
    Return Values(0)
End Function
Function MethodValue.MutableRead() As Integer
    Return Values(0)
End Function
Private Function ConstMethod(ByVal Value As MethodValue) As Integer ' LARGE: Value
    Return Value.ReadValue()
End Function
Private Function MutableMethod(ByVal Value As MethodValue) As Integer
    Return Value.MutableRead()
End Function
Private Function DescriptorValue(Value() As LargeValue) As Integer
    Return Value(0).Values(0)
End Function
' end of byval_boundaries.bas
