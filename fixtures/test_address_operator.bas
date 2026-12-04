' Project: fb-linter upstream audit
' File: test_address_operator.bas
' Purpose: Exercise native address-of overload declarations and their controls.
' Responsibilities: Canonical bodies, visibility, aliases and macro sites.
' This file intentionally does NOT execute declaration-only or unsafe operators.
#lang "fb"
Const AddressContractVersion As Integer = 1

Type AddressView
    Padding As Integer
    Payload As Integer
    Declare Operator @() As Integer Ptr ' ADDRESS: positive
End Type
Operator AddressView.@() As Integer Ptr
    Return @This.Payload
End Operator

Type HiddenAddressView
Private:
    Payload As Integer
    Declare Operator @() As Integer Ptr ' ADDRESS: positive
End Type
Operator HiddenAddressView.@() As Integer Ptr
    Return @This.Payload
End Operator

Type DeclarationOnlyAddressView
    Payload As Integer
    Declare Operator @() As Integer Ptr ' ADDRESS: positive
End Type

Namespace AddressNamespace
    Type QualifiedAddressView
        Payload As Integer
        Declare Operator @() As Integer Ptr ' ADDRESS: positive
    End Type
    Operator QualifiedAddressView.@() As Integer Ptr
        Return @This.Payload
    End Operator
End Namespace

Type NonAddressOperators
    Payload As Integer
    Declare Operator Cast() As Integer
    Declare Operator Let(ByRef OtherValue As NonAddressOperators)
End Type
Operator NonAddressOperators.Cast() As Integer
    Return This.Payload
End Operator
Operator NonAddressOperators.Let(ByRef OtherValue As NonAddressOperators)
    This.Payload = OtherValue.Payload
End Operator
Operator +(ByRef Lhs As NonAddressOperators, ByRef Rhs As NonAddressOperators) As Integer
    Return Lhs.Payload + Rhs.Payload
End Operator
Operator And(ByRef Lhs As NonAddressOperators, ByRef Rhs As NonAddressOperators) As Integer
    Return Lhs.Payload And Rhs.Payload
End Operator
Operator &(ByRef Lhs As NonAddressOperators, ByRef Rhs As NonAddressOperators) As String
    Return Str(Lhs.Payload) & Str(Rhs.Payload)
End Operator

Declare Function AddressNamedRoutine Alias "operator&"(ByVal Value As Integer) As Integer

#macro ADDRESS_MEMBER()
    Declare Operator @() As Integer Ptr
#endmacro
Type MacroAddressView
    Payload As Integer
    ADDRESS_MEMBER()
End Type
Operator MacroAddressView.@() As Integer Ptr ' ADDRESS: positive
    Return @This.Payload
End Operator

#macro ADDRESS_BODY(TypeName)
Operator TypeName.@() As Integer Ptr
    Return @This.Payload
End Operator
#endmacro
Type MacroBodyAddressView
    Payload As Integer
    Declare Operator @() As Integer Ptr ' ADDRESS: positive
End Type
ADDRESS_BODY(MacroBodyAddressView)

Type ConstAddressView
    Payload As Integer
    Declare Const Operator @() As Const Integer Ptr ' ADDRESS: positive
End Type
Const Operator ConstAddressView.@() As Const Integer Ptr
    Return @This.Payload
End Operator

#macro ADDRESS_ONLY()
Type GeneratedAddressView
    Payload As Integer
    Declare Operator @() As Any Ptr
End Type
#endmacro
ADDRESS_ONLY() ' ADDRESS: unlocated

#macro ADDRESS_GENERATED()
Type GeneratedBodyAddressView
    Payload As Integer
    Declare Operator @() As Integer Ptr
End Type
Operator GeneratedBodyAddressView.@() As Integer Ptr
    Return @This.Payload
End Operator
#endmacro
ADDRESS_GENERATED() ' ADDRESS: invocation

#if 0
Type InactiveAddressView
    Declare Operator @() As Integer Ptr
End Type
#endif
' Declare Operator @() As Integer Ptr is not a source declaration here.
Print "Operator @ is not a declaration inside a literal"

' end of test_address_operator.bas
