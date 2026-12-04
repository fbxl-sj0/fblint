' Project: fb-linter Select Case fixtures
' File: test_case_qb_labels.bas
' Purpose: Keep physical coordinates correct after legacy numeric labels.
' Responsibilities: Labeled Select headers, alternatives and closing statements.
' This file intentionally does NOT modernize QB label syntax.
#Lang "qb"
Dim LabeledSelector%
100 Select Case LabeledSelector%
Case 1
120 Case CLng(1)                      ' EXPECT: FBL-CASE-003@10
130 Case 2
140 End Select
' end of test_case_qb_labels.bas
