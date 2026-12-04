''
'' Project: fb-linter C string semantic probes
'' ---------------------------------------------
''
'' File: test_c_string_macros.bas
''
'' Purpose:
''
''     Verify that generated C string calls retain invocation provenance.
''
'' Responsibilities:
''
''     * exercise null, bad-size, non-string and byte-read macro expansions
''     * keep reporting anchored to verified physical invocation ranges
''
'' This file intentionally does NOT contain:
''
''     * macro text parsing by the linter
''     * generated-source rewrites
''     * runtime assertions
''
#Lang "fb"

Extern "C"
    Declare Function MacroMemcpy Alias "memcpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As UInteger) As Any Ptr
    Declare Function MacroStrcpy Alias "strcpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr) As Any Ptr
    Declare Function MacroStrncat Alias "strncat" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As UInteger) As Any Ptr
End Extern

#Define COPY_BYTES(DestinationValue, SourceValue, CountValue) _
    MacroMemcpy(DestinationValue, SourceValue, CountValue)
#Define COPY_TEXT(DestinationValue, SourceValue) _
    MacroStrcpy(DestinationValue, SourceValue)
#Define APPEND_WITH_CAPACITY(DestinationValue, SourceValue) _
    MacroStrncat(DestinationValue, SourceValue, SizeOf(DestinationValue))

Sub MacroCStringCalls()
    Dim DestinationBytes(0 To 7) As UByte
    Dim SourceBytes(0 To 7) As UByte = Any
    Dim As ZString * 8 DestinationText
    Dim As ZString * 8 SourceText = "abc"
    Dim As Any Ptr ResultPointer

    ResultPointer = COPY_BYTES(0, @SourceBytes(0), 1)
    ResultPointer = COPY_BYTES(@DestinationBytes(0), @SourceBytes(0), 1)
    ResultPointer = COPY_TEXT(@DestinationText, _
        CPtr(Any Ptr, @MacroCStringCalls))
    ResultPointer = APPEND_WITH_CAPACITY(@DestinationText, @SourceText)
End Sub

'' end of test_c_string_macros.bas
