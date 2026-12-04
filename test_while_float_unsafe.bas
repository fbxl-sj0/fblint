' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_while_float_unsafe.bas
'
' Purpose:
'
'     Exercise compiler-confirmed floating-point loop conditions.
'
' Responsibilities:
'
'     - cover While, Do While, and Do Until conditions
'     - cover post-tested Loop While/Until and computed operands
'
' This file intentionally does NOT contain:
'
'     - floating comparisons outside loop conditions
'     - compiler-less expectations

#lang "fb"

Function GetDoubleBound() As Double
    Return 10.0
End Function

Sub ExerciseFloatingConditions()
    Dim As Double currentValue
    Dim As Double doubleBound
    Dim As Single singleValue

    While currentValue < GetDoubleBound() ' EXPECT: FBL-LOOP-016
        currentValue += 1.0
        Exit While
    Wend

    Do While singleValue <= 5.0 ' EXPECT: FBL-LOOP-016
        singleValue += 1.0
        Exit Do
    Loop

    Do Until doubleBound >= 8.0 ' EXPECT: FBL-LOOP-016
        doubleBound += 1.0
        Exit Do
    Loop

    Do
        currentValue += 1.0
    Loop While (currentValue + 0.25) < doubleBound ' EXPECT: FBL-LOOP-016

    Do
        singleValue += 1.0
    Loop Until singleValue <> 0.0 ' EXPECT: FBL-LOOP-016
End Sub

' end of test_while_float_unsafe.bas
