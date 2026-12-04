''
'' Project: fb-linter regression fixtures
'' --------------------------------------
''
'' File: test_c_library_contracts.bas
''
'' Purpose:
''
''     Exercise definite C library null and integer precondition failures.
''
'' Responsibilities:
''
''     * provide exact bodyless C aliases and ABI-compatible declarations
''     * distinguish invalid constants from documented boundary values
''     * retain wrong-signature and case-sensitive alias controls
''
'' This file intentionally does NOT contain:
''
''     * executable calls into the host C runtime
''     * FILE lifetime or stream-state expectations
''     * fixed-storage capacity expectations
''
#Lang "fb"

Extern "C"
    Declare Function ContractIsalnum Alias "isalnum" ( _
        ByVal CharacterCode As Long) As Long
    Declare Function ContractToupper Alias "toupper" ( _
        ByVal CharacterCode As Long) As Long
    Declare Function ContractGetenv Alias "getenv" ( _
        ByVal NameText As ZString Ptr) As ZString Ptr
    Declare Function ContractFdopen Alias "fdopen" ( _
        ByVal Descriptor As Long, ByVal ModeText As ZString Ptr) As Any Ptr
    Declare Function ContractFgets Alias "fgets" ( _
        ByVal Buffer As ZString Ptr, ByVal BufferSize As Long, _
        ByVal Stream As Any Ptr) As ZString Ptr
    Declare Function ContractFputs Alias "fputs" ( _
        ByVal TextValue As ZString Ptr, ByVal Stream As Any Ptr) As Long
    Declare Function ContractUngetc Alias "ungetc" ( _
        ByVal CharacterCode As Long, ByVal Stream As Any Ptr) As Long
    Declare Function ContractL64a Alias "l64a" ( _
        ByVal Value As LongInt) As ZString Ptr
    Declare Function ContractOpen Alias "open" ( _
        ByVal PathText As ZString Ptr, ByVal Flags As Long, ...) As Long
    Declare Function ContractOpenat Alias "openat" ( _
        ByVal DirectoryDescriptor As Long, ByVal PathText As ZString Ptr, _
        ByVal Flags As Long, ...) As Long
    Declare Function ContractDup2 Alias "dup2" ( _
        ByVal OldDescriptor As Long, ByVal NewDescriptor As Long) As Long
    Declare Function ContractFnmatch Alias "fnmatch" ( _
        ByVal PatternText As ZString Ptr, ByVal InputText As ZString Ptr, _
        ByVal Flags As Long) As Long
    Declare Function ContractClose Alias "close" ( _
        ByVal Descriptor As Long) As Long
    Declare Function ContractGetopt Alias "getopt" ( _
        ByVal ArgumentCount As Long, ByVal ArgumentValues As ZString Ptr Ptr, _
        ByVal OptionText As ZString Ptr) As Long
    Declare Function ContractClockGettime Alias "clock_gettime" ( _
        ByVal ClockId As Long, ByVal ResultObject As Any Ptr) As Long
    Declare Function ContractPthreadCreate Alias "pthread_create" ( _
        ByVal ThreadObject As Any Ptr, ByVal Attributes As Any Ptr, _
        ByVal StartRoutine As Any Ptr, ByVal UserData As Any Ptr) As Long

    '' These declarations are ABI controls, not spelling approximations. C
    '' aliases are case-sensitive, and a wide pointer is not a char pointer.
    Declare Function UppercaseGetenv Alias "GETENV" ( _
        ByVal NameText As ZString Ptr) As ZString Ptr
    Declare Function WideGetenv Alias "getenv" ( _
        ByVal NameText As WString Ptr) As ZString Ptr
End Extern

