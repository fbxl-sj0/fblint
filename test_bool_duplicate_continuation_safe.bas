/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_bool_duplicate_continuation_safe.bas

    Purpose:

        Prove distinct wrapped ElseIf conditions are not reported as
        duplicate branches.

    Responsibilities:

        - retain the state-machine form that exposed the physical-line bug
        - keep each wrapped comparison semantically distinct

    This file intentionally does NOT contain:

        - a duplicate condition
        - runtime test output
'/

#lang "fb"

Sub SelectDistinctStage(ByVal stageValue As Integer)
    If stageValue = _
       1 Then
        stageValue = 10
    ElseIf stageValue = _
           2 Then
        stageValue = 20
    ElseIf stageValue = _
           3 Then
        stageValue = 30
    End If
End Sub

/' end of test_bool_duplicate_continuation_safe.bas '/
