''
'' Project: fb-linter regression fixtures
'' --------------------------------------
''
'' File: test_c_stream_semantics.bas
''
'' Purpose:
''
''     Exercise compiler-bound C FILE stream state analysis.
''
'' Responsibilities:
''
''     * cover acquisition, aliases, closure, errors, EOF and positioning
''     * cover the supported ISO C and POSIX stream operation signatures
''     * keep dangerous paths dormant if this compile-only fixture is run
''
'' This file intentionally does NOT contain:
''
''     * BASIC file-number I/O
''     * assertions that depend on actually opening a host file
''     * intentional execution of invalid C stream operations
''
#Lang "fb"
#Include Once "crt/stdio.bi"

'' These POSIX declarations are absent from the portable FreeBASIC header.
'' Exact C aliases let the semantic model distinguish them from BASIC
'' lookalikes. The regression runner performs frontend-only compilation.
Extern "C"
    Declare Function fdopen Alias "fdopen" (ByVal Descriptor As Long, _
        ByVal ModeText As Const ZString Ptr) As FILE Ptr
    Declare Function fopen64 Alias "fopen64" (ByVal PathText As Const ZString Ptr, _
        ByVal ModeText As Const ZString Ptr) As FILE Ptr
    Declare Function freopen64 Alias "freopen64" ( _
        ByVal PathText As Const ZString Ptr, _
        ByVal ModeText As Const ZString Ptr, _
        ByVal StreamValue As FILE Ptr) As FILE Ptr
    Declare Function fseeko Alias "fseeko" (ByVal StreamValue As FILE Ptr, _
        ByVal OffsetValue As LongInt, ByVal OriginValue As Long) As Long
    Declare Function ftello Alias "ftello" ( _
        ByVal StreamValue As FILE Ptr) As LongInt
    Declare Function fileno Alias "fileno" ( _
        ByVal StreamValue As FILE Ptr) As Long
    Declare Function getdelim Alias "getdelim" ( _
        ByVal BufferValue As ZString Ptr Ptr, _
        ByVal BufferSize As size_t Ptr, _
        ByVal Delimiter As Long, _
        ByVal StreamValue As FILE Ptr) As LongInt
    Declare Function getline Alias "getline" ( _
        ByVal BufferValue As ZString Ptr Ptr, _
        ByVal BufferSize As size_t Ptr, _
        ByVal StreamValue As FILE Ptr) As LongInt
End Extern

Declare Sub RetainStream(ByVal StreamValue As Any Ptr)
Declare Sub RetainStreamAddress(ByVal StreamAddress As Any Ptr)

'' -------------------------------------------------------------------------
'' Acquisition and ownership
'' -------------------------------------------------------------------------

Private Sub BalancedOpen()
    Dim StreamValue As FILE Ptr = fopen("balanced.txt", "r")
    If StreamValue = 0 Then Exit Sub
    fclose(StreamValue)
End Sub

Private Sub LeakedOpen()
    Dim StreamValue As FILE Ptr = fopen("leaked.txt", "r") '' EXPECT: leak
    If StreamValue = 0 Then Exit Sub
    Dim CharacterValue As Long = fgetc(StreamValue)
End Sub

Private Sub DiscardedOpen()
    fopen("discarded.txt", "r") '' EXPECT: leak
End Sub

Private Sub ConditionalLeak(ByVal LeaveOpen As Long)
    Dim StreamValue As FILE Ptr = tmpfile() '' EXPECT: leak
    If StreamValue = 0 Then Exit Sub
    If LeaveOpen <> 0 Then Exit Sub
    fclose(StreamValue)
End Sub

Private Sub OverwrittenOpen()
    Dim StreamValue As FILE Ptr = fopen("first.txt", "r") '' EXPECT: leak
    If StreamValue = 0 Then Exit Sub
    StreamValue = tmpfile()
    If StreamValue = 0 Then Exit Sub
    fclose(StreamValue)
End Sub

