' Project: fb-linter Select Case fixtures
' File: test_case_wide.bas
' Purpose: Check compiler wide units without guessing runtime transcoding.
' Responsibilities: ASCII narrow/wide agreement and direct wide comparisons.
' This file intentionally does NOT assume a locale for non-ASCII conversion.
#Lang "fb"
Dim As WString * 16 WideSelector
Select Case WideSelector
Case "A"
Case WStr("A")                      ' EXPECT: FBL-CASE-003@6
Case WStr("Z") To WStr("B")          ' EXPECT: FBL-CASE-005@6
Case WStr(!"\u20AC")
Case WStr(!"\u20AC")                ' EXPECT: FBL-CASE-003@6
End Select
' end of test_case_wide.bas
