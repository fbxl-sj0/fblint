' Project: fb-linter Select Case fixtures
' File: test_case_enum_gaps.bas
' Purpose: Fix the accepted enum member-gap reporting boundaries in a regression.
' Responsibilities: Eight versus nine omissions and equal coverage boundaries.
' This file intentionally does NOT treat an enum as a closed runtime value set.
#Lang "fb"

Enum GapMode Explicit
    Mode01 = 1
    Mode02 = 2
    Mode03 = 3
    Mode04 = 4
    Mode05 = 5
    Mode06 = 6
    Mode07 = 7
    Mode08 = 8
    Mode09 = 9
    Mode10 = 10
    Mode11 = 11
    Mode12 = 12
    Mode13 = 13
    Mode14 = 14
    Mode15 = 15
    Mode16 = 16
    Mode17 = 17
    Mode18 = 18
    Mode19 = 19
End Enum
Dim As GapMode CurrentGap

' Eight omissions fit the diagnostic limit and are a minority of values.
Select Case CurrentGap ' EXPECT: FBL-CASE-001@1 FBL-CASE-002@1 FBL-CASE-002@1 FBL-CASE-002@1 FBL-CASE-002@1 FBL-CASE-002@1 FBL-CASE-002@1 FBL-CASE-002@1 FBL-CASE-002@1
Case GapMode.Mode01 To GapMode.Mode11
End Select

' Nine omissions exceed the limit even though most values are covered.
Select Case CurrentGap ' EXPECT: FBL-CASE-001@1
Case GapMode.Mode01 To GapMode.Mode10
End Select

Enum EqualMode Explicit
    Equal01 = 1
    Equal02 = 2
    Equal03 = 3
    Equal04 = 4
End Enum
Dim As EqualMode CurrentEqual

' Equal covered and missing counts are handled by the fallback policy alone.
Select Case CurrentEqual ' EXPECT: FBL-CASE-001@1
Case EqualMode.Equal01 To EqualMode.Equal02
End Select
' end of test_case_enum_gaps.bas
