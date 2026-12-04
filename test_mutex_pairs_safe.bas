'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_mutex_pairs_safe.bas
'
' Purpose:
'
'     Verify that a simple balanced mutex critical section does not trigger
'     the mutex pair diagnostics.
'
' Responsibilities:
'
'     - acquire and release the same mutex on one lexical path
'     - perform only non-blocking work while the mutex is held
'
' This file intentionally does NOT contain:
'
'     - an early exit from the critical section
'     - a blocking call while the mutex is held
'

#Lang "fb"

Sub UpdateValue(ByVal LockHandle As Any Ptr, ByRef Value As Integer)
    MutexLock LockHandle
    Value += 1
    MutexUnlock LockHandle
End Sub

Sub WaitForState(ByVal ConditionHandle As Any Ptr, _
    ByVal LockHandle As Any Ptr, ByRef Ready As Integer)

    MutexLock LockHandle

    While Ready = 0
        ' CondWait atomically releases the mutex and reacquires it on return.
        CondWait ConditionHandle, LockHandle
    Wend

    MutexUnlock LockHandle
End Sub

Sub AcquireMutexLock(ByVal LockHandle As Any Ptr)
    ' Lock wrappers intentionally return ownership to their caller.
    MutexLock LockHandle
End Sub

Sub ExitLoopWhileLocked(ByVal LockHandle As Any Ptr, _
    ByRef Values() As Integer)

    MutexLock LockHandle

    For Index As Integer = LBound(Values) To UBound(Values)
        If Values(Index) = 0 Then Exit For
    Next Index

    MutexUnlock LockHandle
End Sub

' end of test_mutex_pairs_safe.bas
