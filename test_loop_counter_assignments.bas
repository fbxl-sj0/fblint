' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_loop_counter_assignments.bas
'
' Purpose:
'
'     Verify that FBL-LOOP-004 reports writes to active FOR counters only
'     when compiler-bound symbol identities match.
'
' Responsibilities:
'
'     - cover direct and compound writes to declared and existing counters
'     - cover writes to outer counters inside nested loops
'     - keep unrelated assignments and counter reads free of findings
'     - distinguish shadowed names from reuse of the same counter storage
'
' This file intentionally does NOT contain:
'
'     - runtime test harness logic
'     - production loop behavior

#lang "fb"

Sub TestLoopCounterAssignments()
    Dim As Integer i
    Dim As Integer item
    Dim As Integer outerCounter
    Dim As Integer innerCounter
    Dim As Integer unrelatedCounter

    For i = 1 To 3
        i = 2 ' EXPECT: FBL-LOOP-004
    Next

    For localCounter As Integer = 1 To 3
        localCounter += 1 ' EXPECT: FBL-LOOP-004
    Next

    For outerCounter = 1 To 3
        For innerCounter = 1 To 3
            outerCounter = 2 ' EXPECT: FBL-LOOP-004
            innerCounter = 2 ' EXPECT: FBL-LOOP-004
            unrelatedCounter = outerCounter
            item = 1
            Print "outerCounter = 2"
        Next
    Next

    i = 2
End Sub

Sub TestLoopCounterBindings()
    Dim As Integer outerCounter
    Dim As Integer innerCounter
    For outerCounter = 1 To 3
        For innerCounter = 1 To 3
            For outerCounter = 1 To 3 ' EXPECT: FBL-LOOP-008
                Print outerCounter
            Next
        Next
    Next

    For shadowCounter As Integer = 1 To 3
        Scope
            Dim As Integer shadowCounter
            shadowCounter = 2
            Print shadowCounter
        End Scope
        For shadowCounter As Integer = 1 To 3
            shadowCounter = 2 ' EXPECT: FBL-LOOP-004
            Print shadowCounter
        Next
        shadowCounter = 2 ' EXPECT: FBL-LOOP-004
    Next
End Sub

Sub TestLoopCounterSourceBoundaries()
    Dim As Integer i
    Dim As Boolean comparisonResult
    For i = 1 To 3
        comparisonResult = _
            i = 2
        /'
        i = 2
        Next
        '/
        ' i = 2
        i = 2 ' EXPECT: FBL-LOOP-004
    Next
    i = 2
End Sub

Sub TestLoopCounterCompoundTerminator()
    Dim As Integer i
    For i = 1 To 3
        Print i : Next
    i = 2
End Sub

' end of test_loop_counter_assignments.bas
