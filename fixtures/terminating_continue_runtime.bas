' Project: fb-linter native behavior controls
' File: terminating_continue_runtime.bas
' Purpose: Prove post-test and multi-level CONTINUE behavior independently.
' Responsibilities: Count body effects and check automatic cleanup.
' This file intentionally does NOT invoke the linter or execute infinite loops.
#Lang "fb"

Dim Shared bodyCount As Integer
Dim Shared cleanupCount As Integer

Type CleanupValue
    Value As Integer
    Declare Destructor()
End Type

Destructor CleanupValue()
    cleanupCount += 1
End Destructor

Sub CheckBehavior()
    Do
        Dim localValue As CleanupValue
        bodyCount += 1
        Continue Do ' TERMINATING: Continue
        bodyCount += 1000
    Loop While 0
    Do
        bodyCount += 1
        Continue Do ' TERMINATING: Continue
        bodyCount += 1000
    Loop Until 0.5
    Do
        bodyCount += 1
        Continue Do ' TERMINATING: Continue
    Loop While Cast(Integer, 0.4)
    Do
        Do
            bodyCount += 1
            Continue Do, Do ' TERMINATING: Continue
            bodyCount += 1000
        Loop
        bodyCount += 1000
    Loop Until -1
    Do
        For counter As Integer = 1 To 3
            bodyCount += 1
            Continue Do ' TERMINATING: Continue
        Next
        bodyCount += 1000
    Loop While -0.0
    ' These are deliberate negatives: pre-testing skips the body, while a
    ' dynamic condition permits multiple iterations before it becomes false.
    Do While 0
        bodyCount += 1000
        Continue Do
    Loop
    Dim dynamicCount As Integer
    Do
        dynamicCount += 1
        Continue Do
    Loop While dynamicCount < 3
    If bodyCount <> 5 OrElse cleanupCount <> 1 OrElse dynamicCount <> 3 Then End 1
End Sub

CheckBehavior()
Print "NATIVE_CONTINUE_BEHAVIOR=PASS"
End 0
' end of terminating_continue_runtime.bas
