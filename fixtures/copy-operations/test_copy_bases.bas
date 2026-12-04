' Project: fb-linter regression tests
' File: test_copy_bases.bas
' Purpose: Distinguish base default initialization from actual base copies.
' Responsibilities: Canonical roles, duplicate names, aliases and access policy.
' This file intentionally does NOT assert C++ undefined behavior in FreeBASIC.

#Lang "fb"

Namespace CopyFirst
    Type Parent
        Value As Long
        Declare Constructor()
        Declare Constructor(ByVal InitialValue As Long)
        Declare Constructor(ByRef InputValue As Const Parent)
    End Type
    Constructor Parent()
        Value = 10
    End Constructor
    Constructor Parent(ByVal InitialValue As Long)
        Value = InitialValue
    End Constructor
    Constructor Parent(ByRef InputValue As Const Parent)
        Value = InputValue.Value
    End Constructor
    Type ParentAlias As Parent
    Type Child Extends ParentAlias
        Extra As Long
        Declare Constructor()
        Declare Constructor(ByRef InputValue As Child)
    End Type
    Type ChildAlias As Child
    Constructor Child()
        Extra = 0
    End Constructor
    Constructor Child(ByRef RenamedInput As ChildAlias) ' EXPECT: FBL-CTOR-001
        This.Extra = RenamedInput.Extra
    End Constructor
    Type ExplicitDefault Extends Parent
        Declare Constructor(ByRef InputValue As ExplicitDefault)
    End Type
    Constructor ExplicitDefault(ByRef InputValue As ExplicitDefault) ' EXPECT: FBL-CTOR-001
        Base()
        This.Value = InputValue.Value
    End Constructor
    Type CustomBase Extends Parent
        Declare Constructor(ByRef InputValue As CustomBase)
    End Type
    Constructor CustomBase(ByRef InputValue As CustomBase)
        Base(InputValue.Value)
    End Constructor
    Type DelegatedBase Extends Parent
        Declare Constructor(ByVal InitialValue As Long)
        Declare Constructor(ByRef InputValue As DelegatedBase)
    End Type
    Constructor DelegatedBase(ByVal InitialValue As Long)
        Base(InitialValue)
    End Constructor
    Constructor DelegatedBase(ByRef InputValue As DelegatedBase)
        Constructor(InputValue.Value)
    End Constructor
End Namespace

Namespace CopySecond
    Type Parent
        Value As Long
        Declare Constructor()
        Declare Constructor(ByRef InputValue As Const Parent)
    End Type
    Constructor Parent()
        Value = 0
    End Constructor
    Constructor Parent(ByRef InputValue As Const Parent)
        Value = InputValue.Value
    End Constructor
    Type Child Extends Parent
        Declare Constructor(ByRef InputValue As Const Child)
    End Type
    Constructor Child(ByRef InputValue As Const Child)
        Base(InputValue)
        Dim Unrelated As Parent
        Unrelated.Value = InputValue.Value
    End Constructor
End Namespace

Type EmptyParent Extends Object
    Declare Constructor()
End Type
Constructor EmptyParent()
End Constructor
Type EmptyChild Extends EmptyParent
    Extra As Long
    Declare Constructor(ByRef InputValue As Const EmptyChild)
End Type
Constructor EmptyChild(ByRef InputValue As Const EmptyChild)
    Extra = InputValue.Extra
End Constructor

Type TrivialParent
    Value As Long
End Type
Type TrivialChild Extends TrivialParent
    Extra As Long
    Declare Constructor(ByRef InputValue As Const TrivialChild)
End Type
Constructor TrivialChild(ByRef InputValue As Const TrivialChild) ' EXPECT: FBL-CTOR-001
    Extra = InputValue.Extra
End Constructor

Type PrivateParent
    Value As Long
    Declare Constructor()
    Private:
    Declare Constructor(ByRef InputValue As Const PrivateParent)
End Type
Constructor PrivateParent()
    Value = 0
End Constructor
Constructor PrivateParent(ByRef InputValue As Const PrivateParent)
    Value = InputValue.Value
End Constructor
Type PrivateChild Extends PrivateParent
    Declare Constructor(ByRef InputValue As Const PrivateChild)
End Type
Constructor PrivateChild(ByRef InputValue As Const PrivateChild)
    This.Value = InputValue.Value
End Constructor

Type ProtectedParent
    Value As Long
    Declare Constructor()
    Protected:
    Declare Constructor(ByRef InputValue As Const ProtectedParent)
End Type
Constructor ProtectedParent()
    Value = 0
End Constructor
Constructor ProtectedParent(ByRef InputValue As Const ProtectedParent)
    Value = InputValue.Value
End Constructor
Type ProtectedChild Extends ProtectedParent
    Declare Constructor(ByRef InputValue As Const ProtectedChild)
End Type
Constructor ProtectedChild(ByRef InputValue As Const ProtectedChild) ' EXPECT: FBL-CTOR-001
    This.Value = InputValue.Value
End Constructor

Type OptionalParent
    Value As Long
    Declare Constructor(ByVal InitialValue As Long = 10)
    Declare Constructor(ByRef InputValue As Const OptionalParent)
End Type
Constructor OptionalParent(ByVal InitialValue As Long)
    Value = InitialValue
End Constructor
Constructor OptionalParent(ByRef InputValue As Const OptionalParent)
    Value = InputValue.Value
End Constructor
Type OptionalChild Extends OptionalParent
    Declare Constructor(ByRef InputValue As Const OptionalChild)
End Type
Constructor OptionalChild(ByRef InputValue As Const OptionalChild) ' EXPECT: FBL-CTOR-001
    ' This is still the compiler's default constructor, not another overload.
    Base(7)
    This.Value = InputValue.Value
End Constructor

Dim Original As CopyFirst.Child
Original.Value = 42
Dim Copied As CopyFirst.Child = Original
If Original.Value <> 42 OrElse Copied.Value <> 10 Then End 1
Print "source="; Original.Value; ":base-copy="; Copied.Value

' end of test_copy_bases.bas
