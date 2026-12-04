' Project: fb-linter process termination fixtures
' File: test_stop_shadow.bas
' Purpose: Distinguish a user procedure from the runtime STOP alias.
' Responsibilities: Real name shadowing, selected calls and a native control.
' This file intentionally does NOT invoke a process-termination API.
#Lang "fb"
Namespace EventRouter
    Dim Shared As Long StopCount
    Sub Stop()
        StopCount += 1
    End Sub
End Namespace
EventRouter.Stop()
If EventRouter.StopCount <> 1 Then End 1
End 0
' end of test_stop_shadow.bas
