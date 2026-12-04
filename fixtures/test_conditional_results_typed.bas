' Project: fb-linter tests
' File: test_conditional_results_typed.bas
' Purpose: Exercise explicit literal suffixes and compiler-selected UDT truth.
' Responsibilities: Original result widths and compiler-selected cast distinctions.
' This file intentionally does NOT require a compiler-preprocessing replay.
#Lang "fb"

Type ConditionalTruth
    Value As Integer
    Declare Operator Cast() As Integer
    Declare Operator Cast() As Boolean
End Type

Operator ConditionalTruth.Cast() As Integer
    Return Value
End Operator

Operator ConditionalTruth.Cast() As Boolean
    Return False
End Operator

Sub TypedConditionalResults(ByVal Flag As Boolean, ByRef Truth As ConditionalTruth)
    Dim As ULongInt Value = IIf(Flag, 1ull, 0ull) ' EXPECT: 017@IIf
    Value = IIf(Flag, 0u, 1ull) ' EXPECT: 017@IIf
    Dim As Boolean Result = IIf(Truth, True, False) ' EXPECT: 024@IIf
    If Truth Then Result = True Else Result = False ' EXPECT: 015@statement
End Sub

' end of test_conditional_results_typed.bas
