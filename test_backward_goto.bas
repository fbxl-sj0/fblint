' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_backward_goto.bas
'
' Purpose:
'
'     Verify compiler-backed detection of source-order GOTO back-edges.
'
' Responsibilities:
'
'     - detect backward jumps through named labels
'     - cover inline IF and colon-separated GOTO statements
'     - keep forward cleanup jumps, error handlers, and string text quiet
'
' This file intentionally does NOT contain:
'
'     - general control-flow or reachability analysis
'     - compiler semantic-model implementation
'
#lang "fb"

Private Sub CheckNamedBackEdges()
    Dim As Integer Counter
backEdge:
    Counter += 1
    If Counter < 2 Then GoTo backEdge ' EXPECT: FBL101
    Print Counter: GoTo backEdge ' EXPECT: FBL101
    If Counter = 2 Then GoTo cleanup
    Print "GOTO backEdge is only string text"
    On Error GoTo errorHandler
    Exit Sub
cleanup:
    Exit Sub
errorHandler:
    Print "handled error"
End Sub

Private Sub CheckSameLineBackEdge()
    Dim As Integer N
again: N += 1: If N < 2 Then GoTo again ' EXPECT: FBL101
End Sub

Private Sub CheckBackwardOnErrorHandler()
    GoTo registerHandler
errorHandler:
    Print "handled error"
    Exit Sub
registerHandler:
    On Error GoTo errorHandler
    Exit Sub
End Sub

CheckNamedBackEdges()
CheckSameLineBackEdge()
CheckBackwardOnErrorHandler()

' end of test_backward_goto.bas
