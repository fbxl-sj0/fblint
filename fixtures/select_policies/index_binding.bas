' Project: fb-linter assignment regression discovery
' File: index_binding.bas
' Purpose: Ensure hidden accessor calls are not treated as pure storage paths.
' Responsibilities: BYREF indexing, overloaded arrow and pointer conversion.
' This file intentionally does NOT execute its effectful accessors.

#lang "fb"

Type IndexedRecord
    Stored(0 To 1) As Integer
    CurrentIndex As Integer
    Declare Operator [](ByVal RequestedIndex As Integer) ByRef As Integer
End Type
Operator IndexedRecord.[](ByVal RequestedIndex As Integer) ByRef As Integer
    CurrentIndex = (CurrentIndex + 1) Mod 2
    Return Stored((RequestedIndex + CurrentIndex) Mod 2)
End Operator

Type ArrowRecord
    Stored As Integer
End Type
Operator ->(ByRef Value As ArrowRecord) As ArrowRecord
    Value.Stored += 1
    Return Value
End Operator

Type ConvertedRecord
    Stored As Integer
    Declare Operator Cast() As Integer Ptr
End Type
Operator ConvertedRecord.Cast() As Integer Ptr
    Stored += 1
    Return @Stored
End Operator

Sub EffectfulPlaces()
    Dim Indexed As IndexedRecord
    Dim ArrowValue As ArrowRecord
    Dim Converted As ConvertedRecord

    Indexed[0] = Indexed[0] ' QUIET: each access invokes a state-changing getter.
    ArrowValue->Stored = ArrowValue->Stored ' QUIET: overloaded arrow mutates its receiver.
    *Cast(Integer Ptr, Converted) = *Cast(Integer Ptr, Converted) ' QUIET: conversion invokes a method.
End Sub

Sub OrdinaryAssignment()
    Dim OrdinaryValue As Integer
    OrdinaryValue = OrdinaryValue ' SELF: OrdinaryValue@1
End Sub

' end of index_binding.bas
