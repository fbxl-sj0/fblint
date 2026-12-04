' Project: fb-linter upstream rule studies
' File: public_methods.bas
' Purpose: Exercise actual type ownership and visibility for public API budgets.
' Responsibilities: Direct/inherited members, accessors, overloads and scaffolding.
' This file intentionally does NOT infer ownership from qualified source names.

#lang "fb"

#Include Once "public_methods_limits.bi"

Namespace ApiBudgetStudy

Type RootMuted Extends Object ' SUPPRESSED-PUBLIC: 2; FB-LINTER: DISABLE-LINE FBL-DESIGN-010 -- deliberate fixture
    Declare Sub firstEntry()
    Declare Sub secondEntry()
End Type

Type ParentApi Extends Object ' EXPECT-PUBLIC: 2
    Declare Virtual Sub visible()
    Declare Sub _alsoPublic()
    Declare Virtual Destructor()
Protected:
    Declare Sub protectedHelper()
Private:
    Declare Sub privateHelper()
End Type

Type ChildApi Extends ParentApi ' EXPECT-PUBLIC: 6
    Declare Sub visible() Override
    Declare Static Sub staticEntry()
    Declare Function choose Overload(ByVal inputValue As Integer) As Integer
    Declare Function choose Overload(ByVal inputValue As Double) As Integer
    Declare Property storedValue() As Integer
    Declare Property storedValue(ByVal inputValue As Integer)
    Declare Constructor()
    Declare Destructor()
    Declare Operator Cast() As Integer
    callback As Sub(ByVal inputValue As Integer)
Protected:
    Declare Sub protectedChild()
Private:
    payload As Integer
    Declare Sub privateChild()
End Type

' A declaration contributes to the interface even without a body in this root.
' Non-Object types require actual instance storage; fields are not methods.
Type DeclaredOnly ' EXPECT-PUBLIC: 2
    storageToken As Integer
    Declare Sub firstEntry()
    Declare Static Sub secondEntry()
End Type

' Managed fields can generate special routines. They are not declared APIs.
Type ManagedRecord ' EXPECT-PUBLIC: 0
    textValue As String
End Type

Type Container ' EXPECT-PUBLIC: 1
    storageToken As Integer
    Type Inner ' EXPECT-PUBLIC: 1
        storageToken As Integer
        Declare Sub innerEntry()
    End Type
    Declare Sub outerEntry()
End Type

Sub ParentApi.visible()
    Print 10
End Sub

Sub ParentApi._alsoPublic()
    Print 20
End Sub

Destructor ParentApi()
End Destructor

Sub ParentApi.protectedHelper()
    Print 30
End Sub

Sub ParentApi.privateHelper()
    Print 40
End Sub

Sub ChildApi.visible()
    Print 11
End Sub

Sub ChildApi.staticEntry()
    Print 12
End Sub

Function ChildApi.choose(ByVal inputValue As Integer) As Integer
    Return inputValue + 1
End Function

Function ChildApi.choose(ByVal inputValue As Double) As Integer
    Return CInt(inputValue) + 2
End Function

Property ChildApi.storedValue() As Integer
    Return payload
End Property

Property ChildApi.storedValue(ByVal inputValue As Integer)
    payload = inputValue
End Property

Constructor ChildApi()
    payload = 0
    callback = 0
End Constructor

Destructor ChildApi()
    payload = 0
End Destructor

Operator ChildApi.Cast() As Integer
    Return payload
End Operator

Sub ChildApi.protectedChild()
    Print 50
End Sub

Sub ChildApi.privateChild()
    Print 60
End Sub

Sub Container.Inner.innerEntry()
    Print 70
End Sub

Sub Container.outerEntry()
    Print 80
End Sub

End Namespace

Dim As ApiBudgetStudy.ChildApi instance
instance.visible()
ApiBudgetStudy.ChildApi.staticEntry()
Print instance.choose(12)
Print instance.choose(12.0)
instance.storedValue = 7
Print instance.storedValue
Dim As ApiBudgetStudy.ManagedRecord recordValue
recordValue.textValue = "managed"

' end of public_methods.bas
