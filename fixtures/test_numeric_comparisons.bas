' Project: fb-linter regression fixtures
' File: test_numeric_comparisons.bas
' Purpose: Exercise typed comparisons, masks and pre-normalized shifts.
' Responsibilities: Exact findings and conservative negative controls.
' This file intentionally does NOT execute its arithmetic.
#lang "fb"
#define MixedCompare(lhs, rhs) ((lhs) < (rhs))
Const As Long lowMask = 1 + 2
Const As Long maskBoundary = 4
Sub InspectNumbers(ByVal signedValue As Long, ByVal unsignedValue As ULong)
    Dim As Byte smallValue
    Dim As UByte unsignedSmall
    Dim As Integer resultValue
    Dim As Integer flagsValue, maskValue
    Dim As Double floatValue
    Dim As Integer Ptr pointerValue
    Static As Long persistentValue
    resultValue = signedValue < unsignedValue
    resultValue = signedValue Shl 64.1
    resultValue = signedValue Shr -1
    resultValue = signedValue Shl 2
    resultValue = smallValue > 127
    resultValue = unsignedSmall >= 0
    resultValue = unsignedValue < 0
    resultValue = signedValue = signedValue
    resultValue = signedValue < (signedValue)
    resultValue = persistentValue = persistentValue
    resultValue = floatValue = floatValue
    resultValue = pointerValue = pointerValue
    resultValue = (flagsValue And lowMask) = maskBoundary
    resultValue = (flagsValue Or maskBoundary) = 0
    resultValue = (flagsValue And lowMask) = 2
    resultValue = (flagsValue Xor lowMask) < 8
    resultValue = 8 <= (flagsValue Or lowMask)
    resultValue = (flagsValue Or lowMask) > 8
    resultValue = (flagsValue Or lowMask) = 8
    resultValue = flagsValue And maskValue = maskValue
    resultValue = (flagsValue And maskValue) = maskValue
    resultValue = flagsValue And (maskValue = maskValue)
    resultValue = (flagsValue = 1) And (maskValue = 1)
    resultValue = MixedCompare(signedValue, unsignedValue)
    resultValue = (flagsValue And _
        lowMask) = maskBoundary
    resultValue = SizeOf(signedValue Shl -1)
    #if 0
        resultValue = signedValue Shl -1
    #endif
End Sub
' end of test_numeric_comparisons.bas
