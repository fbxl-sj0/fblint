' Project: fb-linter large ByVal parameter policy
' File: large_byval.bas
' Purpose: Exercise target layout, source modes and immutable aggregate inputs.
' Responsibilities: Positive formals and mutation, lifetime and ABI controls.
' This file intentionally does NOT change passing modes or run unsafe paths.
Type LargeValue
    Values(0 To 511) As UByte
End Type
Type NestedValue
    Part As LargeValue
End Type
Type ExactValue
    Values(0 To 255) As UByte
End Type
Type ManagedValue
    Values(0 To 511) As UByte
    TextValue As String
End Type
Declare Function Observe(ByRef Value As Const LargeValue) As Integer
Declare Sub Mutate(ByRef Value As LargeValue)
Dim Shared EscapedAddress As Any Ptr
Private Function ReadValue(ByVal Value As LargeValue) As Integer ' LARGE: Value
    Return Value.Values(0)
End Function
Private Function UnusedValue(ByVal Value As LargeValue) As Integer ' LARGE: Value
    Return 1
End Function
Private Function ConstValue(ByVal Value As Const LargeValue) As Integer ' LARGE: Value
    Return Value.Values(0)
End Function
Private Function ReadNested(ByVal Value As NestedValue) As Integer ' LARGE: Value
    Return Value.Part.Values(0)
End Function
Private Function CopyValue(ByVal Value As LargeValue) As Integer ' LARGE: Value
    Dim Other As LargeValue = Value
    Return Other.Values(0)
End Function
Private Function ObserveValue(ByVal Value As LargeValue) As Integer ' LARGE: Value
    Return Observe(Value)
End Function
Private Function WriteValue(ByVal Value As LargeValue) As Integer
    Value.Values(0) = 1
    Return Value.Values(0)
End Function
Private Function SelfWrite(ByVal Value As LargeValue) As Integer
    Value = Value
    Return 1
End Function
Private Function MutatedValue(ByVal Value As LargeValue) As Integer
    Mutate(Value)
    Return 1
End Function
Private Function EscapingValue(ByVal Value As LargeValue) As Integer
    EscapedAddress = @Value
    Return 1
End Function
Private Function SmallValue(ByVal Value As ExactValue) As Integer
    Return Value.Values(0)
End Function
Private Function NoncopyValue(ByVal Value As ManagedValue) As Integer
    Return Len(Value.TextValue)
End Function
Private Function ReferenceValue(ByRef Value As LargeValue) As Integer
    Return Value.Values(0)
End Function
Private Function PointerValue(ByVal Value As LargeValue Ptr) As Integer
    Return Value->Values(0)
End Function
Function PublicValue(ByVal Value As LargeValue) As Integer
    Return Value.Values(0)
End Function
' end of large_byval.bas
