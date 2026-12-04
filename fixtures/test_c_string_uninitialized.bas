''
'' Project: fb-linter C string semantic probes
'' ---------------------------------------------
''
'' File: test_c_string_uninitialized.bas
''
'' Purpose:
''
''     Exercise byte-precise uninitialized reads by raw C memory APIs.
''
'' Responsibilities:
''
''     * verify exact first-missing-byte diagnostics and subarray offsets
''     * verify branch intersection and writes performed by memory APIs
''     * verify legacy BSD memory argument order and conservative escapes
''
'' This file intentionally does NOT contain:
''
''     * out-of-bounds or overlapping-memory expectations
''     * dynamic arrays or heap-storage lifetime checks
''     * source-name-only API selection
''
#Lang "fb"

'' -------------------------------------------------------------------------
'' Bodyless C declarations
'' -------------------------------------------------------------------------

Extern "C"
    Declare Function ByteMemcpy Alias "memcpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As UInteger) As Any Ptr
    Declare Function ByteMemmove Alias "memmove" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ByteCount As UInteger) As Any Ptr
    Declare Function ByteMemcmp Alias "memcmp" ( _
        ByVal LeftValue As Any Ptr, ByVal RightValue As Any Ptr, _
        ByVal ByteCount As UInteger) As Long
    Declare Function ByteMemset Alias "memset" ( _
        ByVal Destination As Any Ptr, ByVal ByteValue As Long, _
        ByVal ByteCount As UInteger) As Any Ptr
    Declare Function WideMemcpy Alias "wmemcpy" ( _
        ByVal Destination As Any Ptr, ByVal Source As Any Ptr, _
        ByVal ElementCount As UInteger) As Any Ptr
    Declare Sub ByteBcopy Alias "bcopy" ( _
        ByVal Source As Any Ptr, ByVal Destination As Any Ptr, _
        ByVal ByteCount As UInteger)
    Declare Function ByteBcmp Alias "bcmp" ( _
        ByVal LeftValue As Any Ptr, ByVal RightValue As Any Ptr, _
        ByVal ByteCount As UInteger) As Long
    Declare Sub ByteBzero Alias "bzero" ( _
        ByVal Destination As Any Ptr, ByVal ByteCount As UInteger)
    Declare Sub OpaqueConsume Alias "opaque_consume" ( _
        ByVal Value As Any Ptr)
End Extern

'' -------------------------------------------------------------------------
'' Direct and indexed byte ranges
'' -------------------------------------------------------------------------

Sub FirstByteMissing()
    Dim Destination(0 To 7) As UByte
    Dim Source(0 To 7) As UByte = Any
    Dim As Any Ptr ResultPointer
    ResultPointer = ByteMemcpy(@Destination(0), @Source(0), 1)
End Sub

Sub PartiallyInitialized()
    Dim Destination(0 To 7) As UByte
    Dim Source(0 To 7) As UByte = Any
    Dim As Any Ptr ResultPointer
    Source(0) = 65
    ResultPointer = ByteMemcpy(@Destination(0), @Source(0), 1)
    ResultPointer = ByteMemcpy(@Destination(0), @Source(0), 2)
End Sub

Sub OffsetRange()
    Dim Destination(0 To 7) As UByte
    Dim Source(0 To 7) As UByte = Any
    Dim As Any Ptr ResultPointer
    Source(5) = 65
    ResultPointer = ByteMemcpy(@Destination(0), @Source(5), 2)
End Sub

Sub MultiDimensionalRange()
    Dim Destination(0 To 7) As UByte
    Dim Source(0 To 1, 0 To 2) As UByte = Any
    Dim As Any Ptr ResultPointer
    Source(1, 1) = 65
    ResultPointer = ByteMemcpy(@Destination(0), @Source(1, 1), 1)
    ResultPointer = ByteMemcpy(@Destination(0), @Source(1, 1), 2)
End Sub

Sub NonByteElements()
    Dim Destination(0 To 3) As Long
    Dim Source(0 To 3) As Long = Any
    Dim As Any Ptr ResultPointer
    Source(0) = 65
    ResultPointer = ByteMemcpy(@Destination(0), @Source(0), _
        2 * SizeOf(Long))
End Sub

Sub TargetWideElements()
#Ifdef __FB_WIN32__
    Dim Destination(0 To 3) As UShort
    Dim Source(0 To 3) As UShort = Any
#Else
    Dim Destination(0 To 3) As ULong
    Dim Source(0 To 3) As ULong = Any
