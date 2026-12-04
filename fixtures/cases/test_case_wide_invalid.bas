' Project: fb-linter Select Case fixtures
' File: test_case_wide_invalid.bas
' Purpose: Keep non-Unicode wide units outside portable ordered coverage.
' Responsibilities: Actual backend bytes and an independent ordinary range.
' This file intentionally does NOT assume the signedness of the C WCHAR ABI.
#Lang "fb"
Dim As WString * 16 WideSelector
Select Case WideSelector
Case WStr(!"\UFFFFFFFF") To WStr("A") ' WINDOWS: FBL-CASE-005@6
Case WStr("Z") To WStr("A")          ' EXPECT: FBL-CASE-005@6
End Select
' end of test_case_wide_invalid.bas
