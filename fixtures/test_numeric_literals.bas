' Project: fb-linter regression fixtures
' File: test_numeric_literals.bas
' Purpose: Distinguish direct numeric literals from equal-valued expressions.
' Responsibilities: Radices, exact floating values, macros and unevaluated input.
' This file intentionally does NOT execute its numeric operations.
#lang "fb"
#define CompareLarge(value) ((value) < 100)
Const As Integer boundaryValue = 100
Sub InspectLiterals(ByVal flagsValue As UInteger)
    Dim As Double roundedDouble = 9007199254740993.0
    Dim As Single roundedSingle = 16777217.0f
    Dim As Single narrowedSingle = 16777217.0
    Dim As Single exactSingle = 16777216.0f
    Dim As Double exactLarge = 1152921504606846976.0
    Dim As Double fractionValue = 1.25
    Dim As Double overflowValue = 1e400
    Dim As Integer resultValue
    resultValue = flagsValue < 100
    resultValue = flagsValue < boundaryValue
    resultValue = flagsValue < (50 + 50)
    resultValue = flagsValue < (-100)
    resultValue = flagsValue < CUInt(100)
    resultValue = flagsValue And 255
    resultValue = flagsValue And &HFF
    resultValue = flagsValue And boundaryValue
    resultValue = flagsValue And (128 + 127)
    resultValue = flagsValue And (255)
    resultValue = 255 And 127
    resultValue = flagsValue And _
        255
    resultValue = CompareLarge(flagsValue)
    resultValue = SizeOf(flagsValue < 100)
    #if 0
        resultValue = flagsValue < 100
    #endif
End Sub
' end of test_numeric_literals.bas
