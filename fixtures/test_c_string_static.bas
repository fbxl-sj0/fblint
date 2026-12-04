''
'' Project: fb-linter C string semantic probes
'' ---------------------------------------------
''
'' File: test_c_string_static.bas
''
'' Purpose:
''
''     Exercise direct null, non-string and dangerous C string size checks.
''
'' Responsibilities:
''
''     * verify exact bodyless C identity and target-sized ABI selection
''     * cover zero-count exemptions and procedure addresses used as strings
''     * cover strncat anti-patterns and fixed destination capacity checks
''
'' This file intentionally does NOT contain:
''
''     * pointer-flow joins or byte-initialization analysis
''     * out-of-bounds and overlap policies
''     * source-name-only API guesses
''
#Lang "fb"

'' -------------------------------------------------------------------------
'' Bodyless C declarations
'' -------------------------------------------------------------------------

Extern "C"
    Declare Function StaticMemcpy Alias "memcpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As UInteger) As Any Ptr
    Declare Function StaticStrcpy Alias "strcpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr) As Any Ptr
    Declare Function StaticStrncpy Alias "strncpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As UInteger) As Any Ptr
    Declare Function StaticStrncat Alias "strncat" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As UInteger) As Any Ptr
    Declare Function StaticStrlcpy Alias "strlcpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As UInteger) As UInteger
    Declare Function StaticStrlcat Alias "strlcat" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As UInteger) As UInteger
    Declare Function StaticStrlen Alias "strlen" ( _
        ByVal Source As Any Ptr) As UInteger
    Declare Function StaticStrnlen Alias "strnlen" ( _
        ByVal Source As Any Ptr, ByVal MaximumBytes As UInteger) As UInteger
    Declare Function StaticStrncmp Alias "strncmp" ( _
        ByVal LeftValue As Any Ptr, ByVal RightValue As Any Ptr, _
        ByVal MaximumBytes As UInteger) As Long
    Declare Function StaticStrxfrm Alias "strxfrm" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal MaximumBytes As UInteger) As UInteger
    Declare Function StaticStrsep Alias "strsep" ( _
        ByVal StringPointer As ZString Ptr Ptr, _
        ByVal Delimiters As Any Ptr) As Any Ptr

    '' The next declarations deliberately violate exact identity or ABI.
    Declare Function WideSizeMemcpy Alias "memcpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As ULongInt) As Any Ptr
    Declare Function UpperMemcpy Alias "MEMCPY" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As UInteger) As Any Ptr
End Extern

Private Function LocalMemcpy(ByVal Destination As Any Ptr, _
    ByVal Source As Any Ptr, ByVal ByteCount As UInteger) As Any Ptr
    If ByteCount = 0 Then Return Destination
    Return Source
End Function

'' -------------------------------------------------------------------------
'' Direct null values and identity refusals
'' -------------------------------------------------------------------------

Sub DirectNullArguments()
    Dim Bytes(0 To 7) As UByte
    Dim As Any Ptr PointerResult
    Dim As UInteger SizeResult
    Dim As ZString Ptr StringPointer

    PointerResult = StaticMemcpy(0, @Bytes(0), 1)
    PointerResult = StaticMemcpy(@Bytes(0), 0, 1)
    PointerResult = StaticMemcpy(0, 0, 0)
    PointerResult = StaticStrcpy(0, @Bytes(0))
    PointerResult = StaticStrcpy(@Bytes(0), 0)
    PointerResult = StaticStrncpy(0, 0, 0)
    SizeResult = StaticStrnlen(0, 1)
    SizeResult = StaticStrnlen(0, 0)
    PointerResult = StaticStrsep(0, @Bytes(0))
    PointerResult = StaticStrsep(@StringPointer, 0)
    SizeResult = StaticStrncmp(0, @Bytes(0), 0)
    SizeResult = StaticStrncmp(@Bytes(0), 0, 0)
    SizeResult = StaticStrxfrm(0, @Bytes(0), 0)
    SizeResult = StaticStrxfrm(@Bytes(0), 0, 0)
    SizeResult = StaticStrxfrm(0, @Bytes(0), 1)

    PointerResult = WideSizeMemcpy(0, @Bytes(0), 1)
    PointerResult = UpperMemcpy(0, @Bytes(0), 1)
    PointerResult = LocalMemcpy(0, @Bytes(0), 1)
