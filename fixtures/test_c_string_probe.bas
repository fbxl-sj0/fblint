'' Project: fb-linter C string semantic probes
'' File: test_c_string_probe.bas
'' Purpose: Measure compiler facts needed by the LLVM CString adaptations.
'' Responsibilities: C identities, fixed storage, byte writes and pointer origins.
'' This file intentionally does NOT contain: expected linter diagnostics or runtime code.
#Lang "fb"

'' -------------------------------------------------------------------------
'' Bodyless C declarations
'' -------------------------------------------------------------------------

Extern "C"
    Declare Function ProbeMemcpy Alias "memcpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As UInteger) As Any Ptr
    Declare Function ProbeStrcpy Alias "strcpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr) As Any Ptr
    Declare Function ProbeStrncat Alias "strncat" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As UInteger) As Any Ptr
    Declare Function ProbeStrlcpy Alias "strlcpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As UInteger) As UInteger
    Declare Function ProbeStrlen Alias "strlen" ( _
        ByVal Source As Any Ptr) As UInteger
End Extern

'' -------------------------------------------------------------------------
'' Storage and transfer observations
'' -------------------------------------------------------------------------

Sub CStringProbe(ByVal InitializeTail As Integer)
    Dim DestinationBytes(0 To 7) As UByte
    Dim SourceBytes(0 To 7) As UByte = Any
    Dim CompleteBytes(0 To 7) As UByte = {65, 66, 0, 0, 0, 0, 0, 0}
    Dim As ZString * 8 DestinationText
    Dim As ZString * 8 SourceText = "abc"

    SourceBytes(0) = 65
    If InitializeTail Then SourceBytes(1) = 0

    Dim As UByte Ptr SourceAlias = @SourceBytes(0)
    Dim As Any Ptr PointerResult
    Dim As UInteger LengthResult

    PointerResult = ProbeMemcpy(@DestinationBytes(0), SourceAlias, 2)
    PointerResult = ProbeMemcpy(@DestinationBytes(0), @CompleteBytes(0), 3)
    PointerResult = ProbeMemcpy(0, @CompleteBytes(0), 1)
    PointerResult = ProbeMemcpy(0, 0, 0)

    PointerResult = ProbeStrcpy(@DestinationText, @SourceText)
    PointerResult = ProbeStrcpy(0, @SourceText)
    PointerResult = ProbeStrcpy(@DestinationText, _
        CPtr(Any Ptr, @CStringProbe))
    PointerResult = ProbeStrncat(@DestinationText, @SourceText, _
        SizeOf(DestinationText) - 1)
    PointerResult = ProbeStrncat(@DestinationText, @SourceText, _
        SizeOf(DestinationText))
    PointerResult = ProbeStrncat(@DestinationText, @SourceText, _
        SizeOf(DestinationText) - ProbeStrlen(@DestinationText))
    PointerResult = ProbeStrncat(@DestinationText, @SourceText, _
        SizeOf(DestinationText) - ProbeStrlen(@DestinationText) - 1)
    PointerResult = ProbeStrncat(0, @SourceText, 1)
    LengthResult = ProbeStrlcpy(@DestinationText, @SourceText, _
        SizeOf(DestinationText) + 1)
    LengthResult = ProbeStrlcpy(0, @SourceText, 1)
    LengthResult = ProbeStrlen(CPtr(Any Ptr, @CStringProbe))
End Sub

'' end of test_c_string_probe.bas
