' Project: fb-linter upstream audit
' File: test_leading_loop_guard.bas
' Purpose: Exercise leading conditional exits of the exact enclosing loop.
' Responsibilities: Constant-true loop forms, branch ownership and quiet controls.
' This file intentionally does NOT execute potentially infinite loops.
#lang "fb"

Sub CheckGuards(ByVal StopFlag As Integer, ByRef Total As Integer)
    Do ' GUARD: Do
        If StopFlag Then Exit Do
        Total += 1
    Loop
    While True ' GUARD: While
        If StopFlag > 1 Then
            Exit While
        End If
        Total += 1
    Wend
    Do While 1 ' GUARD: Do
        If StopFlag Then Exit Do
        Total += 1
    Loop
    Do Until 0 ' GUARD: Do
        If StopFlag Then Exit Do
        Total += 1
    Loop
    Do ' GUARD: Do
        If StopFlag Then Exit Do
        Total += 1
    Loop While 1
    Do ' GUARD: Do
        If StopFlag Then Exit Do
        Total += 1
    Loop Until 0
    Do ' GUARD: Do
        If StopFlag Then
            Exit Do
        ElseIf Total Then
            Exit Do
        Else
            Total += 1
        End If
    Loop
    Do ' GUARD: Do
        If StopFlag Then Exit Do
        If Total > 10 Then Exit Do
        Total += 1
    Loop
    Do While StopFlag
        If Total Then Exit Do
        Total += 1
    Loop
    Do
        Total += 1
        If StopFlag Then Exit Do
    Loop
    Do
        If StopFlag Then Continue Do
        Total += 1
    Loop
    Do
        If StopFlag Then Exit Sub
        Total += 1
    Loop
    Do
        Do
            If StopFlag Then Exit Do, Do
            Total += 1
        Loop
    Loop
    Do
        If StopFlag Then Exit Do
    Loop While 0
End Sub

' end of test_leading_loop_guard.bas
