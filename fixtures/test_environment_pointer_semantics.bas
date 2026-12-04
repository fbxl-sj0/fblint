''
'' Project: fb-linter regression fixtures
'' File: test_environment_pointer_semantics.bas
'' Purpose: Exercise C library-owned pointer invalidation and local aliases.
'' Responsibilities: Exact APIs, ordered calls, branches, loops and source sites.
'' This file intentionally does NOT execute successfully or provide C stubs.
''
#Lang "fb"

Extern "C"
    Declare Function EnvironmentGetenv Alias "getenv" ( _
        ByVal NameText As ZString Ptr) As ZString Ptr
    Declare Function EnvironmentSetenv Alias "setenv" ( _
        ByVal NameText As ZString Ptr, ByVal ValueText As ZString Ptr, _
        ByVal OverwriteValue As Long) As Long
    Declare Function EnvironmentUnsetenv Alias "unsetenv" ( _
        ByVal NameText As ZString Ptr) As Long
    Declare Function EnvironmentPutenv Alias "putenv" ( _
        ByVal AssignmentText As ZString Ptr) As Long
    Declare Function EnvironmentPutenvS Alias "_putenv_s" ( _
        ByVal NameText As ZString Ptr, ByVal ValueText As ZString Ptr) As Long
    Declare Function EnvironmentWidePutenvS Alias "_wputenv_s" ( _
        ByVal NameText As WString Ptr, ByVal ValueText As WString Ptr) As Long
    Declare Function EnvironmentStrerror Alias "strerror" ( _
        ByVal ErrorValue As Long) As ZString Ptr
    Declare Function EnvironmentSetlocale Alias "setlocale" ( _
        ByVal CategoryValue As Long, ByVal LocaleText As ZString Ptr) As ZString Ptr
    Declare Function EnvironmentLocaleconv Alias "localeconv" () As Any Ptr
    Declare Function EnvironmentAsctime Alias "asctime" ( _
        ByVal TimeValue As Any Ptr) As ZString Ptr
    Declare Function EnvironmentPuts Alias "puts" ( _
        ByVal TextValue As ZString Ptr) As Long
    Declare Sub EnvironmentObserve Alias "fblint_observe_pointer" ( _
        ByVal PointerValue As ZString Ptr)
    Declare Sub EnvironmentReplace Alias "fblint_replace_pointer" ( _
        ByRef PointerValue As ZString Ptr)
    Declare Sub EnvironmentCharacterWrite Alias "fblint_character_write" ( _
        ByRef TextValue As ZString)

    '' These contracts deliberately resemble a tracked API but fail one exact
    '' ABI requirement. Names alone must never establish an invalidation fact.
    Declare Function WrongGetenvReturn Alias "getenv" ( _
        ByVal NameText As ZString Ptr) As Any Ptr
    Declare Function WrongSetenvArity Alias "setenv" ( _
        ByVal NameText As ZString Ptr, ByVal ValueText As ZString Ptr) As Long
    Declare Function UppercaseGetenv Alias "GETENV" ( _
        ByVal NameText As ZString Ptr) As ZString Ptr
End Extern

#Define ENVIRONMENT_POINTER_READ(PointerValue) Print *PointerValue
#Define ENVIRONMENT_POINTER_INVALIDATE() _
    EnvironmentSetenv("MACRO_NAME", "MACRO_VALUE", 1)

Private Function InternalGetenv(ByVal NameText As ZString Ptr) As ZString Ptr
    Return NameText
End Function

Private Sub InternalReplace(ByRef PointerValue As ZString Ptr)
    PointerValue = 0
End Sub

Private Sub InternalObserve(ByVal PointerValue As ZString Ptr)
    If PointerValue = CPtr(ZString Ptr, -1) Then Print "unreachable observation"
End Sub

Private Sub CheckEnvironmentInvalidators(ByVal ConditionValue As Long)
    Dim As Long ResultValue
    Dim As ZString Ptr FirstPointer = EnvironmentGetenv("FIRST")
    Dim As ZString Ptr AliasPointer = FirstPointer
    ResultValue = EnvironmentSetenv("SECOND", "VALUE", 1)
    Print *AliasPointer '' EXPECT[AliasPointer]: FBL-PTR-041
    ResultValue = EnvironmentPuts(FirstPointer) '' EXPECT[FirstPointer]: FBL-PTR-041

    FirstPointer = EnvironmentGetenv("THIRD")
    AliasPointer = EnvironmentGetenv("FOURTH")
    Print *FirstPointer
    FirstPointer = EnvironmentGetenv("FIFTH")
    ResultValue = EnvironmentSetenv("SIXTH", "VALUE", 1)
    FirstPointer = EnvironmentGetenv("SIXTH")
    Print *FirstPointer

    FirstPointer = EnvironmentGetenv("UNSET")
    ResultValue = EnvironmentUnsetenv("UNSET")
    Print FirstPointer[0] '' EXPECT[FirstPointer]: FBL-PTR-041

    FirstPointer = EnvironmentGetenv("PUT")
    ResultValue = EnvironmentPutenv("PUT=VALUE")
    EnvironmentObserve FirstPointer '' EXPECT[FirstPointer]: FBL-PTR-041

    FirstPointer = EnvironmentGetenv("PUT_S")
    ResultValue = EnvironmentPutenvS("PUT_S", "VALUE")
    Print *FirstPointer '' EXPECT[FirstPointer]: FBL-PTR-041

    FirstPointer = EnvironmentGetenv("WPUT_S")
    ResultValue = EnvironmentWidePutenvS(WStr("WPUT_S"), WStr("VALUE"))
    Print *FirstPointer '' EXPECT[FirstPointer]: FBL-PTR-041

    FirstPointer = EnvironmentGetenv("BRANCH")
    If ConditionValue Then _
        ResultValue = EnvironmentSetenv("BRANCH", "VALUE", 1)
    Print *FirstPointer '' EXPECT[FirstPointer]: FBL-PTR-041

    FirstPointer = EnvironmentGetenv("DEAD")
    If 0 Then ResultValue = EnvironmentSetenv("DEAD", "VALUE", 1)
    Print *FirstPointer
