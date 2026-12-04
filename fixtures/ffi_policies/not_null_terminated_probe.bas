''
'' Project: fb-linter not-null-terminated-result qualification
'' ------------------------------------------------------------
''
'' File: not_null_terminated_probe.bas
''
'' Purpose:
''
''     Provide compiler-owned calls and expressions for the FreeBASIC
''     adaptation of clang-tidy bugprone-not-null-terminated-result.
''
'' Responsibilities:
''
''     * expose exact narrow and wide C library identities
''     * exercise direct length calls and plus-one controls
''     * retain destination, source and comparison identity controls
''
'' This file intentionally does NOT contain:
''
''     * runtime execution
''     * platform library dependencies
''     * source-spelling-only linter expectations
''
#Lang "fb"

'' -------------------------------------------------------------------------
'' Exact bodyless C declarations
'' -------------------------------------------------------------------------

Extern "C"
    Declare Function NntMemcpy Alias "memcpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Const Any Ptr, _
        ByVal Count As UInteger) As Any Ptr
    Declare Function NntMemcpyS Alias "memcpy_s" ( _
        ByVal Destination As Any Ptr, ByVal DestinationCount As UInteger, _
        ByVal Source As Const Any Ptr, ByVal Count As UInteger) As Long
    Declare Function NntMemmove Alias "memmove" ( _
        ByVal Destination As Any Ptr, ByVal Source As Const Any Ptr, _
        ByVal Count As UInteger) As Any Ptr
    Declare Function NntMemmoveS Alias "memmove_s" ( _
        ByVal Destination As Any Ptr, ByVal DestinationCount As UInteger, _
        ByVal Source As Const Any Ptr, ByVal Count As UInteger) As Long
    Declare Function NntMemchr Alias "memchr" ( _
        ByVal Source As Const Any Ptr, ByVal Character As Long, _
        ByVal Count As UInteger) As Any Ptr
    Declare Function NntStrlen Alias "strlen" ( _
        ByVal Source As Const ZString Ptr) As UInteger
    Declare Function NntStrncmp Alias "strncmp" ( _
        ByVal LeftValue As Const ZString Ptr, _
        ByVal RightValue As Const ZString Ptr, _
        ByVal Count As UInteger) As Long
    Declare Function NntStrxfrm Alias "strxfrm" ( _
        ByVal Destination As ZString Ptr, ByVal Source As Const ZString Ptr, _
        ByVal Count As UInteger) As UInteger
    Declare Function NntStrerror Alias "strerror" ( _
        ByVal ErrorNumber As Long) As ZString Ptr
    Declare Function NntStrerrorS Alias "strerror_s" ( _
        ByVal Destination As ZString Ptr, ByVal Count As UInteger, _
        ByVal ErrorNumber As Long) As Long

    Declare Function NntWmemcpy Alias "wmemcpy" ( _
        ByVal Destination As WString Ptr, ByVal Source As Const WString Ptr, _
        ByVal Count As UInteger) As WString Ptr
    Declare Function NntWmemcpyS Alias "wmemcpy_s" ( _
        ByVal Destination As WString Ptr, ByVal DestinationCount As UInteger, _
        ByVal Source As Const WString Ptr, ByVal Count As UInteger) As Long
    Declare Function NntWmemmove Alias "wmemmove" ( _
        ByVal Destination As WString Ptr, ByVal Source As Const WString Ptr, _
        ByVal Count As UInteger) As WString Ptr
    Declare Function NntWmemmoveS Alias "wmemmove_s" ( _
        ByVal Destination As WString Ptr, ByVal DestinationCount As UInteger, _
        ByVal Source As Const WString Ptr, ByVal Count As UInteger) As Long
    Declare Function NntWcslen Alias "wcslen" ( _
        ByVal Source As Const WString Ptr) As UInteger
    Declare Function NntWcsncmp Alias "wcsncmp" ( _
        ByVal LeftValue As Const WString Ptr, _
        ByVal RightValue As Const WString Ptr, _
        ByVal Count As UInteger) As Long
    Declare Function NntWcsxfrm Alias "wcsxfrm" ( _
        ByVal Destination As WString Ptr, ByVal Source As Const WString Ptr, _
        ByVal Count As UInteger) As UInteger

    Declare Function OtherMemcpy Alias "application_memcpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Const Any Ptr, _
        ByVal Count As UInteger) As Any Ptr
End Extern

Private Function LocalMemcpy(ByVal Destination As Any Ptr, _
    ByVal Source As Const Any Ptr, ByVal Count As UInteger) As Any Ptr
    If Count = 0 Then Return Destination
    Return CPtr(Any Ptr, Source)
