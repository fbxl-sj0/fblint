' Project: FBLint regression tests
' --------------------------------
'
' File: test_decimal_bitwise_operands_unsafe.bas
'
' Purpose:
'
'     Cover decimal integer operands used as bit masks in built-in bitwise
'     expressions.
'
' Responsibilities:
'
'     - test AND, OR, and XOR with a decimal mask on either side
'     - test constant-folded decimal bitwise expressions
'
' This file intentionally does NOT contain:
'
'     - radix-prefixed masks or overloaded operators

#lang "fb"

Sub CheckDecimalBitwiseMasks(ByVal flags As UInteger)
    Dim As UInteger result

    result = flags And 14
    result = 2 Or flags
    result = flags Xor 6
    result = 14 And 6

    Print result
End Sub

' end of test_decimal_bitwise_operands_unsafe.bas
