' Project: FBLint regression fixtures
' -----------------------------------
'
' File: test_numeric_self_assignment.bas
'
' Purpose:
'
'     Verify compiler-bound detection of redundant built-in self-assignments.
'
' Responsibilities:
'
'     - require exact symbol identity for both assignment sides
'     - include built-in strings, aggregates, indexes and module storage
'     - keep comparisons, compound operations and different bindings quiet
'
' This file intentionally does NOT contain:
'
'     - runtime test harness logic
'     - production application behavior

#lang "fb"

Type AssignmentRecord
    count As LongInt
End Type

Dim moduleCounter As LongInt

Sub CheckNumericSelfAssignments()
    Dim counter As LongInt
    Dim otherCounter As LongInt
    Dim textValue As String
    Dim recordValue As AssignmentRecord
    Dim counters(0 To 1) As LongInt

    counter = counter ' EXPECT: FBL-ASSIGN-005
    counter = otherCounter : counter = counter ' EXPECT: FBL-ASSIGN-005
    counter = counter : counter = otherCounter ' EXPECT: FBL-ASSIGN-005
    counter = counter + 0
    counter = otherCounter

    If counter = counter Then
        counter = otherCounter
    End If

    textValue = textValue ' EXPECT: FBL-ASSIGN-005
    recordValue = recordValue ' EXPECT: FBL-ASSIGN-005
    counters(0) = counters(0) ' EXPECT: FBL-ASSIGN-005
End Sub

moduleCounter = moduleCounter ' EXPECT: FBL-ASSIGN-005

' end of test_numeric_self_assignment.bas
