' Project: fb-linter single iteration qualification
' File: test_single_loop_legacy.bas
' Purpose: Probe legacy counter storage and the selected integer inputs.
' Responsibilities: Native dialect and ordinary local counter facts.
' This file intentionally does NOT execute a potentially unbounded loop.
#lang "qb"
Sub exercise_once()
    Dim loop_index As Long
    ' SINGLE: For
    For loop_index = 1 To 1
        Print loop_index
    Next
End Sub
exercise_once()
' end of test_single_loop_legacy.bas
