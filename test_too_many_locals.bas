' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_too_many_locals.bas
'
' Purpose:
'
'     Verify compiler-counted procedure-local symbol limits.
'
' Responsibilities:
'
'     - count compiler-resolved local variables, constants, and loop counters
'     - exclude parameters, UDT fields, shared symbols, and method state
'     - keep procedures at or below the threshold quiet
'
' This file intentionally does NOT contain:
'
'     - runtime behavior for the declarations
'     - compiler-less positive expectations

#lang "fb"

Dim Shared sharedState As Integer

Type LocalCountOwner
    ownerState As Integer
    Declare Sub MethodAtLimit(ByVal firstValue As Integer, _
        ByVal secondValue As Integer)
    Declare Sub MethodAboveLimit(ByVal firstValue As Integer, _
        ByVal secondValue As Integer)
End Type

Sub FifteenCountedBindings(ByVal seed As Integer)
    Dim local01 As Integer
    Dim local02 As Integer
    Dim local03 As Integer
    Dim local04 As Integer
    Dim local05 As Integer
    Dim local06 As Integer
    Dim local07 As Integer
    Dim local08 As Integer
    Dim local09 As Integer
    Dim local10 As Integer
    Dim local11 As Integer
    Dim localArray(0 To 1) As Integer
    Const localLimit As Integer = 10
    Static localState As Integer

    For inlineCounter As Integer = 1 To 2
        Print inlineCounter
    Next
End Sub

Sub SixteenCountedBindings(ByVal seed As Integer) ' EXPECT: FBL-DESIGN-001
    Dim local01 As Integer
    Dim local02 As Integer
    Dim local03 As Integer
    Dim local04 As Integer
    Dim local05 As Integer
    Dim local06 As Integer
    Dim local07 As Integer
    Dim local08 As Integer
    Dim local09 As Integer
    Dim local10 As Integer
    Dim local11 As Integer
    Dim localArray(0 To 1) As Integer
    Const localLimit As Integer = 10
    Static localState As Integer
    Dim localExtra As Integer

    For inlineCounter As Integer = 1 To 2
        Print inlineCounter
    Next
End Sub

Sub SeventeenCountedBindings(ByVal seed As Integer) ' EXPECT: FBL-DESIGN-001
    Dim local01 As Integer
    Dim local02 As Integer
    Dim local03 As Integer
    Dim local04 As Integer
    Dim local05 As Integer
    Dim local06 As Integer
    Dim local07 As Integer
    Dim local08 As Integer
    Dim local09 As Integer
    Dim local10 As Integer
    Dim local11 As Integer
    Dim localArray(0 To 1) As Integer
    Const localLimit As Integer = 10
    Static localState As Integer
    Dim localExtra01 As Integer
    Dim localExtra02 As Integer

    For inlineCounter As Integer = 1 To 2
        Print inlineCounter
    Next
End Sub

Sub LocalSharedBindingIsNotCounted(ByVal seed As Integer)
    Dim local01 As Integer
    Dim local02 As Integer
    Dim local03 As Integer
    Dim local04 As Integer
    Dim local05 As Integer
    Dim local06 As Integer
    Dim local07 As Integer
    Dim local08 As Integer
    Dim local09 As Integer
    Dim local10 As Integer
    Dim local11 As Integer
    Dim local12 As Integer
    Dim local13 As Integer
    Dim local14 As Integer
    Print sharedState
End Sub

Sub LocalCountOwner.MethodAtLimit(ByVal firstValue As Integer, _
    ByVal secondValue As Integer)
    Dim local01 As Integer
    Dim local02 As Integer
    Dim local03 As Integer
    Dim local04 As Integer
    Dim local05 As Integer
    Dim local06 As Integer
    Dim local07 As Integer
    Dim local08 As Integer
    Dim local09 As Integer
    Dim local10 As Integer
    Dim local11 As Integer
    Dim localArray(0 To 1) As Integer
    Const localLimit As Integer = 10
    Static localState As Integer

    For inlineCounter As Integer = 1 To 2
        Print inlineCounter
    Next
    Print firstValue, secondValue, ownerState
End Sub

Sub LocalCountOwner.MethodAboveLimit(ByVal firstValue As Integer, ByVal secondValue As Integer) ' EXPECT: FBL-DESIGN-001
    Dim local01 As Integer
    Dim local02 As Integer
    Dim local03 As Integer
    Dim local04 As Integer
    Dim local05 As Integer
    Dim local06 As Integer
    Dim local07 As Integer
    Dim local08 As Integer
    Dim local09 As Integer
    Dim local10 As Integer
    Dim local11 As Integer
    Dim localArray(0 To 1) As Integer
    Const localLimit As Integer = 10
    Static localState As Integer
    Dim localExtra As Integer

    For inlineCounter As Integer = 1 To 2
        Print inlineCounter
    Next
    Print firstValue, secondValue, ownerState
End Sub

Function FunctionResultIsNotCounted() As Integer
    Dim local01 As Integer
    Dim local02 As Integer
    Dim local03 As Integer
    Dim local04 As Integer
    Dim local05 As Integer
    Dim local06 As Integer
    Dim local07 As Integer
    Dim local08 As Integer
    Dim local09 As Integer
    Dim local10 As Integer
    Dim local11 As Integer
    Dim localArray(0 To 1) As Integer
    Const localLimit As Integer = 10
    Static localState As Integer

    For inlineCounter As Integer = 1 To 2
        Print inlineCounter
    Next

    FunctionResultIsNotCounted = 1
End Function

' end of test_too_many_locals.bas
