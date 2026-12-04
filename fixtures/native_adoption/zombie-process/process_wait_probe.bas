' Project: fb-linter process-wait semantic probe
' File: process_wait_probe.bas
' Purpose: Exercise exact POSIX process acquisition and reaping facts.
' Responsibilities: Provide direct fork, waitpid, branching and PID aliases.
' This file intentionally does NOT contain: real process execution or product policy.

Extern "C"
    Declare Function fork CDecl Alias "fork" () As Long
    Declare Function vfork CDecl Alias "vfork" () As Long
    Declare Function waitpid CDecl Alias "waitpid" (ByVal processId As Long, _
        ByVal statusPointer As Long Ptr, ByVal options As Long) As Long
    Declare Function posix_kill CDecl Alias "kill" (ByVal processId As Long, _
        ByVal signalNumber As Long) As Long
    Declare Sub posix_exit CDecl Alias "exit" (ByVal statusValue As Long)
End Extern

Sub LeaksChild()
    Dim As Long processId = fork()

    If processId = 0 Then
        Exit Sub
    End If

    Print processId
End Sub

Sub ReapsChild()
    Dim As Long statusValue
    Dim As Long processId = fork()

    If processId = 0 Then
        Exit Sub
    End If

    waitpid(processId, @statusValue, 0)
End Sub

Sub ReapsAlias()
    Dim As Long statusValue
    Dim As Long processId = fork()
    Dim As Long aliasId = processId

    If processId = 0 Then
        Exit Sub
    End If

    waitpid(aliasId, @statusValue, 0)
End Sub

Sub WaitsConditionally(ByVal shouldWait As Integer)
    Dim As Long statusValue
    Dim As Long processId = fork()

    If processId = 0 Then Exit Sub
    If shouldWait Then waitpid(processId, @statusValue, 0)
End Sub

Sub WaitsInBothArms(ByVal chooseFirst As Integer)
    Dim As Long statusValue
    Dim As Long processId = fork()

    If processId = 0 Then Exit Sub
    If chooseFirst Then
        waitpid(processId, @statusValue, 0)
    Else
        waitpid(processId, @statusValue, 0)
    End If
End Sub

Sub ReturnsBeforeWait(ByVal returnEarly As Integer)
    Dim As Long statusValue
    Dim As Long processId = fork()

    If 0 = processId Then Exit Sub
    If returnEarly Then Exit Sub
    waitpid(processId, @statusValue, 0)
End Sub

Sub SignalsOnly()
    Dim As Long processId = fork()

    If processId <= 0 Then Exit Sub
    posix_kill(processId, 15)
End Sub

Sub ConsumeProcess(ByVal processId As Long)
    Print processId
End Sub

Sub TransfersToUnknownCallee()
    Dim As Long processId = fork()

    If processId <= 0 Then Exit Sub
    ConsumeProcess processId
End Sub

Sub UsesNonblockingWait()
    Dim As Long statusValue
    Dim As Long processId = fork()

    If processId <= 0 Then Exit Sub
    waitpid(processId, @statusValue, 1)
End Sub

Sub LosesPidBeforeWait()
    Dim As Long statusValue
    Dim As Long processId = fork()

    If processId <= 0 Then Exit Sub
    processId = 1
    waitpid(processId, @statusValue, 0)
End Sub

Sub LeaksVforkChild()
    Dim As Long processId = vfork()

    If processId <= 0 Then Exit Sub
    Print processId
End Sub

Sub ExitsUnconditionally()
    Dim As Long processId = fork()

    If processId <= 0 Then Exit Sub
    posix_exit 0
End Sub

Sub ExitsConditionally(ByVal shouldExit As Integer)
    Dim As Long processId = fork()

    If processId <= 0 Then Exit Sub
    If shouldExit Then posix_exit 0
End Sub

' end of process_wait_probe.bas
