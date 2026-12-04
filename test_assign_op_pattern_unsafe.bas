'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_assign_op_pattern_unsafe.bas
'
' Purpose:
'
'     Verify compiler-confirmed numeric reassignment and repeated targets.
'     Retain a right-side subtraction control that must stay quiet.
'
' Responsibilities:
'
'     - cover numeric variable and decimal integer right operands
'     - preserve the exact number and location of findings
'
' This file intentionally does NOT contain:
'
'     - overloaded operators or effectful operand calls
'
#Lang "fb"

Sub ExerciseCompoundAssignmentPatterns()
    Dim As Long value = 10
    Dim As Long increment = 2

    value = value + increment
    value = value - 1
    value = value + 2UL

    value += value + increment
    value += increment + value
    value -= value - increment
    value -= increment - value
End Sub

' end of test_assign_op_pattern_unsafe.bas
