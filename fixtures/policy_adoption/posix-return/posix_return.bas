' Project: fb-linter POSIX result qualification
' File: posix_return.bas
' Purpose: Exercise original comparisons and native status contracts.
' Responsibilities: Positive sites and independent identity/value controls.
' This file intentionally does NOT execute any imported function.
Extern "C"
    Declare Function Advice Alias "posix_fadvise" (ByVal Handle As Long, ByVal StartAt As LongInt, ByVal Count As LongInt, ByVal Mode As Long) As Long
    Declare Function AllocateAligned Alias "posix_memalign" (ByVal Buffer As Any Ptr Ptr, ByVal Alignment As UInteger, ByVal Length As UInteger) As Long
    Declare Function BarrierWait Alias "pthread_barrier_wait" (ByVal Barrier As Any Ptr) As Long
    Declare Function EqualThread Alias "pthread_equal" (ByVal FirstId As UInteger, ByVal SecondId As UInteger) As Long
    Declare Function OpenTerminal Alias "posix_openpt" (ByVal Flags As Long) As Long
    Declare Function UnknownApi Alias "posix_project_specific" (ByVal Value As Long) As Long
    Declare Function WrongSignature Alias "pthread_mutex_lock" (ByVal Mutex As Long) As Long
    Declare Function WrongReturn Alias "pthread_cond_signal" (ByVal Condition As Any Ptr) As Double
End Extern

Function pthread_local_body(ByVal Value As Long) As Long
    Return Value
End Function

Namespace LocalImplementations
    Function LocalLock CDecl Alias "pthread_mutex_lock" (ByVal Mutex As Any Ptr) As Long
        Return -1
    End Function
End Namespace

#Define FailedAdvice() (Advice(0, 0, 0, 0) < 0)

Sub ReviewStatus()
    Dim As Integer Result
    Result = Advice(0, 0, 0, 0) < 0 ' POSIX: <
    Result = 0 > Advice(0, 0, 0, 0) ' POSIX: >
    Result = Advice(0, 0, 0, 0) >= 0 ' POSIX: >=
    Result = 0 <= Advice(0, 0, 0, 0) ' POSIX: <=
    Result = Advice(0, 0, 0, 0) = -1 ' POSIX: =
    Result = -2 = Advice(0, 0, 0, 0) ' POSIX: =
    Result = Advice(0, 0, 0, 0) <> -5 ' POSIX: <>
    Result = -4 <> Advice(0, 0, 0, 0) ' POSIX: <>
    Result = Advice(0, 0, 0, 0) < -1 ' POSIX: <
    Result = -1 > Advice(0, 0, 0, 0) ' POSIX: >
    Result = Advice(0, 0, 0, 0) <= -1 ' POSIX: <=
    Result = -1 >= Advice(0, 0, 0, 0) ' POSIX: >=
    Result = ((Advice(0, 0, 0, 0))) < 0 ' POSIX: <
    Result = FailedAdvice() ' POSIX: FailedAdvice
    Dim As Any Ptr Buffer
    Result = AllocateAligned(@Buffer, 16, 64) < 0 ' POSIX: <
    Result = Advice(0, 0, 0, 0) > 0
    Result = Advice(0, 0, 0, 0) <= 0
    Result = Advice(0, 0, 0, 0) = 0
    Result = Advice(0, 0, 0, 0) <> 0
    Result = Advice(0, 0, 0, 0) > -1
    Result = Advice(0, 0, 0, 0) >= -1
    Result = Advice(0, 0, 0, 0) < 0.0
    Result = Advice(0, 0, 0, 0) = -0
    Const NegativeCode = -1
    Result = Advice(0, 0, 0, 0) = NegativeCode
    Result = Advice(0, 0, 0, 0) = (0 - 1)
    Result = CByte(Advice(0, 0, 0, 0)) < 0
    Dim As Long StoredResult = Advice(0, 0, 0, 0)
    Result = StoredResult < 0
    Result = pthread_local_body(-1) < 0
    Result = LocalImplementations.LocalLock(0) < 0
    Dim As Function(ByVal As Long, ByVal As LongInt, ByVal As LongInt, ByVal As Long) As Long Indirect = @Advice
    Result = Indirect(0, 0, 0, 0) < 0
    Result = CLng(Advice(0, 0, 0, 0)) < 0
    Result = UnknownApi(-1) < 0
    Result = WrongSignature(0) < 0
    Result = WrongReturn(0) < 0
    Result = BarrierWait(0) < 0
    Result = EqualThread(0, 0) < 0
    Result = OpenTerminal(0) < 0
    Dim As Integer NotEvaluated = SizeOf(Advice(0, 0, 0, 0) < 0)
End Sub

' end of posix_return.bas
