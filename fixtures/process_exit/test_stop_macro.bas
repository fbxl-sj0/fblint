' Project: fb-linter process termination fixtures
' File: test_stop_macro.bas
' Purpose: Observe a compiler-selected STOP target inside macro expansion.
' Responsibilities: An actual call and a distinct physical invocation anchor.
' This file intentionally does NOT execute the process-termination call.
#Lang "fb"
#Define FinishNow Stop(3)
Private Sub NeverRun()
    FinishNow ' EXPECT-STOP:FinishNow
End Sub
End 0
' end of test_stop_macro.bas
