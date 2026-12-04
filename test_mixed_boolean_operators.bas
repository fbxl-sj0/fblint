/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_mixed_boolean_operators.bas

    Purpose:

        Exercise compiler-backed detection of ungrouped Boolean And/Or.

    Responsibilities:

        - confirm mixed built-in Boolean And/Or is reported
        - keep explicit grouping, bitwise operations, and short-circuit
          operators outside the warning

    This file intentionally does NOT contain:

        - overloaded logical operators
        - multiline expressions
        - automatic fixes
'/

Function MixedAndThenOr(ByVal firstValue As Boolean, _
    ByVal secondValue As Boolean, ByVal thirdValue As Boolean) As Boolean
    Return firstValue And secondValue Or thirdValue ' EXPECT: FBL-BOOL-026
End Function

Function MixedOrThenAnd(ByVal firstValue As Boolean, _
    ByVal secondValue As Boolean, ByVal thirdValue As Boolean) As Boolean
    Return firstValue Or secondValue And thirdValue ' EXPECT: FBL-BOOL-026
End Function

Function MixedStringComparisons(ByRef firstValue As String, _
    ByRef secondValue As String, ByRef thirdValue As String) As Boolean
    Return (firstValue = "And") And (secondValue = "Or") Or (thirdValue = "And") ' EXPECT: FBL-BOOL-026
End Function

Function MixedNumericPredicates(ByVal firstValue As Integer, _
    ByVal secondValue As Integer, ByVal thirdValue As Integer) As Boolean
    Return (firstValue > 0) And (secondValue < 0) Or (thirdValue = 0) ' EXPECT: FBL-BOOL-026
End Function

Function GroupedAndThenOr(ByVal firstValue As Boolean, _
    ByVal secondValue As Boolean, ByVal thirdValue As Boolean) As Boolean
    Return (firstValue And secondValue) Or thirdValue
End Function

Function GroupedOrThenAnd(ByVal firstValue As Boolean, _
    ByVal secondValue As Boolean, ByVal thirdValue As Boolean) As Boolean
    Return firstValue Or (secondValue And thirdValue)
End Function

Function ShortCircuitOperators(ByVal firstValue As Boolean, _
    ByVal secondValue As Boolean, ByVal thirdValue As Boolean) As Boolean
    Return firstValue AndAlso secondValue OrElse thirdValue
End Function

Function LongerOperatorChain(ByVal firstValue As Boolean, _
    ByVal secondValue As Boolean, ByVal thirdValue As Boolean) As Boolean
    Return firstValue And secondValue And thirdValue Or firstValue
End Function

Function IntegerBitwiseOperators(ByVal firstValue As Integer, _
    ByVal secondValue As Integer, ByVal thirdValue As Integer) As Integer
    Return firstValue And secondValue Or thirdValue
End Function

/' end of test_mixed_boolean_operators.bas '/
