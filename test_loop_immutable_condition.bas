' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_loop_immutable_condition.bas
'
' Purpose:
'
'     Exercise the compiler-backed immutable loop-condition subset.
'
' Responsibilities:
'
'     - report storage-stable local Boolean conditions, including read-only uses
'     - keep written, shared and mutable ByRef conditions quiet
'
' This file intentionally does NOT contain:
'
'     - an executable test entry point
'
#lang "fb"

Sub ImmutableWhileCondition()
    Dim As Boolean keepGoing = True
    While keepGoing ' EXPECT: FBL-LOOP-017
        Print "loop body"
    Wend
End Sub

Sub ImmutableDoWhileCondition()
    Dim As Boolean keepGoing = True
    Do While keepGoing ' EXPECT: FBL-LOOP-017
        Print "loop body"
    Loop
End Sub

Sub ImmutableDoUntilCondition()
    Dim As Boolean isFinished = False
    Do Until isFinished ' EXPECT: FBL-LOOP-017
        Print "loop body"
    Loop
End Sub

Sub ImmutablePostcondition()
    Dim As Boolean keepGoing = True
    Do
        Print "loop body"
    Loop While keepGoing ' EXPECT: FBL-LOOP-017
End Sub

Sub ImmutablePostconditionUntil()
    Dim As Boolean isFinished = False
    Do
        Print "loop body"
    Loop Until isFinished ' EXPECT: FBL-LOOP-017
End Sub

Sub UpdatedLoopCondition()
    Dim As Boolean keepGoing = True
    While keepGoing
        keepGoing = False
    Wend
End Sub

Sub ReadLoopConditionInBody()
    Dim As Boolean keepGoing = True
    While keepGoing ' EXPECT: FBL-LOOP-017
        Print keepGoing
        Exit While
    Wend
End Sub

Sub SetLoopFlag(ByRef Flag As Boolean)
    Flag = False
End Sub

Sub LoopConditionPassedByRef()
    Dim As Boolean keepGoing = True
    While keepGoing
        SetLoopFlag(keepGoing)
    Wend
End Sub

Dim Shared As Boolean sharedLoopFlag = True

Sub SharedLoopCondition()
    While sharedLoopFlag
        Print "shared state may change elsewhere"
        Exit While
    Wend
End Sub

' end of test_loop_immutable_condition.bas
