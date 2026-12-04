/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_redundant_assignment_parentheses.bas

    Purpose:

        Check redundant grouping around a complete simple assignment value
        using compiler-resolved expression spans.

    Responsibilities:

        - identify a whole parenthesized assignment value
        - preserve grouping that affects operator evaluation
        - avoid conditions, output expressions, and multi-statement lines

    This file intentionally does NOT contain:

        - macro-expanded expressions
        - compiler-independent parentheses guesses
'/

#lang "fb"

Dim leftValue As Integer = 2
Dim rightValue As Integer = 3
Dim resultValue As Integer

resultValue = (leftValue + rightValue) ' EXPECT: FBL-STYLE-001
If resultValue <> 5 Then End 1

resultValue = (leftValue) ' EXPECT: FBL-STYLE-001
If resultValue <> 2 Then End 1

resultValue = ((leftValue + rightValue)) ' EXPECT: FBL-STYLE-001
If resultValue <> 5 Then End 1

resultValue = (leftValue + rightValue) + 1: resultValue += 1
If resultValue <> 7 Then End 1

resultValue = (leftValue + rightValue) * 4
If resultValue <> 20 Then End 1

Print (leftValue + rightValue)
If (leftValue + rightValue) = 5 Then resultValue += 1

' end of test_redundant_assignment_parentheses.bas
