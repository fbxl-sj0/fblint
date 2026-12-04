' Project: fb-linter regression fixtures
' File: test_member_contracts.bas
' Purpose: Exercise typed method contracts and receiver identity.
' Responsibilities: Exact findings, other-object accesses and runtime proof.
' This file intentionally does NOT change APIs or execute unsafe code.

#Lang "fb"
#Include "test_member_contracts.bi"

Function VisibilityBase.Narrowed() As Integer
    Return 10
End Function
Function VisibilityBase.Unchanged() As Integer
    Return 11
End Function
Function VisibilityBase.Widened() As Integer
    Return 12
End Function
Function VisibilityBase.PrivateSlot() As Integer
    Return 13
End Function
Function VisibilityChild.Narrowed() As Integer
    Return 20
End Function
Function VisibilityChild.Widened() As Integer
    Return 22
End Function
Function VisibilityChild.PrivateSlot() As Integer
    Return 23
End Function
Function VisibilityChild.Unchanged() As Integer
    Return 21
End Function
Function SuppressedVisibility.Narrowed() As Integer
    Return 30
End Function

Function ProtectedChild.Narrowed() As Integer
    Return 40
End Function
Function ProtectedChild.PrivateSlot() As Integer
    Return 43
End Function
Function ProtectedChild.Widened() As Integer
    Return 42
End Function

Dim MemberLogic.SharedCount As Integer = 9

Sub MemberLogic.UsesOwnField()
    Exposed += 1
    InternalState += 1
End Sub

Function MemberLogic.OtherObject(ByRef Other As MemberLogic) As Integer ' EXPECT: FBL-METH-002@OtherObject
    Return Other.Exposed
End Function

Function MemberLogic.OtherAlias(ByRef Other As MemberLogic) As Integer ' EXPECT: FBL-METH-002@OtherAlias
    Var ByRef AliasObject = Other
    Return AliasObject.Exposed
End Function

Function MemberLogic.CallsOther(ByRef Other As MemberLogic) As Integer ' EXPECT: FBL-METH-002@CallsOther
    Other.UsesOwnField()
    Return Other.Exposed
End Function

Function MemberLogic.StaticOnly() As Integer ' EXPECT: FBL-METH-002@StaticOnly
    Return SharedCount + StaticHelper()
End Function

Function MemberLogic.CompileTimeThis() As Integer
    Dim As TypeOf(This) LocalObject
    Return SizeOf(LocalObject)
End Function

Function MemberLogic.OwnAlias() As Integer
    Var ByRef AliasObject = This
    Return AliasObject.Exposed
End Function

Function MemberLogic.OwnAddress() As Any Ptr
    Return @This
End Function

#Define ThisValue This.Exposed
Function MemberLogic.MacroUsesThis() As Integer
    Return ThisValue
End Function

Function MemberLogic.SizeQueryThis() As Integer
    Return SizeOf(This)
End Function

Sub MemberLogic.WithReceiver()
    With This
        .Exposed += 1
    End With
End Sub

Function MemberLogic.AssemblyBody() As Integer
    ' Assembly may depend on an implicit ABI register without a named This.
    Asm
        nop
    End Asm
    Return 1
End Function

' The instance signature is retained for an established public interface.
Function MemberLogic.SuppressedReceiver() As Integer ' fblint: disable-line FBL-METH-002 -- SUPPRESSED: FBL-METH-002@SuppressedReceiver
    Return 40
End Function

Static Function MemberLogic.StaticHelper() As Integer
    Return 2
End Function

Sub AdapterLogic.SetValue(ByVal NewValue As Integer)
    WireValue = NewValue
End Sub

Constructor ConstructedRecord()
    StoredValue = 1
End Constructor

Namespace NestedMethods
Type Utility
Private:
    ReservedStorage As Integer
Public:
    Declare Function Overloaded(ByVal InputValue As Integer) As Integer
    Declare Function Overloaded(ByVal InputValue As Double) As Double
    Declare Const Function ImmutableMethod(ByVal InputValue As Integer) As Integer
End Type
Function Utility.Overloaded(ByVal InputValue As Integer) As Integer ' EXPECT: FBL-METH-002@Overloaded
    Return InputValue + 1
End Function
Function Utility.Overloaded( _ ' EXPECT: FBL-METH-002@Overloaded
    ByVal InputValue As Double) As Double
    Return InputValue + 2
End Function
Const Function Utility.ImmutableMethod(ByVal InputValue As Integer) As Integer ' EXPECT: FBL-METH-002@ImmutableMethod
    Return InputValue + 3
End Function
End Namespace

Dim As VisibilityChild ChildObject
Dim As VisibilityBase Ptr BaseView = @ChildObject
Print "base-view="; BaseView->Narrowed()
Print "child-view="; ChildObject.Widened()
Print "private-slot="; ChildObject.PrivateSlot()
Dim As MemberLogic FirstObject, SecondObject
SecondObject.Exposed = 6
Print "other-instance="; FirstObject.OtherObject(SecondObject)
Print "static-only="; FirstObject.StaticOnly()

' end of test_member_contracts.bas
