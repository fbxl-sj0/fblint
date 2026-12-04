' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_num_widening_overloaded_safe.bas
'
' Purpose:
'
'     Keep a user-defined multiplication operator outside the built-in
'     integer multiplication warning.
'
' Responsibilities:
'
'     - test an overloaded operator returning a narrower integer type
'
' This file intentionally does NOT contain:
'
'     - a built-in integer product assigned to a wider integer
'     - pointer-offset or function-return contexts

#lang "fb"

Type MultiplicationOperand
    As Long Payload
End Type

Operator * (ByRef LeftValue As MultiplicationOperand, _
    ByRef RightValue As MultiplicationOperand) As Long
    Return LeftValue.Payload * RightValue.Payload
End Operator

Sub StoreOverloadedProduct()
    Dim As MultiplicationOperand leftValue = (7)
    Dim As MultiplicationOperand rightValue = (9)
    Dim As LongInt productResult = leftValue * rightValue
    Dim As LongInt castProductResult = _
        Cast(LongInt, leftValue * rightValue)
    Print productResult, castProductResult
End Sub

' end of test_num_widening_overloaded_safe.bas
