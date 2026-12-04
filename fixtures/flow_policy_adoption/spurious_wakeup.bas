' Project: fb-linter spurious wakeup qualification
' File: spurious_wakeup.bas
' Purpose: Exercise exact wait identities and compiler-owned retry predicates.
' Responsibilities: Real loop, branch, status, source-origin and identity controls.
' This file intentionally does NOT run threads or execute a wait.
Extern "C"
    Declare Function CWait Alias "cnd_wait" (ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr) As Long
    Declare Function TimedWait Alias "cnd_timedwait" (ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr, ByVal Deadline As Any Ptr) As Long
    Declare Function PWait Alias "pthread_cond_wait" (ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr) As Long
    Declare Function WrongReturn Alias "cnd_timedwait" (ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr, ByVal Deadline As Any Ptr) As Double
    Declare Function WrongArity Alias "cnd_wait" (ByVal Condition As Any Ptr) As Long
End Extern

#Define UnsafeWait(Condition, Mutex) CondWait(Condition, Mutex)
#Define NestedWait(Condition, Mutex) UnsafeWait(Condition, Mutex)

Sub DirectWait(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr)
    CondWait(Condition, Mutex) ' WAKE: CondWait
End Sub

Sub IfWait(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr, ByRef Ready As Long)
    If Ready = 0 Then
        CWait(Condition, Mutex) ' WAKE: CWait
    End If
End Sub

Sub WhileWait(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr, ByRef Ready As Long)
    While Ready = 0
        CondWait(Condition, Mutex)
    Wend
End Sub

Sub OneShotLoop(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr, ByRef Ready As Long)
    While Ready = 0
        CWait(Condition, Mutex) ' WAKE: CWait
        Exit While
    Wend
End Sub

Sub ExplicitRetry(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr, ByRef Ready As Long)
    Do
        CondWait(Condition, Mutex)
        If Ready Then Exit Do
    Loop
End Sub

Sub StatusIsNotPredicate(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr)
    Do
        Dim As Long Status = CWait(Condition, Mutex) ' WAKE: CWait
        If Status <> 0 Then Exit Do
    Loop
End Sub

Sub BareCWait(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr)
    CWait(Condition, Mutex) ' WAKE: CWait
    TimedWait(Condition, Mutex, 0) ' WAKE: TimedWait
    PWait(Condition, Mutex) ' WAKE: PWait
End Sub

Sub ConstantLoop(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr)
    While 1
        CondWait(Condition, Mutex) ' WAKE: CondWait
    Wend
End Sub

Sub CountedLoop(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr)
    For Counter As Long = 1 To 5
        CWait(Condition, Mutex) ' WAKE: CWait
    Next
End Sub

Sub StatusLoop(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr)
    Do While CWait(Condition, Mutex) <> 0 ' WAKE: CWait
    Loop
End Sub

Sub MacroWaits(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr)
    UnsafeWait(Condition, Mutex) ' WAKE: UnsafeWait
    NestedWait(Condition, Mutex) ' WAKE: NestedWait
End Sub

Sub PretestWait(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr, ByRef Ready As Long)
    Do Until Ready
        CondWait(Condition, Mutex)
    Loop
End Sub

Sub PosttestWait(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr, ByRef Ready As Long)
    Do
        CWait(Condition, Mutex)
    Loop While Ready = 0
End Sub

Sub GuardedArm(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr, ByRef Ready As Long)
    Do
        If Ready = 0 Then
            CondWait(Condition, Mutex)
        Else
            Ready = 0
        End If
    Loop
End Sub

Sub ExplicitGotoRetry(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr, ByRef Ready As Long)
RetryWait:
    If Ready Then Exit Sub
    CondWait(Condition, Mutex)
    GoTo RetryWait
End Sub

Sub CopiedStatusIsNotPredicate(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr)
    Do
        Dim As Long Status = CWait(Condition, Mutex) ' WAKE: CWait
        Dim As Long CopiedStatus = Status + 1
        If CopiedStatus Then Exit Do
    Loop
End Sub

Sub ReusedStatusBecomesApplicationData(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr, ByRef Ready As Long)
    Do
        Dim As Long Status = CWait(Condition, Mutex)
        Status = Ready
        If Status Then Exit Do
    Loop
End Sub

Namespace LocalImplementation
    Function LocalWait CDecl Alias "cnd_wait" (ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr) As Long
        Return -1
    End Function
End Namespace

Sub IdentityControls(ByVal Condition As Any Ptr, ByVal Mutex As Any Ptr)
    WrongReturn(Condition, Mutex, 0)
    WrongArity(Condition)
    LocalImplementation.LocalWait(Condition, Mutex)
    Dim As Function(ByVal As Any Ptr, ByVal As Any Ptr) As Long Indirect = @CWait
    Indirect(Condition, Mutex)
End Sub

' end of spurious_wakeup.bas
