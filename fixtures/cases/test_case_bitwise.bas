' Project: fb-linter Select Case execution fixtures
' File: test_case_bitwise.bas
' Purpose: Prove the values and first-match behavior of bitwise alternatives.
' Responsibilities: Independent folded-value and duplicate-Case evidence.
' This file intentionally does NOT approximate Or as a list of alternatives.
#Lang "fb"
Const As Integer ReadFlag = 1
Const As Integer WriteFlag = 2
Dim As Integer ResultValue
Select Case 7
Case 2 Or 3: ResultValue = 30
Case 4 Or 5 Or 6: ResultValue = 70
Case 7, 8: ResultValue = 99 ' EXPECT: FBL-CASE-003@6
Case ReadFlag Or WriteFlag: ResultValue = 88 ' EXPECT: FBL-CASE-003@6
End Select
Print LTrim(Str(2 Or 3)); ","; LTrim(Str(4 Or 5 Or 6)); ","; _
    LTrim(Str(ReadFlag Or WriteFlag)); ","; LTrim(Str(ResultValue))
' end of test_case_bitwise.bas
