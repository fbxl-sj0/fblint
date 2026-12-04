' Project: fb-linter regression fixtures
' File: test_terminating_continue.bas
' Purpose: Exercise native CONTINUE destinations in post-tested loops.
' Responsibilities: Terminating predicates and resolved nested-loop controls.
' This file intentionally does NOT execute its deliberately infinite loops.
#Lang "fb"
#Define ContinueMacro Continue Do
#Define CloseMacro Loop While 0
#Define StopValue (2 - 2)

Sub CheckContinues(ByVal flag As Integer)
    Dim index As Integer
    Do
        Continue Do ' TERMINATING: Continue
    Loop While 0
    Do
        Continue Do ' TERMINATING: Continue
    Loop Until -1
    Do
        Continue Do
    Loop While flag
    Do While 0
        Continue Do
    Loop
    Do
        Do
            Continue Do
            Continue Do, Do ' TERMINATING: Continue
        Loop While flag
    Loop Until 1
    Do
        For index = 1 To 3
            Print index
            Continue For
            Continue Do ' TERMINATING: Continue
        Next
    Loop While 0
    Do
        If flag Then Continue Do ' TERMINATING: Continue
    Loop While StopValue
    Do
        ContinueMacro ' TERMINATING: ContinueMacro
    CloseMacro
    Do
        Continue Do ' TERMINATING: Continue
    Loop While -0.0
    Do
        Continue Do ' TERMINATING: Continue
    Loop Until 0.5
    Do
        Select Case flag
        Case 0
            Continue Do ' TERMINATING: Continue
        End Select
    Loop While (1 = 2)
    Do
        Continue Do
    Loop While 1
    Do
        Continue Do
    Loop Until 0
    Do
        Continue Do
        Exit Do
    Loop
    Do Until -1
        Continue Do
    Loop
    While flag
        Continue While
        Exit While
    Wend
    Do
        Do
            Continue Do ' TERMINATING: Continue
        Loop While 0
        Continue Do
    Loop While flag
    Do
        Continue Do ' TERMINATING: Continue
    Loop While Cast(Integer, 0.4)
    Do
        Continue Do
    Loop Until Cast(Integer, 0.4)
End Sub

' end of test_terminating_continue.bas
