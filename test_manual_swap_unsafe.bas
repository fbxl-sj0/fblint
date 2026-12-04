'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_manual_swap_unsafe.bas
'
' Purpose:
'
'     Verify compiler-backed recognition of simple numeric manual swaps.
'
' Responsibilities:
'
'     - cover separate and colon-separated temporary swap sequences
'     - require identical compiler-confirmed numeric types and a dead temporary
'
' This file intentionally does NOT contain:
'
'     - string or aggregate swaps, whose assignment behavior differs
'     - mixed-type exchanges
'     - later temporary reads or address escapes
'

#Lang "fb"

Sub ExerciseManualNumericSwap()
    Dim As Integer leftValue = 1
    Dim As Integer rightValue = 2
    Dim As Integer temporaryValue = 0

    temporaryValue = leftValue
    leftValue = rightValue
    rightValue = temporaryValue ' EXPECT: FBL-ASSIGN-002
End Sub

Sub ExerciseColonSeparatedManualNumericSwap()
    Dim As Integer leftValue = 1
    Dim As Integer rightValue = 2
    Dim As Integer temporaryValue = 0

    temporaryValue = leftValue : leftValue = rightValue : rightValue = temporaryValue ' EXPECT: FBL-ASSIGN-002
End Sub

' end of test_manual_swap_unsafe.bas