Private Sub ExerciseContracts(ByVal RuntimeChoice As Long)
    Dim As Long IntegerResult
    Dim As ZString Ptr TextResult
    Dim As Any Ptr StreamValue = CPtr(Any Ptr, 1)
    Dim As Any Ptr ThreadObject = CPtr(Any Ptr, 1)
    Dim As ZString * 8 TextBuffer
    Dim As ZString Ptr ArgumentValues(0 To 1)

    IntegerResult = ContractIsalnum(256) '' EXPECT[isalnum-high]: 256
    IntegerResult = ContractIsalnum(-2) '' EXPECT[isalnum-low]: -2
    IntegerResult = ContractToupper(1024) '' EXPECT[toupper-high]: 1024
    TextResult = ContractGetenv(CPtr(ZString Ptr, 0)) '' EXPECT[getenv-null]: CPtr(ZString Ptr, 0)

    StreamValue = ContractFdopen(-1, StrPtr("r")) '' EXPECT[fdopen-descriptor]: -1
    StreamValue = ContractFdopen(0, CPtr(ZString Ptr, 0)) '' EXPECT[fdopen-mode]: CPtr(ZString Ptr, 0)
    TextResult = ContractFgets(@TextBuffer, -1, StreamValue) '' EXPECT[fgets-size]: -1
    IntegerResult = ContractFputs(CPtr(ZString Ptr, 0), StreamValue) '' EXPECT[fputs-source]: CPtr(ZString Ptr, 0)
    IntegerResult = ContractUngetc(-2, StreamValue) '' EXPECT[ungetc-range]: -2
    TextResult = ContractL64a(-1) '' EXPECT[l64a-range]: -1

    IntegerResult = ContractOpen(CPtr(ZString Ptr, 0), 0) '' EXPECT[open-path]: CPtr(ZString Ptr, 0)
    IntegerResult = ContractOpenat(-101, StrPtr("entry"), 0) '' EXPECT[openat-directory]: -101
    IntegerResult = ContractOpenat(0, CPtr(ZString Ptr, 0), 0) '' EXPECT[openat-path]: CPtr(ZString Ptr, 0)
    IntegerResult = ContractDup2(0, -1) '' EXPECT[dup2-descriptor]: -1
    IntegerResult = ContractFnmatch(CPtr(ZString Ptr, 0), StrPtr("input"), 0) '' EXPECT[fnmatch-pattern]: CPtr(ZString Ptr, 0)
    IntegerResult = ContractFnmatch(StrPtr("*"), CPtr(ZString Ptr, 0), 0) '' EXPECT[fnmatch-input]: CPtr(ZString Ptr, 0)
    IntegerResult = ContractClose(-2) '' EXPECT[close-descriptor]: -2
    IntegerResult = ContractGetopt(-1, @ArgumentValues(0), StrPtr("a")) '' EXPECT[getopt-count]: -1
    IntegerResult = ContractClockGettime(0, CPtr(Any Ptr, 0)) '' EXPECT[clock-result]: CPtr(Any Ptr, 0)
    IntegerResult = ContractPthreadCreate(CPtr(Any Ptr, 0), 0, CPtr(Any Ptr, 1), 0) '' EXPECT[pthread-thread]: CPtr(Any Ptr, 0)
    IntegerResult = ContractPthreadCreate(ThreadObject, 0, _
        CPtr(Any Ptr, 0), 0) '' EXPECT[pthread-start]: CPtr(Any Ptr, 0)

    '' Exact boundary and unknown values must remain quiet.
    IntegerResult = ContractIsalnum(-1)
    IntegerResult = ContractIsalnum(0)
    IntegerResult = ContractIsalnum(255)
    IntegerResult = ContractIsalnum(RuntimeChoice)
    TextResult = ContractGetenv(StrPtr("PATH"))
    IntegerResult = ContractOpen(StrPtr("entry"), 0)
    IntegerResult = ContractOpenat(-100, StrPtr("entry"), 0)
    IntegerResult = ContractOpenat(RuntimeChoice, StrPtr("entry"), 0)
    IntegerResult = ContractClose(-1)
    IntegerResult = ContractClose(0)

    '' Similar source spelling without the exact external ABI must stay quiet.
    TextResult = UppercaseGetenv(CPtr(ZString Ptr, 0))
    TextResult = WideGetenv(CPtr(WString Ptr, 0))

    If TextResult <> 0 AndAlso IntegerResult = &H7FFFFFFF Then Print *TextResult
End Sub

ExerciseContracts Command(1) <> ""

'' end of test_c_library_contracts.bas
