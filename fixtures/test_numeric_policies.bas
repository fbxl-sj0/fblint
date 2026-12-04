' Project: fb-linter regression fixtures
' File: test_numeric_policies.bas
' Purpose: Exercise compiler-selected numeric policies and quiet controls.
' Responsibilities: Numeric rules, casts, compound members and quiet controls.
' This file intentionally does NOT execute unsafe numeric expressions.
#lang "fb"

Const zeroValue As Long = 3 - 3
Const oneValue As Long = 4 - 3
Const negativeOne As Long = -oneValue
Const floatingZero As Double = 2.0 - 2.0

Sub ReviewNumbers(ByVal inputValue As Long, ByVal realValue As Double, ByVal unsignedValue As ULong)
    Dim resultValue As Long
    Dim floatingValue As Double
    Dim widenedValue As LongInt
    Dim unsignedResult As ULong
    resultValue = inputValue Mod 2
    floatingValue = realValue + 1.0
    unsignedResult = Abs(inputValue)
    unsignedResult = CULng(Abs(inputValue))
    resultValue = inputValue \ 2
    resultValue = inputValue + zeroValue
    widenedValue = CLngInt(inputValue * inputValue)
    resultValue = inputValue * zeroValue
    floatingValue = floatingZero / floatingZero
    resultValue = inputValue Mod oneValue
    resultValue = inputValue * negativeOne
    resultValue = inputValue Or zeroValue
    resultValue = inputValue And zeroValue
    resultValue = inputValue _
        + zeroValue

    ' These retain their actual compiler type or have a proved safe operand.
    unsignedResult = Abs(5)
    widenedValue = CLngInt(2 * 3)
    resultValue = unsignedValue Mod negativeOne
    floatingValue = realValue * 0.0
    floatingValue = realValue + 0.0
    resultValue = SizeOf(inputValue * zeroValue)
    resultValue = SizeOf(realValue / floatingZero)
#if 0
    resultValue = inputValue * zeroValue
#endif
    Print resultValue, floatingValue, widenedValue, unsignedResult
End Sub

#define AddZero(value) ((value) + zeroValue)
Sub ReviewMacro(ByVal inputValue As Long)
    Dim resultValue As Long = AddZero(inputValue)
    Print resultValue
End Sub

Type NumericHolder
    fieldValue As Long
End Type

Sub ReviewCompoundMember(ByRef holder As NumericHolder, ByVal amount As Long)
    holder.fieldValue += amount
End Sub

' end of test_numeric_policies.bas
