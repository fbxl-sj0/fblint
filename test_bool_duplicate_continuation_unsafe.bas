/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_bool_duplicate_continuation_unsafe.bas

    Purpose:

        Prove FBL-BOOL-008 recognizes a repeated wrapped condition from
        original compiler predicates without a single physical source span.

    Responsibilities:

        - retain the repeated wrapped condition as a conservative boundary
        - require matching original predicates and bound local scalars

    This file intentionally does NOT contain:

        - a single-line condition suitable for semantic comparison
        - source suppressions
        - runtime test output
'/

#lang "fb"

Sub SelectDuplicateStage(ByVal stageValue As Integer)
    If stageValue = _
       1 Then
        stageValue = 10
    ElseIf stageValue = _
           1 Then ' EXPECT: FBL-BOOL-008 on the preceding ElseIf
        stageValue = 20
    End If
End Sub

/' end of test_bool_duplicate_continuation_unsafe.bas '/
