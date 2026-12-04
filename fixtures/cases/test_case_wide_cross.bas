' Project: fb-linter Select Case fixtures
' File: test_case_wide_cross.bas
' Purpose: Refuse ambiguous host UTF-16 facts for a UTF-32 target.
' Responsibilities: A supplementary code point and an explicit surrogate pair.
' This file intentionally does NOT assume target units equal producer units.
#Lang "fb"
Dim As WString * 8 SelectorValue
Select Case SelectorValue
Case WStr(!"\U0001F600")
Case WStr(!"\uD83D\uDE00")             ' WINDOWS: FBL-CASE-003@6
End Select
' end of test_case_wide_cross.bas