End Sub

Private Sub CheckPreviousResults(ByVal ConditionValue As Long)
    Dim As Long ResultValue
    Dim As ZString Ptr FirstError = EnvironmentStrerror(1)
    Dim As ZString Ptr SecondError = EnvironmentStrerror(2)
    Print *FirstError '' EXPECT[FirstError]: FBL-PTR-041
    ResultValue = EnvironmentPuts(FirstError) '' EXPECT[FirstError]: FBL-PTR-041
    Print *SecondError

    Dim As ZString Ptr FirstLocale = EnvironmentSetlocale(0, "C")
    Dim As ZString Ptr SecondLocale = EnvironmentSetlocale(0, "")
    Print *FirstLocale '' EXPECT[FirstLocale]: FBL-PTR-041
    Print *SecondLocale

    Dim As Any Ptr FirstConvention = EnvironmentLocaleconv()
    Dim As Any Ptr SecondConvention = EnvironmentLocaleconv()
    Print *CPtr(Long Ptr, FirstConvention) '' EXPECT[*CPtr]: FBL-PTR-041
    Print *CPtr(Long Ptr, SecondConvention)

    Dim As ZString Ptr FirstTime = _
        EnvironmentAsctime(CPtr(Any Ptr, 1))
    Dim As ZString Ptr SecondTime = _
        EnvironmentAsctime(CPtr(Any Ptr, 2))
    Print *FirstTime '' EXPECT[FirstTime]: FBL-PTR-041
    Print *SecondTime

    '' Each ENV34-C function owns a separate previous-result generation.
    FirstError = EnvironmentStrerror(3)
    FirstLocale = EnvironmentSetlocale(0, "C")
    Print *FirstError

    '' Re-entering one static call site invalidates its prior loop result.
    Dim As ZString Ptr LoopPointer
    Dim As ZString Ptr LoopAlias
    Do
        LoopPointer = EnvironmentStrerror(4)
        If LoopAlias <> 0 Then _
            Print *LoopAlias '' EXPECT[LoopAlias]: FBL-PTR-041
        LoopAlias = LoopPointer
        If ConditionValue Then Exit Do
    Loop
End Sub

Private Sub CheckAliasesAndBarriers()
    Dim As Long ResultValue
    Dim LocalBuffer As ZString * 32
    Dim As ZString Ptr PointerValue = EnvironmentGetenv("ARITHMETIC")
    Dim As ZString Ptr OffsetPointer = PointerValue + 1
    ResultValue = EnvironmentUnsetenv("ARITHMETIC")
    Print *OffsetPointer '' EXPECT[OffsetPointer]: FBL-PTR-041
    Print *CPtr(ZString Ptr, PointerValue) '' EXPECT[CPtr]: FBL-PTR-041

    PointerValue = @LocalBuffer
    Print *PointerValue

    PointerValue = EnvironmentGetenv("INTERNAL")
    ResultValue = EnvironmentUnsetenv("INTERNAL")
    InternalObserve PointerValue
    InternalReplace PointerValue
    Print *PointerValue

    PointerValue = EnvironmentGetenv("EXTERNAL")
    ResultValue = EnvironmentUnsetenv("EXTERNAL")
    EnvironmentReplace PointerValue '' EXPECT[PointerValue]: FBL-PTR-041
    Print *PointerValue

    PointerValue = EnvironmentGetenv("CHARACTER")
    ResultValue = EnvironmentUnsetenv("CHARACTER")
    EnvironmentCharacterWrite *PointerValue '' EXPECT[*PointerValue]: FBL-PTR-041
End Sub

Private Sub CheckMacrosAndSpoofs()
    Dim As Long ResultValue
    Dim As ZString Ptr PointerValue = EnvironmentGetenv("MACRO_READ")
    ResultValue = EnvironmentUnsetenv("MACRO_READ")
    ENVIRONMENT_POINTER_READ(PointerValue) '' EXPECT[ENVIRONMENT_POINTER_READ]: FBL-PTR-041

    PointerValue = EnvironmentGetenv("MACRO_INVALIDATE")
    ResultValue = ENVIRONMENT_POINTER_INVALIDATE()
    Print *PointerValue '' EXPECT[PointerValue]: FBL-PTR-041

    PointerValue = CPtr(ZString Ptr, WrongGetenvReturn("WRONG_RETURN"))
    ResultValue = EnvironmentSetenv("WRONG_RETURN", "VALUE", 1)
    Print *PointerValue

    PointerValue = EnvironmentGetenv("WRONG_ARITY")
    ResultValue = WrongSetenvArity("WRONG_ARITY", "VALUE")
    Print *PointerValue

    PointerValue = UppercaseGetenv("UPPERCASE")
    ResultValue = EnvironmentSetenv("UPPERCASE", "VALUE", 1)
    Print *PointerValue

    PointerValue = InternalGetenv("INTERNAL_NAME")
    ResultValue = EnvironmentSetenv("INTERNAL_NAME", "VALUE", 1)
    Print *PointerValue
End Sub

CheckEnvironmentInvalidators 1
CheckPreviousResults 1
CheckAliasesAndBarriers
CheckMacrosAndSpoofs

'' end of test_environment_pointer_semantics.bas
