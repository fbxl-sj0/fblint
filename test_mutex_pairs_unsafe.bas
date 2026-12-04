'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_mutex_pairs_unsafe.bas
'
' Purpose:
'
'     Verify that the mutex pair diagnostics still identify an early exit and
'     a blocking call while a mutex is held.
'
' Responsibilities:
'
'     - leave one critical section without unlocking
'     - sleep inside a separate balanced critical section
'
' This file intentionally does NOT contain:
'
'     - application behavior
'     - an ambiguous mutex ownership pattern
'

#Lang "fb"

Sub ExitWhileLocked(ByVal LockHandle As Any Ptr)
    MutexLock LockHandle
    Exit Sub
End Sub

Sub BlockWhileLocked(ByVal LockHandle As Any Ptr)
    MutexLock LockHandle
    Sleep 1
    MutexUnlock LockHandle
End Sub

' end of test_mutex_pairs_unsafe.bas
