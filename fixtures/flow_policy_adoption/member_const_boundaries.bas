' Project: fb-linter member const qualification
' File: member_const_boundaries.bas
' Purpose: Exercise positive and rejected logical-constness boundaries.
' Responsibilities: Field visibility, calls, mutation, escape and interface controls.
' This file intentionally does NOT depend on a linter rewrite.

#Lang "fb"

Function ReadByValue(ByVal Value As Long) As Long
    Return Value
End Function

Function ReadByConstReference(ByRef Value As Const Long) As Long
    Return Value
End Function

Function ChangeByReference(ByRef Value As Long) As Long
    Value += 1
    Return Value
End Function

Type NestedMeter
    Value As Long
    Declare Function ReadMutable() As Long
    Declare Const Function ReadConst() As Long
End Type

Function NestedMeter.ReadMutable() As Long ' EXPECT: FBL-METH-009
    Return Value
End Function

Const Function NestedMeter.ReadConst() As Long
    Return Value
End Function

Type BoundaryMeter
Public:
    PublicValue As Long
    PublicPointer As Long Ptr
    Nested As NestedMeter
    Declare Function ReadPublic() As Long
    Declare Function ReadPrivateScalar() As Long
    Declare Function ReadPublicPointer() As Long
    Declare Function ReadConstMethod() As Long
    Declare Function ReadByValueCall() As Long
    Declare Function ReadByConstCall() As Long
    Declare Function PassReceiverConst() As Long
    Declare Function ReadNestedConst() As Long
    Declare Function ReadNestedMutable() As Long
    Declare Function ReadMixed() As Long
    Declare Function ChangeField() As Long
    Declare Function ChangeThroughPointer() As Long
    Declare Function EscapeReceiver(ByRef OutputValue As BoundaryMeter Ptr) As Long
    Declare Function ReadPrivatePointer() As Long
    Declare Function ReadPrivateString() As Long
    Declare Function ReadPrivateConstMethod() As Long
    Declare Function ReadNonConstMethod() As Long
    Declare Function PassMutableField() As Long
    Declare Function NoReceiver() As Long
    Declare Sub EmptyBody()
    Declare Const Function ExistingConst() As Long
Private:
    PrivateValue As Long
    PrivatePointer As Long Ptr
    PrivateText As String
    Declare Const Function PrivateConstMethod() As Long
End Type

Function ReadConstMeter(ByRef Meter As Const BoundaryMeter) As Long
    Return Meter.PublicValue
End Function

Function BoundaryMeter.ReadPublic() As Long ' EXPECT: FBL-METH-009
    Return This.PublicValue
End Function

Function BoundaryMeter.ReadPrivateScalar() As Long ' EXPECT: FBL-METH-009
    Return PrivateValue
End Function

Function BoundaryMeter.ReadPublicPointer() As Long ' EXPECT: FBL-METH-009
    Return *PublicPointer
End Function

Function BoundaryMeter.ReadConstMethod() As Long ' EXPECT: FBL-METH-009
    Return ExistingConst()
End Function

Function BoundaryMeter.ReadByValueCall() As Long ' EXPECT: FBL-METH-009
    Return ReadByValue(PublicValue)
End Function

Function BoundaryMeter.ReadByConstCall() As Long ' EXPECT: FBL-METH-009
    Return ReadByConstReference(PublicValue)
End Function

Function BoundaryMeter.PassReceiverConst() As Long ' EXPECT: FBL-METH-009
    Return ReadConstMeter(This)
End Function

Function BoundaryMeter.ReadNestedConst() As Long ' EXPECT: FBL-METH-009
    Return Nested.ReadConst()
End Function

Function BoundaryMeter.ReadNestedMutable() As Long
    Return Nested.ReadMutable()
End Function

Function BoundaryMeter.ReadMixed() As Long ' EXPECT: FBL-METH-009
    Return PublicValue + PrivateValue
End Function

Function BoundaryMeter.ChangeField() As Long
    PublicValue += 1
    Return PublicValue
End Function

Function BoundaryMeter.ChangeThroughPointer() As Long
    *PublicPointer += 1
    Return *PublicPointer
End Function

Function BoundaryMeter.EscapeReceiver(ByRef OutputValue As BoundaryMeter Ptr) As Long
    OutputValue = @This
    Return PublicValue
End Function

Function BoundaryMeter.ReadPrivatePointer() As Long
    Return *PrivatePointer
End Function

Function BoundaryMeter.ReadPrivateString() As Long
    Return Len(PrivateText)
End Function

Function BoundaryMeter.ReadPrivateConstMethod() As Long
    Return PrivateConstMethod()
End Function

Function BoundaryMeter.ReadNonConstMethod() As Long
    Return ReadPublic()
End Function

Function BoundaryMeter.PassMutableField() As Long
    Return ChangeByReference(PublicValue)
End Function

Function BoundaryMeter.NoReceiver() As Long
    Return 42
End Function

Sub BoundaryMeter.EmptyBody()
End Sub

Const Function BoundaryMeter.ExistingConst() As Long
    Return PublicValue
End Function

Const Function BoundaryMeter.PrivateConstMethod() As Long
    Return PrivateValue
End Function

Type VirtualMeter Extends Object
    Value As Long
    Declare Virtual Function ReadValue() As Long
End Type

Function VirtualMeter.ReadValue() As Long
    Return Value
End Function

Type OverrideMeter Extends VirtualMeter
    Declare Function ReadValue() As Long Override
End Type

Function OverrideMeter.ReadValue() As Long
    Return Value
End Function

' end of member_const_boundaries.bas
