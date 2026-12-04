' Project: fb-linter regression tests
' File: test_copy_signatures.bas
' Purpose: Check the useful FreeBASIC copy-LET interface convention.
' Responsibilities: Const sources, receiver qualifiers, dispatch and access.
' This file intentionally does NOT request C++-style assignment return values.

#Lang "fb"
Type MutableSource
    Value As Long
    Declare Operator Let(ByRef PrototypeName As MutableSource)
End Type
Type MutableAlias As MutableSource
Operator MutableSource.Let(ByRef InputValue As MutableAlias) ' EXPECT: FBL-CTOR-003
    This.Value = InputValue.Value
End Operator

Type ConstSource
    Value As Long
    Declare Operator Let(ByRef InputValue As Const ConstSource)
End Type
Operator ConstSource.Let(ByRef InputValue As Const ConstSource)
    This.Value = InputValue.Value
End Operator

Type ConstReceiver
    Value As Long
    Declare Const Operator Let(ByRef InputValue As Const ConstReceiver)
End Type
Const Operator ConstReceiver.Let(ByRef InputValue As Const ConstReceiver) ' EXPECT: FBL-CTOR-003
    ' Deliberate interface fixture: this operator cannot update its receiver.
End Operator

Type VirtualReceiver Extends Object
    Value As Long
    Declare Virtual Operator Let(ByRef InputValue As Const VirtualReceiver)
End Type
Operator VirtualReceiver.Let(ByRef InputValue As Const VirtualReceiver) ' EXPECT: FBL-CTOR-003
    This.Value = InputValue.Value
End Operator

Type PrivateCopy
    Value As Long
    Private:
    Declare Operator Let(ByRef InputValue As PrivateCopy)
End Type
Operator PrivateCopy.Let(ByRef InputValue As PrivateCopy)
    This.Value = InputValue.Value
End Operator

Type DeclaredOnly
    Value As Long
    Declare Operator Let(ByRef InputValue As DeclaredOnly) ' EXPECT: FBL-CTOR-003
End Type

Type ForeignSource
    Value As Long
End Type
Type OtherAssignment
    Value As Long
    Declare Operator Let(ByRef InputValue As ForeignSource)
End Type
Operator OtherAssignment.Let(ByRef InputValue As ForeignSource)
    This.Value = InputValue.Value
End Operator

' end of test_copy_signatures.bas
