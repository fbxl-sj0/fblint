' Project: fb-linter regression fixtures
' File: test_numeric_semantics.bas
' Purpose: Exercise compiler-owned numeric operations without executing risks.
' Responsibilities: Actual types, folds, destinations, fields and continuations.
' This file intentionally does NOT run overflowing arithmetic at runtime.
#lang "fb"

Const limitValue As Long = 2147483647l
Dim overflowValue As LongInt = 9223372036854775807ll + 1ll
Dim shortLookingValue As Integer = 32767 + 1
Dim safeWideValue As LongInt = 2147483647ll + 1ll
Dim sourceValue As Long = 1000
Dim narrowedValue As Byte = sourceValue
Dim unsignedValue As UByte = -1
Dim factorValue As Long = 3
Dim productValue As LongInt = sourceValue * factorValue
Dim safeProduct As LongInt = CLngInt(sourceValue) * factorValue
Dim safeLiteral As Byte = 100
Dim floatingValue As Double = 1.25
Dim anotherFloat As Double = 1.5
Dim comparisonValue As Integer = floatingValue = anotherFloat
Dim zeroComparison As Integer = floatingValue = 0.0
Dim truncationValue As Integer = Fix(-2.25)
Dim floorValue As Integer = Int(-2.25)
Dim positiveValue As Integer = Fix(2.25)
Dim roundedValue As Integer = CInt(floatingValue + 0.5)
Dim ordinaryRound As Integer = CInt(floatingValue)
Dim minimumValue As LongInt = Abs(-9223372036854775808ll)
Dim wideAbs As LongInt = Abs(-2147483648ll)

Type NumericRecord
    smallValue As Byte
End Type
Dim recordValue As NumericRecord
recordValue.smallValue = sourceValue
recordValue.smallValue = _
    sourceValue + factorValue

#if 0
Dim inactiveValue As Byte = sourceValue
#endif

' end of test_numeric_semantics.bas
