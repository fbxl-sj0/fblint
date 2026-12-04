'' Project: fblint upstream rule qualification
'' File: vfork_child_probe.bas
'' Purpose: Exercise operations reached in a FreeBASIC vfork child path.
'' Responsibilities: Supply exact child, parent, allowlist and flow controls.
'' This file intentionally does NOT execute the declared process APIs.

#Lang "fb"

Extern "C"
    Declare Function SpawnShared Alias "vfork" () As Long
    Declare Sub ExitChild Alias "_exit" (ByVal StatusCode As Long)
    Declare Function ReplaceImage Alias "execve" ( _
        ByVal PathName As Const ZString Ptr, _
        ByVal Arguments As Any Ptr, ByVal Environment As Any Ptr) As Long
    Declare Function WriteText Alias "puts" ( _
        ByVal Text As Const ZString Ptr) As Long
End Extern

Dim Shared SharedValue As Long

Private Sub LocalWork()
End Sub

Private Function ChildWrite(ByVal Selector As Long) As Long
    Dim ProcessId As Long = SpawnShared()
    If ProcessId = 0 Then
        Selector = 1
        ExitChild 0
    End If
    Return 0
End Function

Private Function ChildDeclaration() As Long
    Dim ProcessId As Long = SpawnShared()
    If ProcessId <> 0 Then Return 0
    Dim ChildLocal As Long = 1
    ExitChild 0
    Return 0
End Function

Private Function ChildSharedWrite() As Long
    Dim ProcessId As Long = SpawnShared()
    If ProcessId <> 0 Then Return 0
    SharedValue = 1
    ExitChild 0
    Return 0
End Function

Private Function ChildLocalCall() As Long
    Dim ProcessId As Long = SpawnShared()
    If ProcessId = 0 Then
        LocalWork
        ExitChild 0
    End If
    Return 0
End Function

Private Function ChildExternalCall() As Long
    Dim ProcessId As Long = SpawnShared()
    If ProcessId <> 0 Then Return 0
    WriteText "child"
    ExitChild 0
    Return 0
End Function

Private Function ChildReturn() As Long
    Dim ProcessId As Long = SpawnShared()
    If ProcessId <> 0 Then Return 0
    Return 1
End Function

Private Function AllowedResultWrite() As Long
    Dim ProcessId As Long = SpawnShared()
    If ProcessId = 0 Then
        ProcessId = 1
        ExitChild 0
    End If
    Return 0
End Function

Private Function AllowedExecAndExit() As Long
    Dim ProcessId As Long = SpawnShared()
    If ProcessId <> 0 Then Return 0
    ReplaceImage "program", 0, 0
    ExitChild 1
    Return 0
End Function

Private Function ParentOperations() As Long
    Dim ProcessId As Long = SpawnShared()
    If ProcessId = 0 Then ExitChild 0
    SharedValue = 2
    LocalWork
    Return 0
End Function

Private Function UnboundChildCall() As Long
    SpawnShared()
    LocalWork
    ExitChild 0
    Return 0
End Function

Private Function DirectChildCall() As Long
    If SpawnShared() = 0 Then
        LocalWork
        ExitChild 0
    End If
    Return 0
End Function

Private Function DirectParentCall() As Long
    If SpawnShared() <> 0 Then LocalWork
    ExitChild 0
    Return 0
End Function

Private Function OverwrittenResult() As Long
    Dim ProcessId As Long = SpawnShared()
    ProcessId = 1
    If ProcessId <> 0 Then Return 0
    ExitChild 0
    Return 0
End Function

Private Function UnknownBranch(ByVal Selector As Long) As Long
    Dim ProcessId As Long = SpawnShared()
    If Selector Then LocalWork
    If ProcessId = 0 Then ExitChild 0
    Return 0
End Function

'' Keep procedures referenced so the compiler emits every body.
If SharedValue Then
    SharedValue += ChildWrite(SharedValue)
    SharedValue += ChildDeclaration()
    SharedValue += ChildSharedWrite()
    SharedValue += ChildLocalCall()
    SharedValue += ChildExternalCall()
    SharedValue += ChildReturn()
    SharedValue += AllowedResultWrite()
    SharedValue += AllowedExecAndExit()
    SharedValue += ParentOperations()
    SharedValue += UnboundChildCall()
    SharedValue += DirectChildCall()
    SharedValue += DirectParentCall()
    SharedValue += OverwrittenResult()
    SharedValue += UnknownBranch(SharedValue)
End If

'' end of vfork_child_probe.bas
