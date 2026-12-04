' Project: fb-linter Select Case fixtures
' File: test_case_floats.bas
' Purpose: Check compiler-selected floating comparisons and ordered domains.
' Responsibilities: Folded values, Single conversion and signed zero.
' This file intentionally does NOT assume floating selectors exclude NaN.
#Lang "fb"
Dim As Double DoubleSelector
Dim As Single SingleSelector
Select Case DoubleSelector
Case 0.5
Case 1.0 / 2.0                      ' EXPECT: FBL-CASE-003@6
Case 0 To 1                         ' EXPECT: FBL-CASE-004@6
Case -0.0                           ' EXPECT: FBL-CASE-006@6
Case 0.0                            ' EXPECT: FBL-CASE-003@6
Case Is < 0
Case Is >= 0
Case Else                            ' EXPECT: FBL-CASE-006@1
End Select
Select Case SingleSelector
Case 16777216LL
Case 16777217LL                     ' EXPECT: FBL-CASE-003@6
Case 16777218LL
End Select
Select Case DoubleSelector
Case 9007199254740992LL
Case 9007199254740993LL              ' EXPECT: FBL-CASE-003@6
End Select
' end of test_case_floats.bas
