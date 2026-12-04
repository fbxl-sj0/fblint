' Project: fb-linter regression tests
' -------------------------------
'
' File: test_empty_loop_safe.bas
'
' Purpose:
'
'     Keep executable loop work, yields, inline bodies, and disabled code quiet.
'
' Responsibilities:
'
'     - exercise loop bodies that are not syntactically empty
'     - keep every procedure uncalled so test loops never run
'
' This file intentionally does NOT contain:
'
'     - an executable test entry point

#lang "fb"

Sub DoLoopWithWork()
    Dim As Integer EmptyLoopState = 0
    Do While EmptyLoopState = 0
        EmptyLoopState = 1
    Loop
End Sub

Sub WhileLoopWithYield()
    Dim As Integer EmptyLoopState = 0
    While EmptyLoopState = 0
        ' Sleep is used to prove yielding counts as executable loop work.
        ' FB-LINTER: DISABLE-NEXT-LINE FBL602 REASON: this fixture checks the empty-loop rule, not delay policy.
        Sleep 1
        EmptyLoopState = 1
    Wend
End Sub

Sub InlineLoopsWithWork()
    Dim As Integer EmptyLoopState = 0
    Do While EmptyLoopState = 0 : EmptyLoopState += 1 : Loop
    While EmptyLoopState = 0 : Sleep 1 : End While
End Sub

Sub ForLoopWithWork()
    Dim As Integer EmptyLoopState = 0
    For forIndex As Integer = 1 To 2
        EmptyLoopState += forIndex
    Next forIndex
End Sub

Sub NestedForLoopsWithWork()
    Dim As Integer EmptyLoopState = 0
    For outerForIndex As Integer = 1 To 2
        For innerForIndex As Integer = 1 To 2
            EmptyLoopState += innerForIndex
        Next innerForIndex, outerForIndex
End Sub

#if 0
Sub DisabledEmptyLoop()
    Do
    Loop
End Sub

Sub DisabledEmptyForLoop()
    For disabledForIndex As Integer = 1 To 2
    Next
End Sub
#endif

' end of test_empty_loop_safe.bas
