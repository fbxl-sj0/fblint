' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_zero_for_step.bas
'
' Purpose:
'
'     Verify compiler-backed detection of a direct integer zero step on a
'     built-in integer For counter.
'
' Responsibilities:
'
'     - cover decimal, signed, and octal spellings of integer zero
'     - reject numeric lookalikes and non-literal step expressions
'
' This file intentionally does NOT contain:
'
'     - runtime assertions for loop execution
'     - compiler installation or linter invocation logic
'
#lang "fb"

Sub CheckZeroForSteps(ByVal dynamicStep As Integer)
    Dim As Integer octalZero
    Dim As Integer negativeZero
    Dim As Integer leadingZero
    Dim As Integer computedStep
    Dim As Integer dynamicValue
    Dim As Integer observedValue

    For decimalZero As Integer = 1 To 3 Step 0 ' EXPECT: FBL-LOOP-002
        observedValue += decimalZero
    Next

    For octalZero = 1 To 3 Step &0 ' EXPECT: FBL-LOOP-002
        observedValue += octalZero
    Next

    For negativeZero = 1 To 3 Step -0 ' EXPECT: FBL-LOOP-002
        observedValue += negativeZero
    Next

    For leadingZero = 1 To 3 Step 01
        observedValue += leadingZero
    Next

    For computedStep = 1 To 3 Step 0 + 1
        observedValue += computedStep
    Next

    For dynamicValue = 1 To 3 Step dynamicStep
        observedValue += dynamicValue
    Next

    If observedValue < 0 Then Print observedValue
End Sub

' end of test_zero_for_step.bas
