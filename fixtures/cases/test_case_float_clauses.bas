' Project: fb-linter Select Case fixtures
' File: test_case_float_clauses.bas
' Purpose: Distinguish direct and inverse floating Case branch predicates.
' Responsibilities: Comma alternatives, reachable NaN fallback and empty ranges.
' This file intentionally does NOT execute division by zero to create NaN.
#Lang "fb"
Dim As Double SelectorValue
Select Case SelectorValue
Case Is < 0, 0
Case Is > 0, 0                       ' EXPECT: FBL-CASE-003@14
Case Else
End Select
Select Case SelectorValue
Case 1 To 0, 10                      ' EXPECT: FBL-CASE-005@6
Case 1 To 0
Case Else
End Select
Select Case SelectorValue
Case 1 To 0
Case Is < 0
Case 2 To 1                          ' EXPECT: FBL-CASE-004@6 FBL-CASE-006@6
End Select
' end of test_case_float_clauses.bas
