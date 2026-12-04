' Project: fb-linter length API qualification
' File: test_length_api_edges.bas
' Purpose: Exercise lookup boundaries and native result/receiver distinctions.
' Responsibilities: Non-BMP columns, overloads, inheritance and alias controls.
' This file intentionally does NOT execute the declared APIs or assert purity.
#lang "fb"

Type UnicodeLength
    Count As Long
    ' LENGTH: Declare
    /' column 😀 '/ Declare Function Len() As ULongInt
End Type

Type EmptyByReference
    Count As Long
    ' LENGTH: Declare
    Declare Function Len() As LongInt
    Declare Function IsEmpty() ByRef As Boolean
End Type

Type PointerLength
    Count As Long
    Declare Function Len() As Long Ptr
End Type

Enum LengthCategory
    SomeLength
End Enum
Type EnumLength
    Count As Long
    Declare Function Len() As LengthCategory
End Type

Type OverloadedLength
    Count As Long
    ' LENGTH: Declare
    Declare Function Len Overload() As UInteger
    Declare Function Len Overload(ByVal scale As Long) As UInteger
End Type

Type HiddenPrivateBase Extends Object
Private:
    Declare Function IsEmpty() As Boolean
End Type
Type PrivateBaseCompanion Extends HiddenPrivateBase
    ' LENGTH: Declare
    Declare Function Len() As UInteger
End Type

Type MutableBase Extends Object
    Declare Function is_empty() As Boolean
End Type
Type ConstDerivedLength Extends MutableBase
    ' LENGTH: Declare
    Declare Const Function Len() As UInteger
End Type

Type HiddenArgumentCompanion Extends MutableBase
    ' LENGTH: Declare
    Declare Function Len() As UInteger
    Declare Function is_empty(ByVal unused_value As Long) As Boolean
End Type

Type PublicBoolean As Boolean
Type AliasedResult
    Count As Long
    Declare Function Len() As Long
    Declare Function IsEmpty() As PublicBoolean
End Type

Type BothCompanionNames
    Count As Long
    Declare Const Function Len() As ULong
    Declare Function is_empty() As Long
    Declare Const Function IsEmpty() As Boolean
End Type

Type CompleteOperator
    Count As Long
    Declare Const Function IsEmpty() As Boolean
End Type
Declare Operator Len(ByRef item As Const CompleteOperator) As Integer

Type MutableOperator
    Count As Long
    Declare Const Function is_empty() As Boolean
End Type
Declare Operator Len(ByRef item As MutableOperator) As Integer

Type ConstOperatorMismatch
    Count As Long
    Declare Function IsEmpty() As Boolean
End Type
' LENGTH: Declare
Declare Operator Len(ByRef item As Const ConstOperatorMismatch) As Integer

Type ProtectedLength
    Count As Long
Protected:
    Declare Function Len() As UInteger
End Type

' end of test_length_api_edges.bas
