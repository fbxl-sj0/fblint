' Project: fb-linter regression tests
' File: test_empty_bodies.bi
' Purpose: Retain compiler-owned empty-body report sites from an include.
' Responsibilities: Included routine boundaries and declaration-only arms.
' This file intentionally does NOT contain runtime entry points.
Sub IncludedEmptyBodies(ByVal FlagValue As Integer)
    If FlagValue Then ' EXPECT-EMPTY: FBL-CF-008
    Else ' EXPECT-EMPTY: FBL-CF-009
    End If
    Do While FlagValue ' EXPECT-EMPTY: FBL-LOOP-012
    Loop
    For IndexValue As Integer = 1 To 2 ' EXPECT-EMPTY: FBL-LOOP-013
    Next
    Select Case FlagValue
    Case Else ' EXPECT-EMPTY: FBL-CASE-010
    End Select
End Sub
' end of test_empty_bodies.bi
