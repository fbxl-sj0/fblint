'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_assign_op_pattern_safe.bas
'
' Purpose:
'
'     Distinguish overloaded operations from built-in reassignment advice.
'     Include grouping and string cases accepted by the expanded policy.
'
' Responsibilities:
'
'     - prove a numeric left operand does not make a UDT overload equivalent
'       to a built-in compound operator
'     - review grouping and strings while protecting existing compound syntax
'
' This file intentionally does NOT contain:
'
'     - calls that mutate a reassignment target
'
#Lang "fb"

Type Adjustment
    value As Long
End Type

Operator +(ByVal lhs As Long, ByRef rhs As Adjustment) As Long
    Operator = lhs + rhs.value
End Operator

Operator +(ByRef lhs As Adjustment, ByVal rhs As Long) As Long
    Operator = lhs.value + rhs
End Operator

Sub ExerciseSafeCompoundAssignmentPatterns()
    Dim As Long value = 10
    Dim As Long increment = 2

    value += increment
    value -= 1
    value = value + increment + 1
    value = value + (increment)
    value += increment + 1
    value -= increment - 1

    Dim As String textValue = "a"
    textValue = textValue + "b"

    Dim As Long adjustedValue = 1
    Dim As Adjustment adjustment
    adjustment.value = 2
    adjustedValue = adjustedValue + adjustment
    adjustedValue += adjustedValue + adjustment
    adjustedValue += adjustment + adjustedValue
End Sub

' end of test_assign_op_pattern_safe.bas
