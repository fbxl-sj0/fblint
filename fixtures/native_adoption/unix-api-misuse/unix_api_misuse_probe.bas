''
'' Project: fb-linter Unix API misuse qualification
'' File: unix_api_misuse_probe.bas
'' Purpose: Exercise exact open, getline and pthread_once misuse contracts.
'' Responsibilities: Positive, safe and uncertain native semantic cases.
'' This file intentionally does NOT execute imported calls or link a program.
''

#Lang "fb"

#Ifdef __FB_64BIT__
Type ProbeSize As ULongInt
Type ProbeSSize As LongInt
#Else
Type ProbeSize As UInteger
Type ProbeSSize As Long
#EndIf

Type ProbeOnceControl
    State As Long
End Type

Type ProbeFile
    Opaque As Long
End Type

Extern "C"
    Declare Function c_open Alias "open"( _
        ByVal PathName As Const ZString Ptr, _
        ByVal Flags As Long, ...) As Long
    Declare Function c_openat Alias "openat"( _
        ByVal DirectoryFd As Long, _
        ByVal PathName As Const ZString Ptr, _
        ByVal Flags As Long, ...) As Long
    Declare Function c_getline Alias "getline"( _
        ByVal LinePointer As ZString Ptr Ptr, _
        ByVal SizePointer As ProbeSize Ptr, _
        ByVal Stream As ProbeFile Ptr) As ProbeSSize
    Declare Function c_getdelim Alias "getdelim"( _
        ByVal LinePointer As ZString Ptr Ptr, _
        ByVal SizePointer As ProbeSize Ptr, _
        ByVal Delimiter As Long, _
        ByVal Stream As ProbeFile Ptr) As ProbeSSize
    Declare Function c_pthread_once Alias "pthread_once"( _
        ByVal Control As ProbeOnceControl Ptr, _
        ByVal Initializer As Sub CDecl()) As Long
End Extern

#Define O_RDONLY 0
#Define O_CREAT (&H200)

Dim Shared SharedOnce As ProbeOnceControl
Dim Shared SharedBuffer(0 To 15) As UByte

Sub InitializeOnce CDecl()
End Sub

Sub ExerciseOpen(ByVal DynamicFlags As Long)
    Dim As Long KnownCreate = O_CREAT
    Dim As Long ResultValue

    ResultValue = c_open("alpha", O_CREAT) '' UNIX-OPEN: missing mode
    ResultValue = c_open("literal", &H200) '' UNIX-OPEN: literal missing mode
    ResultValue = c_openat(-1, "beta", KnownCreate) '' UNIX-OPEN: missing mode
    ResultValue = c_open("gamma", O_CREAT, @SharedBuffer(0)) '' UNIX-OPEN: noninteger mode
    ResultValue = c_open("delta", O_CREAT, &O600, 7) '' UNIX-OPEN: excess argument

    ResultValue = c_open("safe", O_RDONLY)
    ResultValue = c_open("safe-create", O_CREAT, &O600)
    ResultValue = c_open("unknown", DynamicFlags)
End Sub

Sub LineNullPointer()
    Dim As ProbeSize SmallSize = 16
    Dim As ProbeFile Ptr StreamValue = CPtr(ProbeFile Ptr, 1)
    Dim As ProbeSSize ResultValue

    ResultValue = c_getline(0, @SmallSize, StreamValue) '' UNIX-LINE: null line pointer
End Sub

Sub LineNullSize()
    Dim As ZString Ptr BufferPointer = CPtr(ZString Ptr, @SharedBuffer(0))
    Dim As ProbeFile Ptr StreamValue = CPtr(ProbeFile Ptr, 1)
    Dim As ProbeSSize ResultValue

    ResultValue = c_getline(@BufferPointer, 0, StreamValue) '' UNIX-LINE: null size pointer
End Sub

Sub LineSmallBuffer()
    Dim As ProbeSize LargeSize = 32
    Dim As ZString Ptr BufferPointer = CPtr(ZString Ptr, @SharedBuffer(0))
    Dim As ProbeFile Ptr StreamValue = CPtr(ProbeFile Ptr, 1)
    Dim As ProbeSSize ResultValue

    ResultValue = c_getline(@BufferPointer, @LargeSize, StreamValue) '' UNIX-LINE: buffer too small
End Sub

Sub LineSafeBuffer()
    Dim As ProbeSize SmallSize = 16
    Dim As ZString Ptr BufferPointer = CPtr(ZString Ptr, @SharedBuffer(0))
    Dim As ProbeFile Ptr StreamValue = CPtr(ProbeFile Ptr, 1)
    Dim As ProbeSSize ResultValue

    ResultValue = c_getline(@BufferPointer, @SmallSize, StreamValue)
End Sub

Sub LineNullBuffer()
    Dim As ProbeSize LargeSize = 32
    Dim As ZString Ptr NullBuffer = 0
    Dim As ProbeFile Ptr StreamValue = CPtr(ProbeFile Ptr, 1)
    Dim As ProbeSSize ResultValue

    ResultValue = c_getdelim(@NullBuffer, @LargeSize, 10, StreamValue)
End Sub

Sub ExerciseOnce()
    Dim As ProbeOnceControl LocalOnce
    Static As ProbeOnceControl StaticOnce
    Dim As ProbeOnceControl Ptr LocalAlias = @LocalOnce
    Dim As Long ResultValue

    ResultValue = c_pthread_once(@LocalOnce, @InitializeOnce) '' UNIX-ONCE: local control
    ResultValue = c_pthread_once(LocalAlias, @InitializeOnce) '' UNIX-ONCE: local alias

    ResultValue = c_pthread_once(@StaticOnce, @InitializeOnce)
    ResultValue = c_pthread_once(@SharedOnce, @InitializeOnce)
End Sub

'' end of unix_api_misuse_probe.bas
