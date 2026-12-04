' Project: fb-linter Select Case fixtures
' File: test_case_qb.bas
' Purpose: Check QB comparison types instead of native Integer assumptions.
' Responsibilities: Suffix selectors, integer conversions and source sites.
' This file intentionally does NOT modernize the fixture dialect.
#Lang "qb"
Dim SelectorValue%
Select Case SelectorValue%
Case 1
Case CLng(1)                        ' EXPECT: FBL-CASE-003@6
Case -32768 To -1
Case 0 To 32767                     ' EXPECT: FBL-CASE-004@6
Case Else                           ' EXPECT: FBL-CASE-006@1
End Select
' end of test_case_qb.bas