End Sub

'' -------------------------------------------------------------------------
'' Procedure addresses are not strings
'' -------------------------------------------------------------------------

Sub ProcedureAddressArguments()
    Dim As ZString * 8 DestinationText
    Dim As ZString * 8 SourceText = "abc"
    Dim As Any Ptr PointerResult
    Dim As UInteger SizeResult

    PointerResult = StaticStrcpy(@DestinationText, _
        CPtr(Any Ptr, @ProcedureAddressArguments))
    PointerResult = StaticStrcpy( _
        CPtr(Any Ptr, @ProcedureAddressArguments), @SourceText)
    SizeResult = StaticStrlen(CPtr(Any Ptr, @ProcedureAddressArguments))
    SizeResult = StaticStrnlen( _
        CPtr(Any Ptr, @ProcedureAddressArguments), 1)
    SizeResult = StaticStrnlen( _
        CPtr(Any Ptr, @ProcedureAddressArguments), 0)
    PointerResult = StaticStrncpy(@DestinationText, _
        CPtr(Any Ptr, @ProcedureAddressArguments), 0)
    SizeResult = StaticStrxfrm(@DestinationText, _
        CPtr(Any Ptr, @ProcedureAddressArguments), 0)
End Sub

'' -------------------------------------------------------------------------
'' strncat size anti-patterns
'' -------------------------------------------------------------------------

Sub StrncatSizes()
    Dim As ZString * 8 DestinationText
    Dim As ZString * 8 SourceText = "abc"
    Dim As Any Ptr PointerResult

    PointerResult = StaticStrncat(@DestinationText, @SourceText, _
        SizeOf(DestinationText))
    PointerResult = StaticStrncat(@DestinationText, @SourceText, _
        SizeOf(SourceText))
    PointerResult = StaticStrncat(@DestinationText, @SourceText, _
        SizeOf(DestinationText) - 1)
    PointerResult = StaticStrncat(@DestinationText, @SourceText, _
        SizeOf(DestinationText) - StaticStrlen(@DestinationText))
    PointerResult = StaticStrncat(@DestinationText, @SourceText, _
        SizeOf(DestinationText) - StaticStrlen(@DestinationText) - 1)
    PointerResult = StaticStrncat(@DestinationText, @SourceText, _
        SizeOf(UByte))
End Sub

'' -------------------------------------------------------------------------
'' strlcpy and strlcat destination capacity
'' -------------------------------------------------------------------------

Sub StrlCapacity()
    Dim Destination(0 To 7) As UByte
    Dim Source(0 To 7) As UByte
    Dim As UInteger SizeResult
    Dim As UInteger BadLength = 9
    Dim As UInteger MutableLength = 9

    SizeResult = StaticStrlcpy(@Destination(0), @Source(0), 8)
    SizeResult = StaticStrlcpy(@Destination(0), @Source(0), 9)
    SizeResult = StaticStrlcpy(@Destination(4), @Source(0), 4)
    SizeResult = StaticStrlcpy(@Destination(4), @Source(0), 5)
    SizeResult = StaticStrlcat(@Destination(0), @Source(0), 8)
    SizeResult = StaticStrlcat(@Destination(0), @Source(0), 9)
    SizeResult = StaticStrlcat(@Destination(4), @Source(0), 4)
    SizeResult = StaticStrlcat(@Destination(4), @Source(0), 5)
    SizeResult = StaticStrlcpy(@Destination(0), @Source(0), BadLength)
    MutableLength = 4
    SizeResult = StaticStrlcpy(@Destination(0), @Source(0), MutableLength)
End Sub

'' end of test_c_string_static.bas
