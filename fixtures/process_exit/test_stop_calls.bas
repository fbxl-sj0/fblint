' Project: fb-linter process termination fixtures
' File: test_stop_calls.bas
' Purpose: Prove actual runtime calls instead of global spelling recognition.
' Responsibilities: Direct, inline, macro, address and source-name controls.
' This file intentionally does NOT execute a process-termination call.
#Lang "fb"
#Include Once "test_stop_calls.bi"
#Define StopOnce Stop(1)
#Define NestedStop StopOnce
#Define RepeatedStop Stop(1): Stop(2)
#Define AddressOnly @Stop

Private Sub NeverRun()
    Stop ' EXPECT-STOP:Stop
    Stop 1 ' EXPECT-STOP:Stop
    If 0 Then Stop Else Stop(0) ' EXPECT-STOP:Stop; EXPECT-STOP:Stop
    Stop(CInt(CUInt(@Stop))) ' EXPECT-STOP:Stop
    Dim As Sub(ByVal Value As Const Long) Finish = @Stop
    Finish(0)
    Finish = AddressOnly
    StopOnce ' EXPECT-STOP:StopOnce
    NestedStop ' EXPECT-STOP:NestedStop
    RepeatedStop ' EXPECT-STOP:RepeatedStop
    ' FB-LINTER: DISABLE-NEXT-LINE FBL-CF-012
    Stop 5 ' EXPECT-STOP-SUPPRESSED:Stop
    Dim As String NoteText = "Stop: StopOnce"
    ' Stop is a comment, not a call.
    EventRouter.Stop(1)
End Sub
#If 0
    Stop 8
#EndIf
#Line 900 "logical-stop.bas"
Private Sub NeverRunRemapped()
    Stop 6 ' EXPECT-STOP:Stop
End Sub
EventRouter.Stop(5)
If EventRouter.Deliveries <> 5 Then End 1
End 0
' end of test_stop_calls.bas
