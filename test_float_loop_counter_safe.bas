' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_float_loop_counter_safe.bas
'
' Purpose:
'
'     Ensure integer `For` counters remain outside the floating-counter rule.
'
' Responsibilities:
'
'     - cover inline Integer counters
'     - cover compiler-resolved local Integer counters
'     - keep a floating step from changing the counter type classification
'
' This file intentionally does NOT contain:
'
'     - floating-point loop counters
'     - floating-point loop bounds that are not counters

#lang "fb"

Sub ExerciseIntegerCounters()
    Dim As Integer localCounter

    For inlineCounter As Integer = 0 To 10
        Print inlineCounter
    Next

    For integralCounter As Integer = 0 To 10 Step 0.1
        Print integralCounter
    Next

    For localCounter = 0 To 10
        Print localCounter
    Next
End Sub

' end of test_float_loop_counter_safe.bas