Private Sub LastAliasLost()
    Dim StreamValue As FILE Ptr = tmpfile() '' EXPECT: leak
    If StreamValue = 0 Then Exit Sub
    StreamValue = 0
End Sub

Private Sub AliasClosesResource()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim AliasValue As FILE Ptr = StreamValue
    StreamValue = 0
    fclose(AliasValue)
End Sub

Private Function ReturnedStream() As FILE Ptr
    Dim StreamValue As FILE Ptr = tmpfile()
    Return StreamValue
End Function

Private Sub EscapedStream()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    RetainStream(CPtr(Any Ptr, StreamValue))
End Sub

Private Sub EscapedStreamAddress()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    RetainStreamAddress(CPtr(Any Ptr, @StreamValue))
End Sub

Private Sub ConditionalEscape(ByVal KeepValue As Long)
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    RetainStream(IIf(KeepValue <> 0, CPtr(Any Ptr, StreamValue), _
        CPtr(Any Ptr, 0)))
End Sub

'' -------------------------------------------------------------------------
'' Null, closure and reopen state
'' -------------------------------------------------------------------------

Private Sub DirectNullUse()
    Dim CharacterValue As Long = fgetc(CPtr(FILE Ptr, 0)) '' EXPECT: null
End Sub

Private Sub FailedOpenUse()
    Dim StreamValue As FILE Ptr = fopen("missing.txt", "r")
    If StreamValue = 0 Then
        Dim CharacterValue As Long = fgetc(StreamValue) '' EXPECT: null
        Exit Sub
    End If
    fclose(StreamValue)
End Sub

Private Sub ReversedOpenGuard()
    Dim StreamValue As FILE Ptr = fopen("guarded.txt", "r")
    If 0 = StreamValue Then Exit Sub
    fclose(StreamValue)
End Sub

Private Sub PositiveOpenGuard()
    Dim StreamValue As FILE Ptr = fopen("guarded.txt", "r")
    If 0 <> StreamValue Then
        fclose(StreamValue)
    End If
End Sub

Private Sub DoubleClose()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    fclose(StreamValue)
    fclose(StreamValue) '' EXPECT: closed
End Sub

Private Sub AliasUseAfterClose()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim AliasValue As FILE Ptr = StreamValue
    fclose(StreamValue)
    Dim CharacterValue As Long = fgetc(AliasValue) '' EXPECT: closed
End Sub

Private Sub FailedReopenUse()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ReopenedValue As FILE Ptr = _
        freopen("replacement.txt", "r", StreamValue)
    If ReopenedValue = 0 Then
        Dim CharacterValue As Long = fgetc(StreamValue) '' EXPECT: reopen
        Exit Sub
    End If
    fclose(ReopenedValue)
End Sub

Private Sub Reopen64Control()
    Dim StreamValue As FILE Ptr = fopen64("large.txt", "r")
    If StreamValue = 0 Then Exit Sub
    Dim ReopenedValue As FILE Ptr = _
        freopen64("large2.txt", "r", StreamValue)
    If ReopenedValue = 0 Then Exit Sub
    fclose(ReopenedValue)
End Sub

Private Sub ReopenAfterClose()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    fclose(StreamValue)
    StreamValue = freopen("replacement.txt", "r", StreamValue)
    If StreamValue <> 0 Then fclose(StreamValue)
End Sub

Private Sub OpenAfterClose()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    fclose(StreamValue)
    StreamValue = tmpfile()
    If StreamValue <> 0 Then fclose(StreamValue)
End Sub

Private Sub FailedOpenFlushesAll()
    Dim StreamValue As FILE Ptr = fopen("missing.txt", "r")
    If StreamValue = 0 Then
        Dim ResultValue As Long = fflush(StreamValue)
        Exit Sub
    End If
    fclose(StreamValue)
End Sub

Private Sub FlushAfterClose()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    fclose(StreamValue)
    Dim ResultValue As Long = fflush(StreamValue) '' EXPECT: closed
End Sub

'' -------------------------------------------------------------------------
'' EOF and indeterminate position
'' -------------------------------------------------------------------------

