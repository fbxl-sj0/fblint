' Project: fb-linter getter/field consistency
' File: test_misnamed_getters.bas
' Purpose: Probe valid native instance getters and selected field identities.
' Responsibilities: Trivial return styles, nested records and negative controls.
' This file intentionally does NOT execute getters or rewrite field choices.
#lang "fb"

Type GetterData
    expected As Long
    other As Long
    different As Double
    addressed As Long
    referenced As Long
    case_fold As Long
    from_global As Long
    view As Long
    correct As Long
    with_param As Long
    extra_statement As Long
    computed As Long
    casted As Long
End Type

Dim Shared global_payload As GetterData

Type GetterOwner
    payload As GetterData
    Declare Function expected() As Long
    Declare Function other() As Long
    Declare Function unmatched() As Long
    Declare Function different() As Double
    Declare Function addressed() As Long Ptr
    Declare Function referenced() ByRef As Long
    Declare Function CASE_FOLD() As Long
    Declare Function from_global() As Long
    Declare Property view() As Long
    Declare Function correct() As Long
    Declare Function with_param(ByVal input_value As Long) As Long
    Declare Function extra_statement() As Long
    Declare Function computed() As Long
    Declare Function casted() As Long
End Type

Function GetterOwner.expected() As Long ' GETTER: Function
    Return payload.other
End Function

Function GetterOwner.other() As Long ' GETTER: Function
    Function = This.payload.expected
End Function

Function GetterOwner.unmatched() As Long
    Return payload.other
End Function

Function GetterOwner.different() As Double
    Return payload.other
End Function

Function GetterOwner.addressed() As Long Ptr ' GETTER: Function
    Return @payload.other
End Function

Function GetterOwner.referenced() ByRef As Long ' GETTER: Function
    Return payload.other
End Function

Function GetterOwner.CASE_FOLD() As Long ' GETTER: Function
    Return payload.other
End Function

Function GetterOwner.from_global() As Long ' GETTER: Function
    Return global_payload.other
End Function

Property GetterOwner.view() As Long ' GETTER: Property
    Return payload.other
End Property

Function GetterOwner.correct() As Long
    Return payload.correct
End Function

Function GetterOwner.with_param(ByVal input_value As Long) As Long
    Return payload.other
End Function

Function GetterOwner.extra_statement() As Long
    Print 1
    Return payload.other
End Function

Function GetterOwner.computed() As Long
    Return payload.other + 0
End Function

Function GetterOwner.casted() As Long
    Return CLng(payload.other)
End Function

' end of test_misnamed_getters.bas