End Function

'' -------------------------------------------------------------------------
'' Narrow C string cases
'' -------------------------------------------------------------------------

Sub NarrowCases()
    Dim Destination(0 To 15) As UByte = Any
    Dim As ZString * 16 SourceText = "abc"
    Dim As ZString * 16 OtherText = "abd"
    Dim As Any Ptr PointerResult
    Dim As Long StatusResult
    Dim As UInteger SizeResult

    PointerResult = NntMemcpy(@Destination(0), @SourceText, _
        NntStrlen(@SourceText))
    PointerResult = NntMemmove(@Destination(0), @SourceText, _
        NntStrlen(@SourceText))
    StatusResult = NntMemcpyS(@Destination(0), SizeOf(Destination), _
        @SourceText, NntStrlen(@SourceText))
    StatusResult = NntMemmoveS(@Destination(0), SizeOf(Destination), _
        @SourceText, NntStrlen(@SourceText))
    PointerResult = NntMemchr(@SourceText, 0, NntStrlen(@SourceText))
    SizeResult = NntStrxfrm(CPtr(ZString Ptr, @Destination(0)), _
        @SourceText, NntStrlen(@SourceText))
    StatusResult = NntStrerrorS(CPtr(ZString Ptr, @Destination(0)), _
        NntStrlen(NntStrerror(1)), 1)
    StatusResult = NntStrncmp(@SourceText, @OtherText, _
        NntStrlen(@SourceText) + 1)

    PointerResult = NntMemcpy(@Destination(0), @SourceText, _
        NntStrlen(@SourceText) + 1)
    StatusResult = NntMemcpyS(@Destination(0), SizeOf(Destination), _
        @SourceText, NntStrlen(@SourceText) + 1)
    PointerResult = NntMemmove(@Destination(0), @SourceText, _
        NntStrlen(@SourceText) - 1)
    StatusResult = NntMemmoveS(@Destination(0), SizeOf(Destination), _
        @SourceText, NntStrlen(@SourceText) - 1)
    PointerResult = NntMemchr(@SourceText, Asc("b"), _
        NntStrlen(@SourceText))
    PointerResult = NntMemchr(@SourceText, 0, _
        NntStrlen(@SourceText) + 1)
    StatusResult = NntStrncmp(@SourceText, @OtherText, _
        NntStrlen(@SourceText))
    PointerResult = NntMemcpy(@Destination(0), @SourceText, 2)
    PointerResult = NntMemcpy(@Destination(0), @Destination(0), _
        NntStrlen(CPtr(ZString Ptr, @Destination(0))))
    PointerResult = OtherMemcpy(@Destination(0), @SourceText, _
        NntStrlen(@SourceText))
    PointerResult = LocalMemcpy(@Destination(0), @SourceText, _
        NntStrlen(@SourceText))
End Sub

'' -------------------------------------------------------------------------
'' Wide C string cases
'' -------------------------------------------------------------------------

Sub WideCases()
    Dim As WString * 16 DestinationText = Any
    Dim As WString * 16 SourceText = WStr("abc")
    Dim As WString * 16 OtherText = WStr("abd")
    Dim As WString Ptr PointerResult
    Dim As Long StatusResult
    Dim As UInteger SizeResult

    PointerResult = NntWmemcpy(@DestinationText, @SourceText, _
        NntWcslen(@SourceText))
    PointerResult = NntWmemmove(@DestinationText, @SourceText, _
        NntWcslen(@SourceText))
    StatusResult = NntWmemcpyS(@DestinationText, 16, @SourceText, _
        NntWcslen(@SourceText))
    StatusResult = NntWmemmoveS(@DestinationText, 16, @SourceText, _
        NntWcslen(@SourceText))
    SizeResult = NntWcsxfrm(@DestinationText, @SourceText, _
        NntWcslen(@SourceText))
    StatusResult = NntWcsncmp(@SourceText, @OtherText, _
        NntWcslen(@SourceText) + 1)

    PointerResult = NntWmemcpy(@DestinationText, @SourceText, _
        NntWcslen(@SourceText) + 1)
    StatusResult = NntWmemcpyS(@DestinationText, 16, @SourceText, _
        NntWcslen(@SourceText) + 1)
    StatusResult = NntWmemmoveS(@DestinationText, 16, @SourceText, _
        NntWcslen(@SourceText) - 1)
    StatusResult = NntWcsncmp(@SourceText, @OtherText, _
        NntWcslen(@SourceText))
End Sub

'' end of not_null_terminated_probe.bas
