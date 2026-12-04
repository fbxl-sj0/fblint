' Project: fb-linter Select Case fixtures
' File: test_case_enums.bas
' Purpose: Require actual enum identity and member values for coverage claims.
' Responsibilities: Aliases, ranges, fallback, casts and dynamic barriers.
' This file intentionally does NOT make enum runtime values a closed set.
#Lang "fb"
Enum ProcessMode Explicit
    Idle = 1
    Running = 2
    Done = 3
    DoneAlias = 3
End Enum
Type ProcessModeAlias As ProcessMode
Dim As ProcessModeAlias CurrentMode
Dim As Integer OtherMode, OtherCase
' Broad partial dispatches use the fallback finding. The member-gap policy
' only lists a small minority of omitted members. Aliases share coverage.
Select Case CurrentMode             ' EXPECT: FBL-CASE-001@1
Case ProcessMode.Idle
End Select
Select Case CurrentMode             ' EXPECT: FBL-CASE-001@1 FBL-CASE-002@1
Case ProcessMode.Idle, ProcessMode.Done
End Select
Select Case CurrentMode             ' EXPECT: FBL-CASE-001@1
Case 1 To 3
End Select
Select Case CurrentMode
Case ProcessMode.Idle
Case Else
End Select
Select Case CInt(CurrentMode)
Case 1
End Select
Select Case OtherMode
Case 1
End Select
Select Case CurrentMode             ' EXPECT: FBL-CASE-001@1
Case OtherCase
End Select
' end of test_case_enums.bas
