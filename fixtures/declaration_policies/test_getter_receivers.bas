' Project: fb-linter getter/field consistency
' File: test_getter_receivers.bas
' Purpose: Qualify actual receivers rather than only a field declaration owner.
' Responsibilities: Inherited fields and nested/global record receiver types.
' This file intentionally does NOT execute getters or imply Rust inheritance.
#lang "fb"

Type GetterBase
    in_base As Long
    other As Long
End Type

Type GetterDerived Extends GetterBase
    in_derived As Long
End Type

Dim Shared receiver_global As GetterDerived

Type NestedReceiver
    payload As GetterDerived
    Declare Function in_base() As Long
    Declare Function in_derived() As Long
End Type

Type GlobalReceiver
    storage As Long
    Declare Function in_derived() As Long
End Type

Function NestedReceiver.in_base() As Long ' GETTER: Function
    Return payload.other
End Function

Function NestedReceiver.in_derived() As Long ' GETTER: Function
    Return payload.other
End Function

Function GlobalReceiver.in_derived() As Long ' GETTER: Function
    Return receiver_global.other
End Function

' end of test_getter_receivers.bas
