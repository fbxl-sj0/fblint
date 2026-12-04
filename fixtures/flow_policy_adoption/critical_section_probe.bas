''
'' Project: fb-linter critical-section qualification
'' File: critical_section_probe.bas
'' Purpose: Exercise C and native blocking calls under compiler-tracked locks.
'' Responsibilities: Positive path, nesting, branch and conservative controls.
'' This file intentionally does NOT provide real pthread or POSIX definitions.
''

#Lang "fb"

' The system-header spelling is intentionally retained for macro-value proof.
' FB-LINTER: DISABLE-NEXT-LINE FBL-PP-001
#Define O_NONBLOCK &H800

Extern "c"
    Declare Function c_pthread_lock Alias "pthread_mutex_lock" _
        (ByVal Mutex As Any Ptr) As Long
    Declare Function c_pthread_unlock Alias "pthread_mutex_unlock" _
        (ByVal Mutex As Any Ptr) As Long
    Declare Function c_pthread_trylock Alias "pthread_mutex_trylock" _
        (ByVal Mutex As Any Ptr) As Long
    Declare Function c_mtx_lock Alias "mtx_lock" _
        (ByVal Mutex As Any Ptr) As Long
    Declare Function c_mtx_unlock Alias "mtx_unlock" _
        (ByVal Mutex As Any Ptr) As Long
    Declare Function c_mtx_timedlock Alias "mtx_timedlock" _
        (ByVal Mutex As Any Ptr, ByVal TimeoutValue As Any Ptr) As Long
    Declare Function c_sleep Alias "sleep" (ByVal Seconds As ULong) As ULong
    Declare Function c_getc Alias "getc" (ByVal Stream As Any Ptr) As Long
    Declare Function c_fgets Alias "fgets" _
        (ByVal BufferValue As ZString Ptr, ByVal CountValue As Long, _
         ByVal Stream As Any Ptr) As ZString Ptr
    Declare Function c_read Alias "read" _
        (ByVal Descriptor As Long, ByVal BufferValue As Any Ptr, _
         ByVal CountValue As ULongInt) As LongInt
    Declare Function c_recv Alias "recv" _
        (ByVal Descriptor As Long, ByVal BufferValue As Any Ptr, _
         ByVal CountValue As ULongInt, ByVal Flags As Long) As LongInt
    Declare Function c_opaque Alias "opaque_callback" _
        (ByVal Mutex As Any Ptr) As Long
    Declare Function c_open Alias "open" _
        (ByVal PathValue As ZString Ptr, ByVal Flags As Long) As Long
End Extern

Dim Shared As Long GuardA, GuardB
Dim Shared As ZString * 32 ReadBuffer

Sub PositiveCases(ByVal ChoosePath As Integer)
    c_pthread_lock(@GuardA)
    c_sleep(1) '' BLOCK: sleep
    c_pthread_unlock(@GuardA)

    c_mtx_lock(@GuardA)
    c_getc(0) '' BLOCK: getc
    c_mtx_unlock(@GuardA)

    c_pthread_trylock(@GuardA)
    c_fgets(@ReadBuffer, 32, 0) '' BLOCK: fgets
    c_pthread_unlock(@GuardA)

    c_mtx_timedlock(@GuardA, 0)
    c_read(4, @ReadBuffer, 32) '' BLOCK: read
    c_mtx_unlock(@GuardA)

    c_pthread_lock(@GuardA)
    c_recv(4, @ReadBuffer, 32, 0) '' BLOCK: recv
    c_pthread_unlock(@GuardA)

    c_pthread_lock(@GuardA)
    c_pthread_lock(@GuardA)
    c_sleep(2) '' BLOCK: nested
    c_pthread_unlock(@GuardA)
    c_pthread_unlock(@GuardA)

End Sub

Sub BranchHeldCase(ByVal ChoosePath As Integer)
    If ChoosePath Then
        c_pthread_lock(@GuardA)
    End If
    c_getc(0) '' BLOCK: branch-held
    If ChoosePath Then
        c_pthread_unlock(@GuardA)
    End If
End Sub

Sub JoinHeldCase(ByVal ChoosePath As Integer)
    c_pthread_lock(@GuardA)
    If ChoosePath Then
        c_pthread_unlock(@GuardA)
    End If
    c_sleep(3) '' BLOCK: join-held
    If ChoosePath = 0 Then
        c_pthread_unlock(@GuardA)
    End If
End Sub

Sub WrongUnlockCase()
    c_pthread_lock(@GuardA)
    c_mtx_unlock(@GuardB)
    c_sleep(4) '' BLOCK: wrong-unlock
    c_pthread_unlock(@GuardA)
End Sub

Sub QuietCases()
    c_sleep(5)
    c_pthread_lock(@GuardA)
    c_pthread_unlock(@GuardA)
    c_getc(0)

    c_pthread_lock(@GuardA)
    c_read(-1, @ReadBuffer, 32)
    c_pthread_unlock(@GuardA)

    c_pthread_lock(@GuardA)
    c_read(c_open(@"device", O_NONBLOCK), @ReadBuffer, 32)
    c_pthread_unlock(@GuardA)

    c_pthread_lock(@GuardA)
    c_read(c_open(@"device", 0), @ReadBuffer, 32) '' BLOCK: blocking-open
    c_pthread_unlock(@GuardA)

    c_pthread_lock(@GuardA)
    c_opaque(@GuardA)
    c_recv(4, @ReadBuffer, 32, 0)
    c_pthread_unlock(@GuardA)

    c_pthread_lock(@GuardA)
    GuardA = 0
    c_sleep(6)
End Sub

PositiveCases(1)
BranchHeldCase(1)
JoinHeldCase(1)
WrongUnlockCase()
QuietCases()

'' end of critical_section_probe.bas
