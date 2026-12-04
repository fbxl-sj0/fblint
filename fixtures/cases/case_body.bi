' Project: fb-linter Select Case fixtures
' File: case_body.bi
' Purpose: Supply physical header cases for deduplication and suppression tests.
' Responsibilities: One independent duplicate and one suppressed duplicate.
' This file intentionally does NOT split Select scopes across include boundaries.
Dim As Integer IncludedSelector
Select Case IncludedSelector
Case 1
Case 1                              ' EXPECT: FBL-CASE-003@6
Case 2
' fblint: disable-next-line FBL-CASE-003 -- deliberate duplicate suppression control
Case 2                              ' UNHONORED: FBL-CASE-003@6
End Select
' end of case_body.bi
