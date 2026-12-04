' Project: fb-linter native call regression tests
' File: test_selected_call_origins.bas
' Purpose: Distinguish selected operand snapshots from source call sites.
' Responsibilities: Exercise direct and macro-expanded indirect comparisons.
' This file intentionally does NOT acquire locks or implement linter policy.
#lang "fb"

Function Distance(ByVal value As UInteger) As UInteger
    Return value + 1
End Function

#define ReadDistance(value) getter(value)

Sub ExerciseCalls()
    Const FIRST_DISTANCE = 42
    Const SECOND_DISTANCE = 7
    Dim As Function(ByVal value As UInteger) As UInteger getter = @Distance
    Dim As UInteger value = FIRST_DISTANCE - 1
    If ReadDistance(value) <> FIRST_DISTANCE Then End 1
    If getter(value) = FIRST_DISTANCE Then
        value = SECOND_DISTANCE - 1
    End If
    If Distance(value) <> SECOND_DISTANCE Then End 1
End Sub

ExerciseCalls()

' end of test_selected_call_origins.bas
