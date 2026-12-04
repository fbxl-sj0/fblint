' Project: fb-linter regression tests
' File: test_copy_advanced.bas
' Purpose: Cover storage and dispatch boundaries of compiler-backed copies.
' Responsibilities: Nested members, virtual calls, indices and continued headers.
' This file intentionally does NOT dereference the deliberate pointer copies.

#Lang "fb"
Type NestedMember
    Value As Long
    Declare Sub Change()
End Type
Sub NestedMember.Change()
    This.Value += 1
End Sub
Type NestedCopy
    Member As NestedMember
    Declare Constructor(ByRef InputValue As NestedCopy)
End Type
Constructor NestedCopy(ByRef InputValue As NestedCopy) ' EXPECT: FBL-CTOR-002
    InputValue.Member.Change()
    This.Member.Value = InputValue.Member.Value
End Constructor

Type VirtualBase Extends Object
    Value As Long
    Declare Constructor()
    Declare Constructor(ByRef InputValue As Const VirtualBase)
    Declare Virtual Sub Change()
End Type
Constructor VirtualBase()
    Value = 0
End Constructor
Constructor VirtualBase(ByRef InputValue As Const VirtualBase)
    Value = InputValue.Value
End Constructor
Sub VirtualBase.Change()
    This.Value += 1
End Sub
Type VirtualCopy Extends VirtualBase
    Declare Constructor(ByRef InputValue As VirtualCopy)
End Type
Constructor VirtualCopy(ByRef InputValue As VirtualCopy) ' EXPECT: FBL-CTOR-002
    Base(InputValue)
    InputValue.Change()
End Constructor

Type IndexedCopy
    Address As Long Ptr
    Declare Constructor(ByRef InputValue As Const IndexedCopy)
End Type
Constructor IndexedCopy(ByRef InputValue As Const IndexedCopy) ' EXPECT: FBL-CTOR-002
    Dim ItemIndex As Long = 1
    InputValue.Address[ItemIndex] = 42
    This.Address = InputValue.Address
End Constructor

Type ContinuedCopy
    Value As Long
    Declare Constructor(ByRef InputValue As ContinuedCopy)
End Type
Constructor ContinuedCopy _ ' EXPECT: FBL-CTOR-002
    (ByRef InputValue As ContinuedCopy)
    InputValue.Value = 42
    This.Value = InputValue.Value
End Constructor

Type StatefulGrandparent
    Value As Long
    Declare Constructor()
    Declare Constructor(ByRef InputValue As Const StatefulGrandparent)
End Type
Constructor StatefulGrandparent()
    Value = 10
End Constructor
Constructor StatefulGrandparent(ByRef InputValue As Const StatefulGrandparent)
    Value = InputValue.Value
End Constructor
Type EmptyMiddle Extends StatefulGrandparent
    Declare Constructor()
End Type
Constructor EmptyMiddle()
End Constructor
Type DescendantCopy Extends EmptyMiddle
    Extra As Long
    Declare Constructor()
    Declare Constructor(ByRef InputValue As Const DescendantCopy)
End Type
Constructor DescendantCopy()
    Extra = 0
End Constructor
Constructor DescendantCopy(ByRef InputValue As Const DescendantCopy) ' EXPECT: FBL-CTOR-001
    This.Extra = InputValue.Extra
End Constructor

Dim MiddleSource As EmptyMiddle
MiddleSource.Value = 42
Dim MiddleCopy As EmptyMiddle = MiddleSource
If MiddleCopy.Value <> 42 Then End 1
Dim DescendantSource As DescendantCopy
DescendantSource.Value = 42
DescendantSource.Extra = 7
Dim DescendantValue As DescendantCopy = DescendantSource
If DescendantValue.Value <> 10 OrElse DescendantValue.Extra <> 7 Then End 1
Print "grandparent-source="; DescendantSource.Value; ":grandparent-copy="; DescendantValue.Value

' end of test_copy_advanced.bas
