' Project: fb-linter regression tests
' File: test_boolean_constants.bas
' Purpose: Exercise compiler-owned constant tests and comparison operands.
' Responsibilities: Folded values, macros, runtime controls and original sites.
' This file intentionally does NOT decide values from variable initializers.
#Lang "fb"

#Define FixedTest (2 = 2)
#Define CompareValues(a, b) ((a) = (b))
#Define WholeTest If FixedTest Then Print "whole statement"
#Include Once "test_boolean_constants.bi"

Function KeepValue(ByVal InputValue As Integer) As Integer
    Return InputValue
End Function

Sub ConstantOperands(ByVal InputValue As Integer)
    Dim As Boolean ResultValue
    ResultValue = 1 = 1 ' EXPECT-COMPARISONS: 1
    ResultValue = $"same" = $"same" ' EXPECT-COMPARISONS: 1
    ResultValue = WStr("wide") <> WStr("other") ' EXPECT-COMPARISONS: 1
    ResultValue = (2 + 3) >= (1 + 4) ' EXPECT-COMPARISONS: 1
    ResultValue = CompareValues(4, 4) ' EXPECT-COMPARISONS: 1; EXPECT-ANCHOR
    If FixedTest Then ' EXPECT-TEST; EXPECT-COMPARISONS: 1; EXPECT-ANCHOR
        Print "macro test"
    ElseIf 0 Then ' EXPECT-TEST
        Print "constant ElseIf"
    End If
    WholeTest ' EXPECT-TEST; EXPECT-COMPARISONS: 1; EXPECT-ANCHOR
    If (1 + 2) * 3 Then Print "folded numeric test" ' EXPECT-TEST
    ResultValue = InputValue = 1
    ResultValue = KeepValue(1) = 1
    ResultValue = CompareValues(InputValue, 1)
    If InputValue AndAlso FixedTest Then Print "dynamic test" ' EXPECT-COMPARISONS: 1; EXPECT-ANCHOR; EXPECT-CLAUSES: 2; EXPECT-METRIC-ANCHOR
    Print ResultValue
End Sub

ConstantOperands(0)
IncludedConstants(0)
' end of test_boolean_constants.bas