#EndIf
    Dim As Any Ptr ResultPointer
    Source(0) = 65
    ResultPointer = WideMemcpy(@Destination(0), @Source(0), 2)
End Sub

'' -------------------------------------------------------------------------
'' Control-flow intersection
'' -------------------------------------------------------------------------

Sub OneBranchWrites(ByVal WriteByte As Integer)
    Dim Destination(0 To 7) As UByte
    Dim Source(0 To 7) As UByte = Any
    Dim As Any Ptr ResultPointer
    If WriteByte Then Source(0) = 65
    ResultPointer = ByteMemcpy(@Destination(0), @Source(0), 1)
End Sub

Sub BothBranchesWrite(ByVal FirstValue As Integer)
    Dim Destination(0 To 7) As UByte
    Dim Source(0 To 7) As UByte = Any
    Dim As Any Ptr ResultPointer
    If FirstValue Then
        Source(0) = 65
    Else
        Source(0) = 66
    End If
    ResultPointer = ByteMemcpy(@Destination(0), @Source(0), 1)
End Sub

'' -------------------------------------------------------------------------
'' Memory API reads and writes
'' -------------------------------------------------------------------------

Sub CopyThenRead()
    Dim Destination(0 To 7) As UByte = Any
    Dim Complete(0 To 7) As UByte = {1, 2, 3, 4, 5, 6, 7, 8}
    Dim As Any Ptr ResultPointer
    Dim As Long CompareResult
    ResultPointer = ByteMemcpy(@Destination(0), @Complete(0), 4)
    CompareResult = ByteMemcmp(@Destination(0), @Complete(0), 4)
End Sub

Sub ClearThenRead()
    Dim Destination(0 To 7) As UByte = Any
    Dim Complete(0 To 7) As UByte = {0, 0, 0, 0, 0, 0, 0, 0}
    Dim As Any Ptr ResultPointer
    Dim As Long CompareResult
    ResultPointer = ByteMemset(@Destination(0), 0, 4)
    CompareResult = ByteMemcmp(@Destination(0), @Complete(0), 4)
End Sub

Sub LegacyClearThenRead()
    Dim Destination(0 To 7) As UByte = Any
    Dim Complete(0 To 7) As UByte = {0, 0, 0, 0, 0, 0, 0, 0}
    Dim As Long CompareResult
    ByteBzero(@Destination(0), 4)
    CompareResult = ByteBcmp(@Destination(0), @Complete(0), 4)
End Sub

Sub MoveReadsSource()
    Dim Destination(0 To 7) As UByte
    Dim Source(0 To 7) As UByte = Any
    Dim As Any Ptr ResultPointer
    Source(0) = 65
    ResultPointer = ByteMemmove(@Destination(0), @Source(0), 2)
End Sub

Sub CompareReadsBothArguments()
    Dim LeftValue(0 To 7) As UByte = Any
    Dim RightValue(0 To 7) As UByte = Any
    Dim As Long CompareResult
    LeftValue(0) = 1
    RightValue(0) = 1
    RightValue(1) = 2
    CompareResult = ByteMemcmp(@LeftValue(0), @RightValue(0), 2)
End Sub

Sub LegacyCompareReadsBothArguments()
    Dim LeftValue(0 To 7) As UByte = Any
    Dim RightValue(0 To 7) As UByte = Any
    Dim As Long CompareResult
    LeftValue(0) = 1
    RightValue(0) = 1
    RightValue(1) = 2
    CompareResult = ByteBcmp(@LeftValue(0), @RightValue(0), 2)
End Sub

Sub LegacyCopyReadsSource()
    Dim Destination(0 To 7) As UByte = Any
    Dim Source(0 To 7) As UByte = Any
    Source(0) = 1
    ByteBcopy(@Source(0), @Destination(0), 2)
End Sub

'' -------------------------------------------------------------------------
'' Exemptions and conservative refusal
'' -------------------------------------------------------------------------

Sub ZeroCountDoesNotRead()
    Dim Destination(0 To 7) As UByte
    Dim Source(0 To 7) As UByte = Any
    Dim As Any Ptr ResultPointer
    ResultPointer = ByteMemcpy(@Destination(0), @Source(0), 0)
End Sub

Sub OpaqueEscapeIsNotGuessed()
    Dim Destination(0 To 7) As UByte
    Dim Source(0 To 7) As UByte = Any
    Dim As Any Ptr ResultPointer
    OpaqueConsume(@Source(0))
    ResultPointer = ByteMemcpy(@Destination(0), @Source(0), 1)
End Sub

'' end of test_c_string_uninitialized.bas
