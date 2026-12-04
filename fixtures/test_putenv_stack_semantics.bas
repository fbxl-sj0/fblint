''
'' Project: fb-linter regression fixtures
'' --------------------------------------
''
'' File: test_putenv_stack_semantics.bas
''
'' Purpose:
''
''     Exercise retained putenv arguments whose storage lifetime is known from
''     compiler facts and control flow.
''
'' Responsibilities:
''
''     * distinguish automatic, static, shared, external and heap storage
''     * cover fields, subarrays, pointer arithmetic and local pointer aliases
''     * verify direct and transitive helper summaries by formal position
''     * reject declarations that only resemble the C putenv contract
''
'' This file intentionally does NOT contain:
''
''     * executable C stubs or a linkable test program
''     * general pointer-escape expectations unrelated to putenv
''     * platform-specific assumptions about a C main entry point
''
#Lang "fb"

Type PutenvStackRecord
    TextValue As ZString * 64
    Bytes(0 To 63) As UByte
End Type

Extern "C"
    Declare Function PutenvStackExact Alias "putenv" ( _
        ByVal ValueText As ZString Ptr) As Long
    Declare Function PutenvStackByRef Alias "putenv" ( _
        ByRef ValueText As ZString) As Long
    Declare Function PutenvStackWrongAlias Alias "PUTENV" ( _
        ByVal ValueText As ZString Ptr) As Long
    Declare Function PutenvStackWrongArity Alias "putenv" ( _
        ByVal ValueText As ZString Ptr, ByVal Flags As Long) As Long
    Declare Function PutenvStackWrongResult Alias "putenv" ( _
        ByVal ValueText As ZString Ptr) As ZString Ptr
    Declare Function PutenvStackWrongFormal Alias "putenv" ( _
        ByVal ValueText As Any Ptr) As Long
    Declare Sub PutenvStackExternalObserve Alias "fblint_observe_pointer" ( _
        ByVal ValueText As ZString Ptr)
    Declare Sub PutenvStackExternalReplace Alias "fblint_replace_pointer" ( _
        ByRef ValueText As ZString Ptr)
End Extern

Extern PutenvStackExternalText As ZString * 64
Dim Shared PutenvStackSharedText As ZString * 64
Dim Shared PutenvStackSharedRecord As PutenvStackRecord
Dim Shared PutenvStackSharedString As String

#Define PUTENV_STACK_MACRO(ValueText) PutenvStackExact(ValueText)

Private Function PutenvStackUnknown() As ZString Ptr
    Return 0
End Function

Private Function PutenvStackInternal(ByVal ValueText As ZString Ptr) As Long
    Return IIf(ValueText = 0, 0, 1)
End Function

Private Sub PutenvStackObserve(ByVal ValueText As ZString Ptr)
    If ValueText = CPtr(ZString Ptr, -1) Then Print "unreachable observation"
End Sub

Private Sub PutenvStackRetain(ByVal ValueText As ZString Ptr)
    PutenvStackExact ValueText
End Sub

Private Sub PutenvStackRetainMiddle(ByVal ValueText As ZString Ptr)
    PutenvStackRetain ValueText
End Sub

Private Sub PutenvStackRetainOuter(ByVal ValueText As ZString Ptr)
    PutenvStackRetainMiddle ValueText
End Sub

Private Sub PutenvStackRetainSecond(ByVal IgnoredText As ZString Ptr, _
    ByVal RetainedText As ZString Ptr)
    PutenvStackObserve IgnoredText
    PutenvStackExact RetainedText
End Sub

