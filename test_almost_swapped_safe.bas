'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_almost_swapped_safe.bas
'
' Purpose:
'
'     Protect declarations, branch boundaries, function results, and explicit
'     exchanges from reciprocal-assignment warnings.
'
' Responsibilities:
'
'     - distinguish expressions and declarations from bare assignments
'     - keep conditional branches and separate routines independent
'     - preserve explicit Swap and function-result assignment forms
'     - analyze procedure uses without executing this fixture
'
' This file intentionally does NOT contain:
'
'     - consecutive reciprocal assignments to ordinary variables
'

#Lang "fb"

Sub ExerciseSafeAssignmentForms(ByVal useSecondValue As Integer)
    Dim As Integer firstValue = 1
    Dim As Integer secondValue = 2
    Dim As Integer copiedValue = firstValue

    firstValue = secondValue + copiedValue
    secondValue = firstValue
    Swap firstValue, secondValue

    If useSecondValue Then
        firstValue = secondValue
    Else
        secondValue = firstValue
    End If
End Sub

Function ExerciseFunctionResult(ByVal sourceValue As Integer) As Integer
    ExerciseFunctionResult = sourceValue
    sourceValue = ExerciseFunctionResult(sourceValue)
    Return sourceValue
End Function

' end of test_almost_swapped_safe.bas
