' Project: fb-linter semantic fixtures
' ------------------------------------
'
' File: test_stop_semantic.bas
'
' Purpose:
'
'     Probe compiler semantic output for the FreeBASIC STOP statement.
'
' Responsibilities:
'
'     - include direct STOP forms for compiler-side semantic inspection
'
' This file intentionally does NOT contain:
'
'     - a runnable test program
'     - any changes to the FreeBASIC compiler
'
#Lang "fb"

Sub ExerciseStop()
    Stop
    Stop 7
End Sub

Sub ExerciseLoopSteps()
    Dim As Integer I
    For I = 0 To 10 Step 1
    Next
    For I = 0 To 10
    Next
    For I = 10 To 0 Step -1
    Next
    For I = 0 To 10 Step 2
    Next
End Sub

' end of test_stop_semantic.bas