Private Sub CheckPutenvStackDirect(ByVal ConditionValue As Long)
    Dim LocalText As ZString * 64
    Dim LocalBytes(0 To 63) As UByte
    Dim LocalRecord As PutenvStackRecord
    Dim LocalString As String = "NAME=value"
    Static StaticText As ZString * 64
    Static StaticString As String
    Dim As ZString Ptr HeapText = CPtr(ZString Ptr, Callocate(64))
    Dim As ZString Ptr AliasValue

    PutenvStackExact @LocalText '' EXPECT[@LocalText]: FBL-PTR-043
    PutenvStackExact CPtr(ZString Ptr, @LocalBytes(0)) '' EXPECT[CPtr]: FBL-PTR-043
    PutenvStackExact @LocalRecord.TextValue '' EXPECT[@LocalRecord]: FBL-PTR-043
    PutenvStackExact CPtr(ZString Ptr, @LocalRecord.Bytes(4)) '' EXPECT[CPtr]: FBL-PTR-043
    PutenvStackExact CPtr(ZString Ptr, CPtr(UByte Ptr, @LocalText) + 1) '' EXPECT[CPtr(ZString Ptr,]: FBL-PTR-043
    PutenvStackExact StrPtr(LocalString) '' EXPECT[StrPtr]: FBL-PTR-043
    PutenvStackByRef "NAME=" & Str(ConditionValue) '' EXPECT["NAME="]: FBL-PTR-043

    AliasValue = @LocalText
    PutenvStackExact AliasValue '' EXPECT[AliasValue]: FBL-PTR-043
    PutenvStackObserve AliasValue
    PutenvStackExact AliasValue '' EXPECT[AliasValue]: FBL-PTR-043
    PutenvStackExternalObserve AliasValue
    PutenvStackExact AliasValue '' EXPECT[AliasValue]: FBL-PTR-043

    If ConditionValue Then
        AliasValue = @LocalText
    Else
        AliasValue = CPtr(ZString Ptr, @LocalBytes(0))
    End If
    PutenvStackExact AliasValue '' EXPECT[AliasValue]: FBL-PTR-043

    AliasValue = IIf(ConditionValue, @LocalText, _
        CPtr(ZString Ptr, @LocalBytes(0)))
    PutenvStackExact AliasValue '' EXPECT[AliasValue]: FBL-PTR-043

    AliasValue = @LocalText
    PutenvStackExternalReplace AliasValue
    PutenvStackExact AliasValue

    AliasValue = @LocalText
    If ConditionValue Then AliasValue = @StaticText
    PutenvStackExact AliasValue

    PutenvStackExact @StaticText
    PutenvStackExact StrPtr(StaticString)
    PutenvStackExact @PutenvStackSharedText
    PutenvStackExact @PutenvStackSharedRecord.TextValue
    PutenvStackExact StrPtr(PutenvStackSharedString)
    PutenvStackExact @PutenvStackExternalText
    PutenvStackExact HeapText
    PutenvStackExact StrPtr("NAME=value")
    PutenvStackExact PutenvStackUnknown()
    PutenvStackExact 0

    PutenvStackWrongAlias @LocalText
    PutenvStackWrongArity @LocalText, 0
    PutenvStackWrongResult @LocalText
    PutenvStackWrongFormal @LocalText
    PutenvStackInternal @LocalText

    Deallocate HeapText
End Sub

Private Sub CheckPutenvStackHelpers()
    Dim FirstText As ZString * 64
    Dim SecondText As ZString * 64

    PutenvStackRetain @FirstText '' EXPECT[@FirstText]: FBL-PTR-043
    PutenvStackRetainOuter @FirstText '' EXPECT[@FirstText]: FBL-PTR-043
    PutenvStackRetainSecond @FirstText, @SecondText '' EXPECT[@SecondText]: FBL-PTR-043
End Sub

Private Sub CheckPutenvStackMacro()
    Dim MacroText As ZString * 64
    PUTENV_STACK_MACRO(@MacroText) '' EXPECT[PUTENV_STACK_MACRO]: FBL-PTR-043
End Sub

Private Sub CheckPutenvStackReset()
    Dim ResetText As ZString * 64
    PutenvStackExact @ResetText '' EXPECT[@ResetText]: FBL-PTR-043
    PutenvStackExact StrPtr("RESET=value")
    PutenvStackExact @ResetText '' EXPECT[@ResetText]: FBL-PTR-043
End Sub

'' Module-scope variables have process lifetime in FreeBASIC. Unlike Clang's C
'' checker, this rule therefore has no special exception for a procedure named
'' main; it relies on the compiler's storage classification instead.
Dim PutenvStackModuleText As ZString * 64
PutenvStackExact @PutenvStackModuleText

CheckPutenvStackDirect 1
CheckPutenvStackHelpers
CheckPutenvStackMacro
CheckPutenvStackReset

'' end of test_putenv_stack_semantics.bas
