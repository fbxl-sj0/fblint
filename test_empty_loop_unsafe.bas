' Project: fb-linter regression tests
' -------------------------------
'
' File: test_empty_loop_unsafe.bas
'
' Purpose:
'
'     Exercise empty DO/WHILE/FOR diagnostics, nesting, and inline syntax.
'
' Responsibilities:
'
'     - provide empty-loop cases for the linter regression suite
'     - leave each procedure uncalled so intentional infinite loops never run
'
' This file intentionally does NOT contain:
'
'     - an executable test entry point

#lang "fb"

Sub EmptyDoLoop()
    Do
        ' A comment is not executable loop work.
    Loop
End Sub

Sub EmptyWhileLoop()
    Dim As Integer EmptyLoopCondition = 0
    While EmptyLoopCondition = 0
    End While
End Sub

Sub EmptyDoUntilLoop()
    Dim As Integer EmptyLoopCondition = 0
    Do Until EmptyLoopCondition <> 0
    Loop
End Sub

Sub EmptyInlineLoop()
    Do : Loop
End Sub

Sub NestedEmptyLoop()
    Dim As Integer EmptyLoopCondition = 0
    Do While EmptyLoopCondition = 0
        While EmptyLoopCondition = 0
        Wend
    Loop
End Sub

Sub EmptyForLoop()
    For emptyForIndex As Integer = 1 To 3 ' EXPECT: FBL-LOOP-013
    Next
End Sub

Sub EmptyForParenthesizedBounds()
    For parenthesizedForIndex As Integer = 1 To (2 + 1) Step (1 + 0) ' EXPECT: FBL-LOOP-013
    Next parenthesizedForIndex
End Sub

Sub EmptyForStringBound()
    For stringBoundIndex As Integer = 1 To Len(!"TO") ' EXPECT: FBL-LOOP-013
    Next stringBoundIndex
End Sub

Sub EmptyInlineForLoop()
    For inlineForIndex As Integer = 1 To 2 : Next ' EXPECT: FBL-LOOP-013
End Sub

Sub NestedForLoopsClosedTogether()
    For outerForIndex As Integer = 1 To 2
        For innerForIndex As Integer = 1 To 2 ' EXPECT: FBL-LOOP-013
        Next innerForIndex, outerForIndex
End Sub

' end of test_empty_loop_unsafe.bas