Private Sub ReadAfterKnownEof()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ReadResult As Long = fgetc(StreamValue)
    If ReadResult = -1 Then
        If feof(StreamValue) <> 0 Then
            ReadResult = fgetc(StreamValue) '' EXPECT: eof
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub ReadAfterKnownError()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ReadResult As Long = fgetc(StreamValue)
    If ReadResult = -1 Then
        If ferror(StreamValue) <> 0 Then
            ReadResult = fgetc(StreamValue) '' EXPECT: indeterminate
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub ClearErrorKeepsPositionUnknown()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ReadResult As Long = fgetc(StreamValue)
    If ReadResult = -1 Then
        If ferror(StreamValue) <> 0 Then
            clearerr(StreamValue)
            ReadResult = fgetc(StreamValue) '' EXPECT: indeterminate
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub FalseEofMeansUnknownPosition()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ReadResult As Long = fgetc(StreamValue)
    If ReadResult = -1 Then
        If feof(StreamValue) = 0 Then
            ReadResult = fgetc(StreamValue) '' EXPECT: indeterminate
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub FalseErrorMeansEof()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ReadResult As Long = fgetc(StreamValue)
    If ReadResult = -1 Then
        If ferror(StreamValue) = 0 Then
            ReadResult = fgetc(StreamValue) '' EXPECT: eof
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub WriteAfterKnownEof()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ReadResult As Long = fgetc(StreamValue)
    If ReadResult = -1 Then
        If feof(StreamValue) <> 0 Then
            Dim WriteResult As Long = fputs("text", StreamValue)
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub RewindResetsPosition()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ReadResult As Long = fgetc(StreamValue)
    If ReadResult = -1 Then
        If ferror(StreamValue) <> 0 Then
            rewind(StreamValue)
            ReadResult = fgetc(StreamValue)
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub EmptyTransferPreservesUnknownPosition()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim BufferValue As UByte
    Dim ReadResult As Long = fgetc(StreamValue)
    If ReadResult = -1 Then
        If ferror(StreamValue) <> 0 Then
            Dim CountValue As size_t = fread(@BufferValue, 0, 1, StreamValue)
            CountValue = fwrite(@BufferValue, 1, 0, StreamValue)
            ReadResult = fgetc(StreamValue) '' EXPECT: indeterminate
        End If
    End If
    fclose(StreamValue)
End Sub

'' -------------------------------------------------------------------------
'' Position origin validation
'' -------------------------------------------------------------------------

Private Sub InvalidSeekOrigin()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fseek(StreamValue, 0, 3) '' EXPECT: whence
End Sub

Private Sub NegativeSeekOrigin()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fseek(StreamValue, 0, -1) '' EXPECT: whence
End Sub

Private Sub ValidSeekOrigins()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fseek(StreamValue, 0, SEEK_SET)
    ResultValue = fseek(StreamValue, 0, SEEK_CUR)
    ResultValue = fseek(StreamValue, 0, SEEK_END)
    fclose(StreamValue)
End Sub

Private Sub FlushAllStreams()
    Dim ResultValue As Long = fflush(CPtr(FILE Ptr, 0))
End Sub

'' -------------------------------------------------------------------------
'' Supported API surface
'' -------------------------------------------------------------------------

