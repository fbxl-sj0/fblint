' Project: fb-linter process termination fixtures
' File: test_stop_calls.bi
' Purpose: Keep included runtime and unrelated source calls independent.
' Responsibilities: Namespace ownership, source ABI aliases and included sites.
' This file intentionally does NOT execute a process-termination call.
#Ifndef TEST_STOP_CALLS_BI
#Define TEST_STOP_CALLS_BI
Namespace EventRouter
    Dim Shared As Long Deliveries
    Sub Stop(ByVal Value As Long)
        Deliveries += Value
    End Sub
End Namespace
Extern "C"
    Declare Sub ForeignStop Alias "fb_End" (ByVal Value As Long)
End Extern
Private Sub NeverRunIncluded()
    Stop 4 ' EXPECT-STOP:Stop
    ForeignStop(0)
End Sub
#EndIf
' end of test_stop_calls.bi
