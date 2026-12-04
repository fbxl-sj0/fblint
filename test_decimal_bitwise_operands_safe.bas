' Project: FBLint regression tests
' --------------------------------
'
' File: test_decimal_bitwise_operands_safe.bas
'
' Purpose:
'
'     Keep non-decimal masks, ordinary arithmetic, logical operators, and
'     overloaded bitwise operators outside the decimal-mask warning.
'
' Responsibilities:
'
'     - test binary, hexadecimal, and octal mask literals
'     - test arithmetic literals and short-circuit conditions
'     - test a user-defined AND operator
'
' This file intentionally does NOT contain:
'
'     - a built-in bitwise operation with a decimal integer mask

#lang "fb"

Type DecimalMaskValue
    Value As Integer
End Type

Operator And(ByVal leftValue As DecimalMaskValue, _
    ByVal rightValue As Integer) As Integer
    Return leftValue.Value And rightValue
End Operator

Sub CheckSafeDecimalMasks(ByVal flags As UInteger, _
    ByVal otherFlags As UInteger)
    Dim As UInteger result
    Dim As DecimalMaskValue customValue
    Dim As Integer overloadedResult
    Dim As Integer arithmeticValue

    result = flags And &B1110
    result = &H2 Or flags
    result = flags Xor &O6
    arithmeticValue = 14 + 6
    If flags <> 0 AndAlso otherFlags <> 0 Then result = flags
    overloadedResult = customValue And 14
    Print "flags And 12"
    Print result, overloadedResult, arithmeticValue
End Sub

' end of test_decimal_bitwise_operands_safe.bas
