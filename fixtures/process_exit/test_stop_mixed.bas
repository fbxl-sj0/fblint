' Project: fb-linter process termination fixtures
' File: test_stop_mixed.bas
' Purpose: Keep a runtime STOP call independent of an unrelated user name.
' Responsibilities: Distinct canonical targets and a never-executed exit site.
' This file intentionally does NOT execute the runtime STOP call.
#Lang "fb"
Namespace EventRouter
    Sub Stop()
    End Sub
End Namespace
Private Sub NeverRun()
    Stop(3) ' EXPECT-STOP:Stop
End Sub
EventRouter.Stop()
End 0
' end of test_stop_mixed.bas
