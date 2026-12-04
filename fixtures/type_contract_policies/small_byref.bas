' Project: fb-linter small immutable reference policy
' File: small_byref.bas
' Purpose: Exercise copyable target-sized references and lifetime boundaries.
' Responsibilities: Positive formals, aliases, results and raw pointer controls.
' This file intentionally does NOT change interfaces or execute unsafe references.
Type SmallValue
    FieldValue As Long
End Type
Type WideValue
    FieldValue As LongInt
End Type
Type LargeValue
    Values(0 To 31) As Long
End Type
Enum Colour
    Blue = 1
    Red = 2
End Enum
Dim Shared GlobalValue As Long
Declare Function Observe(ByRef Value As Const Long) As Long
Declare Function Borrow(ByRef Value As Const Long) ByRef As Const Long
Private Function ScalarRead(ByRef Value As Const Long) As Long ' SMALL: Value
    Return Value + 1
End Function
Private Function ObjectRead(ByRef Value As Const SmallValue) As Long ' SMALL: Value
    Return Value.FieldValue
End Function
Private Function EnumRead(ByRef Value As Const Colour) As Long ' SMALL: Value
    Return Value
End Function
Private Function WideRead(ByRef Value As Const WideValue) As LongInt ' SMALL64: Value
    Return Value.FieldValue
End Function
Private Function UnusedRead(ByRef Value As Const Long) As Long ' SMALL: Value
    Return 1
End Function
Private Function AliasRead(ByRef Value As Const Long) As Long ' SMALL: Value
    Dim ByRef Other As Const Long = Value
    Return Other
End Function
Private Function CallRead(ByRef Value As Const Long) As Long ' SMALL: Value
    Return Observe(Value)
End Function
Private Function CallReferenceRead(ByRef Value As Const Long) As Long ' SMALL: Value
    Return Borrow(Value)
End Function
Private Function IndependentReference(ByRef Value As Const Long) ByRef As Const Long ' SMALL: Value
    Return GlobalValue
End Function
Private Function ReturnedReference(ByRef Value As Const Long) ByRef As Const Long
    Return Value
End Function
Private Function ReturnedAlias(ByRef Value As Const Long) ByRef As Const Long
    Dim ByRef Other As Const Long = Value
    Return Other
End Function
Private Function ReturnedCall(ByRef Value As Const Long) ByRef As Const Long
    Return Borrow(Value)
End Function
Private Function MutableReference(ByRef Value As Long) As Long
    Return Value
End Function
Private Function ManagedReference(ByRef Value As Const String) As Long
    Return Len(Value)
End Function
Private Function BigReference(ByRef Value As Const LargeValue) As Long
    Return Value.Values(0)
End Function
Private Function PointerAddress(ByRef Value As Const Long) As Long
    Dim Other As Const Long Ptr = @Value
    Return *Other
End Function
Private Function UnrelatedPointer(ByRef Value As Const Long) As Long
    Dim Other As Any Ptr
    Return Value
End Function
Function PublicReference(ByRef Value As Const Long) As Long
    Return Value
End Function
Private Function ForeignReference Cdecl(ByRef Value As Const Long) As Long
    Return Value
End Function
' end of small_byref.bas
