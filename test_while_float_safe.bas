' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_while_float_safe.bas
'
' Purpose:
'
'     Reject floating-point uses outside loop conditions.
'
' Responsibilities:
'
'     - cover integer-valued loop conditions
'     - keep unrelated floating-point expressions quiet
'
' This file intentionally does NOT contain:
'
'     - floating-point comparisons in loop conditions
'     - floating loop counters

#lang "fb"

Sub ExerciseIntegerConditions()
    Dim As Integer countValue
    Dim As Integer countLimit
    Dim As Double measurement

    While countValue < countLimit
        measurement += 0.1
        Exit While
    Wend

    Do While countValue < 10
        measurement += 0.1
        Exit Do
    Loop

    Do Until countValue >= 20
        measurement += 0.1
        Exit Do
    Loop

    Do
        measurement += 0.1
    Loop While countValue < 30

    Do
        measurement += 0.1
    Loop Until countValue >= 40

    If measurement < 10.0 Then measurement = 0.0
End Sub

' end of test_while_float_safe.bas
