' Project: fb-linter process termination fixtures
' File: test_stop_continued.bas
' Purpose: Retain a continued call and a decoded Unicode column.
' Responsibilities: Independent callee sites outside generated spelling.
' This file intentionally does NOT execute process-termination calls.
#Lang "fb"
Private Sub NeverRun()
    Stop _ ' EXPECT-STOP:Stop
        (4)
    Dim As String Caption = "é": Stop(5) ' EXPECT-STOP:Stop
End Sub
End 0
' end of test_stop_continued.bas
