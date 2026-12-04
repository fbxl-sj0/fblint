' Project: fb-linter upstream audit
' File: test_length_api.bas
' Purpose: Probe compiler-owned length and emptiness method signatures.
' Responsibilities: Real member identity and API shape controls.
' This file intentionally does NOT infer that an arbitrary type is a collection.
#lang "fb"

Type LengthOnly
    Count As UInteger
    ' LENGTH: Declare
    Declare Function Len() As UInteger
End Type

Function LengthOnly.Len() As UInteger
    Return Count
End Function

Type CompleteLength
    Count As UInteger
    Declare Const Function Len() As UInteger
    Declare Const Function IsEmpty() As Boolean
End Type

Const Function CompleteLength.Len() As UInteger
    Return Count
End Function

Const Function CompleteLength.IsEmpty() As Boolean
    Return Count = 0
End Function

Type PrivateLength
    Count As Long
Private:
    Declare Function Len() As UInteger
End Type

Type NonintegerLength
    Count As Long
    Declare Function Len() As String
End Type

Type StaticLength
    Count As Long
    Declare Static Function Len() As UInteger
End Type

Type ArgumentLength
    Count As Long
    Declare Function Len(ByVal scale As Long = 1) As UInteger
End Type

Type ReferenceLength
    Count As Long
    Declare Function Len() ByRef As UInteger
End Type

Type PrivateCompanion
    Count As Long
    ' LENGTH: Declare
    Declare Function Len() As UInteger
Private:
    Declare Function IsEmpty() As Boolean
End Type

Type WrongCompanionResult
    Count As Long
    ' LENGTH: Declare
    Declare Function Len() As UInteger
    Declare Function is_empty() As Long
End Type

Type StaticCompanion
    Count As Long
    ' LENGTH: Declare
    Declare Function Len() As UInteger
    Declare Static Function IsEmpty() As Boolean
End Type

Type ConstCompanionMismatch
    Count As Long
    ' LENGTH: Declare
    Declare Const Function Len() As UInteger
    Declare Function IsEmpty() As Boolean
End Type

Type MutableWithConstCompanion
    Count As Long
    Declare Function Len() As UInteger
    Declare Const Function is_empty() As Boolean
End Type

Type ArgumentCompanion
    Count As Long
    ' LENGTH: Declare
    Declare Function Len() As UInteger
    Declare Function IsEmpty(ByVal scale As Long = 1) As Boolean
End Type

Type OverloadedCompanion
    Count As Long
    Declare Function Len() As UInteger
    Declare Function IsEmpty Overload(ByVal scale As Long) As Boolean
    Declare Const Function IsEmpty Overload() As Boolean
End Type

Type BaseCompanion Extends Object
    Declare Const Function IsEmpty() As Boolean
End Type

Type InheritedCompanion Extends BaseCompanion
    Declare Const Function Len() As UInteger
End Type

Type HiddenCompanion Extends BaseCompanion
    ' LENGTH: Declare
    Declare Function Len() As UInteger
    IsEmpty As Long
End Type

Type OperatorLength
    Count As Long
End Type
' LENGTH: Declare
Declare Operator Len(ByRef item As Const OperatorLength) As Integer

Operator Len(ByRef item As Const OperatorLength) As Integer
    Return item.Count
End Operator

Type PropertyLength
    Count As Long
    ' LENGTH: Declare
    Declare Property Len() As UInteger
End Type

Type CompleteProperty
    Count As Long
    Declare Const Property Len() As UInteger
    Declare Const Property IsEmpty() As Boolean
End Type

Type OuterApi
    Count As Long
Private:
    Type PrivateOwner
        Count As Long
        Declare Function Len() As UInteger
    End Type
End Type

Type BooleanLength
    Count As Long
    Declare Function Len() As Boolean
End Type

#macro CreateLengthType(type_id)
    Type type_id
        Count As Long
        Declare Function Len() As UInteger
    End Type
#endmacro
' LENGTH: CreateLengthType
CreateLengthType(GeneratedLength)

' end of test_length_api.bas