Private Sub FixedStreamApis()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub

    Dim BufferValue As ZString * 32
    Dim ByteValue As UByte
    Dim PositionValue As fpos_t
    Dim LineBuffer As ZString Ptr
    Dim LineSize As size_t
    Dim SizeResult As size_t
    Dim LongResult As Long
    Dim OffsetResult As LongInt
    Dim StringResult As ZString Ptr

    SizeResult = fread(@ByteValue, 1, 1, StreamValue)
    rewind(StreamValue)
    SizeResult = fwrite(@ByteValue, 1, 1, StreamValue)
    rewind(StreamValue)
    LongResult = fgetc(StreamValue)
    rewind(StreamValue)
    LongResult = getc(StreamValue)
    rewind(StreamValue)
    StringResult = fgets(BufferValue, SizeOf(BufferValue), StreamValue)
    rewind(StreamValue)
    LongResult = fputc(65, StreamValue)
    LongResult = putc(66, StreamValue)
    LongResult = fputs("text", StreamValue)
    LongResult = fprintf(StreamValue, "%d", 1)
    rewind(StreamValue)
    LongResult = fscanf(StreamValue, "%d", @LongResult)
    rewind(StreamValue)
    LongResult = ungetc(65, StreamValue)
    rewind(StreamValue)
    OffsetResult = getdelim(@LineBuffer, @LineSize, 10, StreamValue)
    rewind(StreamValue)
    OffsetResult = getline(@LineBuffer, @LineSize, StreamValue)
    rewind(StreamValue)
    LongResult = fseek(StreamValue, 0, SEEK_SET)
    LongResult = fseeko(StreamValue, 0, SEEK_CUR)
    OffsetResult = ftell(StreamValue)
    OffsetResult = ftello(StreamValue)
    LongResult = fgetpos(StreamValue, @PositionValue)
    LongResult = fsetpos(StreamValue, @PositionValue)
    clearerr(StreamValue)
    LongResult = feof(StreamValue)
    LongResult = ferror(StreamValue)
    LongResult = fileno(StreamValue)
    LongResult = fflush(StreamValue)
    fclose(StreamValue)
End Sub

Private Sub PosixAcquisitions()
    Dim StreamValue As FILE Ptr = fdopen(0, "r")
    If StreamValue <> 0 Then fclose(StreamValue)
End Sub

Private Sub VariadicStreamApis Cdecl(ByVal Count As Long, ...)
    Dim Arguments As Cva_List = Any
    Cva_Start(Arguments, Count)
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then
        Cva_End(Arguments)
        Exit Sub
    End If
    Dim ResultValue As Long = vfprintf(StreamValue, "%d", Arguments)
    rewind(StreamValue)
    ResultValue = vfscanf(StreamValue, "%d", Arguments)
    fclose(StreamValue)
    Cva_End(Arguments)
End Sub

'' -------------------------------------------------------------------------
'' Reachability controls
'' -------------------------------------------------------------------------

Private Sub UncalledInvalidUse()
    Dim ResultValue As Long = fgetc(CPtr(FILE Ptr, 0))
End Sub

Private Sub ExerciseCStreamFixture()
    BalancedOpen()
    LeakedOpen()
    DiscardedOpen()
    ConditionalLeak(1)
    OverwrittenOpen()
    LastAliasLost()
    AliasClosesResource()
    Dim ReturnedValue As FILE Ptr = ReturnedStream()
    EscapedStream()
    EscapedStreamAddress()
    ConditionalEscape(1)
    DirectNullUse()
    FailedOpenUse()
    ReversedOpenGuard()
    PositiveOpenGuard()
    DoubleClose()
    AliasUseAfterClose()
    FailedReopenUse()
    Reopen64Control()
    ReopenAfterClose()
    OpenAfterClose()
    FailedOpenFlushesAll()
    FlushAfterClose()
    ReadAfterKnownEof()
    ReadAfterKnownError()
    ClearErrorKeepsPositionUnknown()
    FalseEofMeansUnknownPosition()
    FalseErrorMeansEof()
    WriteAfterKnownEof()
    RewindResetsPosition()
    EmptyTransferPreservesUnknownPosition()
    InvalidSeekOrigin()
    NegativeSeekOrigin()
    ValidSeekOrigins()
    FlushAllStreams()
    FixedStreamApis()
    PosixAcquisitions()
    VariadicStreamApis(0)
End Sub

'' The procedures must be emitted for compiler-owned reachability facts, but
'' this deliberately unsafe fixture must remain dormant if linked and run.
If Command(0) = "__fblint_c_stream_fixture__" Then ExerciseCStreamFixture()

'' end of test_c_stream_semantics.bas
