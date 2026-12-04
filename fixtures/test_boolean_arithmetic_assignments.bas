' Project: fb-linter regression tests
' File: test_boolean_arithmetic_assignments.bas
' Purpose: Verify actual arithmetic results implicitly normalized to Boolean.
' Responsibilities: Aliases, grouping, explicit intent and macro expressions.
' This file intentionally does NOT execute arithmetic or reject valid comparisons.
#lang "fb"

Type LogicalAlias As Boolean
#define NORMALIZE_ARITHMETIC(value) ((value) + 1)
Sub BooleanDestinations(ByVal count As Integer)
    Dim normalized As LogicalAlias = count + 1 ' EXPECT: FBL410
    normalized = ((count * 2)) ' EXPECT: FBL410
    normalized = count / 2 ' EXPECT: FBL410
    normalized = NORMALIZE_ARITHMETIC(count) ' EXPECT: FBL410
    normalized = (count + 1) <> 0
    normalized = CBool(count + 1)
    normalized = count
    normalized = True
    Dim As Boolean comparison = (count + 1) > 0
    Dim As Integer integerResult = count + 1
    Print normalized, comparison, integerResult, " AS BOOLEAN + 1"
#if 0
    normalized = count + 1
#endif
End Sub

' end of test_boolean_arithmetic_assignments.bas
