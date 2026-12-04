''
'' Project: fb-linter regression fixtures
'' --------------------------------------
''
'' File: test_c_errno_semantics.bas
''
'' Purpose:
''
''     Exercise path-sensitive C errno diagnostics.
''
'' Responsibilities:
''
''     * cover success, failure, preserved and must-check errno states
''     * cover count relations, pointer aliases and control flow
''     * distinguish exact external C identities from lookalikes
''
'' This file intentionally does NOT contain:
''
''     * calls executed during normal fixture startup
''     * assumptions about a particular host C runtime implementation
''     * FreeBASIC runtime error handling expectations
''
#Lang "fb"
#Include Once "crt/errno.bi"

Extern "C"
    Declare Function ErrnoMkstemp Alias "mkstemp" ( _
        ByVal TemplateText As ZString Ptr) As Long
    Declare Function ErrnoMkdtemp Alias "mkdtemp" ( _
        ByVal TemplateText As ZString Ptr) As ZString Ptr
    Declare Function ErrnoClose Alias "close" ( _
        ByVal DescriptorValue As Long) As Long
    Declare Function ErrnoPuts Alias "puts" ( _
        ByVal TextValue As ZString Ptr) As Long
    Declare Sub ErrnoRewind Alias "rewind" ( _
        ByVal StreamValue As Any Ptr)
    Declare Function ErrnoFread Alias "fread" ( _
        ByVal BufferValue As Any Ptr, ByVal ItemSize As ULongInt, _
        ByVal ItemCount As ULongInt, ByVal StreamValue As Any Ptr) As ULongInt
    Declare Function ErrnoRecv Alias "recv" ( _
        ByVal DescriptorValue As Long, ByVal BufferValue As Any Ptr, _
        ByVal BufferSize As ULongInt, ByVal FlagsValue As Long) As LongInt
    Declare Function ErrnoRecvmsg Alias "recvmsg" ( _
        ByVal DescriptorValue As Long, ByVal MessageValue As Any Ptr, _
        ByVal FlagsValue As Long) As LongInt
    Declare Function ErrnoFtell Alias "ftell" ( _
        ByVal StreamValue As Any Ptr) As LongInt
    Declare Function ErrnoFtello Alias "ftello" ( _
        ByVal StreamValue As Any Ptr) As LongInt
    Declare Function ErrnoFgetpos Alias "fgetpos" ( _
        ByVal StreamValue As Any Ptr, ByVal PositionValue As Any Ptr) As Long
    Declare Function ErrnoFileno Alias "fileno" ( _
        ByVal StreamValue As Any Ptr) As Long

    '' These deliberately do not match the case-sensitive alias or exact
    '' parameter count required by a standard-library contract.
    Declare Function UpperOpen Alias "OPEN" ( _
        ByVal PathText As ZString Ptr, ByVal FlagsValue As Long, ...) As Long
    Declare Function ShortOpen Alias "open" ( _
        ByVal PathText As ZString Ptr) As Long
End Extern

#Include Once "test_c_errno_include.bi"

Private Sub RetainErrnoPointer(ByVal PointerValue As Any Ptr)
    If PointerValue = CPtr(Any Ptr, -1) Then Print PointerValue
End Sub

Private Function LocalMkstemp(ByVal TemplateText As ZString Ptr) As Long
    Return IIf(TemplateText = 0, -1, 0)
End Function

'' -------------------------------------------------------------------------
'' Result-sensitive standard-library calls
'' -------------------------------------------------------------------------

Private Sub DescriptorResultPaths()
    Dim As ZString * 16 TemplateText = "fblint-XXXXXX"
    Dim As Long ResultValue = ErrnoMkstemp(@TemplateText)
    If ResultValue >= 0 Then
        If errno <> 0 Then Print "undefined errno" '' EXPECT[macro-read:descriptor-success]: errno
    ElseIf ResultValue = -1 Then
        If errno <> 0 Then Print "defined failure errno"
    End If
End Sub

Private Sub PointerResultPaths()
    Dim As ZString * 16 TemplateText = "fblint-XXXXXX"
    Dim As ZString Ptr ResultValue = ErrnoMkdtemp(@TemplateText)
    If ResultValue <> 0 Then
        If errno <> 0 Then Print "undefined errno" '' EXPECT[macro-read:pointer-success]: errno
    Else
        If errno <> 0 Then Print "defined failure errno"
    End If
End Sub

Private Sub ZeroResultPaths()
    Dim As Long ResultValue = ErrnoClose(1)
    If ResultValue = 0 Then
        If errno <> 0 Then Print "undefined errno" '' EXPECT[macro-read:zero-success]: errno
    ElseIf ResultValue = -1 Then
        If errno <> 0 Then Print "defined failure errno"
    End If
End Sub

'' -------------------------------------------------------------------------
'' Reads, writes and call overwrites
'' -------------------------------------------------------------------------

Private Sub MustCheckTransfers(ByVal StreamValue As Any Ptr)
    Dim As Long SavedValue
    Dim As Long Ptr ErrnoPointer = @errno

    ErrnoRewind(StreamValue)
    If *ErrnoPointer <> 0 Then Print "checked"

    ErrnoRewind(StreamValue)
    *ErrnoPointer = 0 '' EXPECT[write:direct-overwrite]: *ErrnoPointer

    ErrnoRewind(StreamValue)
    ErrnoPuts("overwrites pending errno") '' EXPECT[call:call-overwrite]: ErrnoPuts

    ErrnoRewind(StreamValue)
    SavedValue = *ErrnoPointer
    ErrnoPuts("read consumed the obligation")

    If SavedValue = &H7FFFFFFF Then Print SavedValue
End Sub

Private Sub ReadOutsideCondition()
    Dim As Long ResultValue = ErrnoClose(1)
    If ResultValue = 0 Then
        Dim As Long SavedValue = errno
        If errno <> 0 Then Print SavedValue '' EXPECT[macro-read:outside-read-persists]: errno
    End If
End Sub

Private Sub PointerAliasTransfers(ByVal StreamValue As Any Ptr)
    Dim As Long Ptr FirstPointer = @errno
    Dim As Long Ptr SecondPointer = FirstPointer

    ErrnoRewind(StreamValue)
    If *SecondPointer <> 0 Then Print "checked through copy"

    ErrnoRewind(StreamValue)
    *SecondPointer = 0 '' EXPECT[write:alias-overwrite]: *SecondPointer

    ErrnoRewind(StreamValue)
    RetainErrnoPointer(SecondPointer)
    ErrnoPuts("escaped pointer made the state unknown")

    FirstPointer = 0
    SecondPointer = FirstPointer
End Sub

'' -------------------------------------------------------------------------
'' Relational byte and item counts
'' -------------------------------------------------------------------------

Private Sub ItemCountPaths()
    Dim As UByte BufferValue(0 To 7)
    Dim As ULongInt ResultValue = ErrnoFread( _
        @BufferValue(0), 1, 4, CPtr(Any Ptr, 1))
    If ResultValue = 4 Then
        If errno <> 0 Then Print "undefined errno" '' EXPECT[macro-read:fread-complete]: errno
    ElseIf ResultValue < 4 Then
        If errno <> 0 Then Print "defined short transfer errno"
    End If
End Sub

Private Sub ZeroSizedItemPath()
    Dim As ULongInt ResultValue = ErrnoFread(0, 0, 4, CPtr(Any Ptr, 1))
    If ResultValue = 0 Then
        If errno <> 0 Then Print "undefined errno" '' EXPECT[macro-read:fread-zero-size]: errno
    End If
End Sub

Private Sub PositiveByteCountPath()
    Dim As UByte BufferValue(0 To 7)
    Dim As LongInt ResultValue = ErrnoRecv( _
        1, @BufferValue(0), 4, 0)
    If ResultValue > 0 Then
        If errno <> 0 Then Print "undefined errno" '' EXPECT[macro-read:recv-positive]: errno
    ElseIf ResultValue = 0 Then
        If errno <> 0 Then Print "zero is not modeled for a positive size"
    End If
End Sub

Private Sub ZeroByteCountPath()
    Dim As LongInt ResultValue = ErrnoRecv(1, 0, 0, 0)
    If ResultValue = 0 Then
        If errno <> 0 Then Print "undefined errno" '' EXPECT[macro-read:recv-zero-size]: errno
    End If
End Sub

Private Sub UnknownByteCountPath(ByVal RequestedSize As ULongInt)
    Dim As UByte BufferValue(0 To 7)
    Dim As LongInt ResultValue = ErrnoRecv( _
        1, @BufferValue(0), RequestedSize, 0)
    If ResultValue = 0 AndAlso RequestedSize = 0 Then
        If errno <> 0 Then Print "undefined errno" '' EXPECT[macro-read:recv-related-zero]: errno
    End If
    If ResultValue = 0 AndAlso RequestedSize > 0 Then
        If errno <> 0 Then Print "impossible modeled zero result"
    End If
End Sub

Private Sub MessageCountPaths()
    Dim As LongInt ResultValue = ErrnoRecvmsg(1, CPtr(Any Ptr, 1), 0)
    If ResultValue > 0 Then
        If errno <> 0 Then Print "undefined errno" '' EXPECT[macro-read:recvmsg-positive]: errno
    ElseIf ResultValue = 0 Then
        If errno <> 0 Then Print "zero is outside the upstream summary"
    End If
End Sub

'' -------------------------------------------------------------------------
'' Preserved errno and control-flow shapes
'' -------------------------------------------------------------------------

Private Sub PreservedSuccessPaths(ByVal StreamValue As Any Ptr)
    Dim As ZString * 16 TemplateText = "fblint-XXXXXX"
    Dim As Long DescriptorValue = ErrnoMkstemp(@TemplateText)
    If DescriptorValue >= 0 Then
        Dim As LongInt PositionValue = ErrnoFtell(StreamValue)
        If PositionValue >= 0 Then
            If errno <> 0 Then Print "preserved undefined errno" '' EXPECT[macro-read:ftell-preserves]: errno
        End If
    End If

    errno = 0
    Dim As LongInt NeutralPosition = ErrnoFtell(StreamValue)
    If NeutralPosition >= 0 Then
        If errno <> 0 Then Print "preserved defined errno"
    End If
End Sub

Private Sub PositionAndDescriptorPreserve(ByVal StreamValue As Any Ptr)
    Dim As ZString * 16 TemplateText = "fblint-XXXXXX"
    Dim As Long DescriptorValue = ErrnoMkstemp(@TemplateText)
    If DescriptorValue >= 0 Then
        Dim As Long PositionStorage
        Dim As Long PositionResult = ErrnoFgetpos(StreamValue, @PositionStorage)
        If PositionResult = 0 Then
            If errno <> 0 Then Print "preserved undefined errno" '' EXPECT[macro-read:fgetpos-preserves]: errno
        End If
    End If

    DescriptorValue = ErrnoMkstemp(@TemplateText)
    If DescriptorValue >= 0 Then
        Dim As Long FileNumber = ErrnoFileno(StreamValue)
        If FileNumber >= 0 Then
            If errno <> 0 Then Print "preserved undefined errno" '' EXPECT[macro-read:fileno-preserves]: errno
        End If
    End If
End Sub

Private Sub OffsetSuccessPath(ByVal StreamValue As Any Ptr)
    Dim As LongInt PositionValue = ErrnoFtello(StreamValue)
    If PositionValue >= 0 Then
        If errno <> 0 Then Print "undefined errno" '' EXPECT[macro-read:ftello-success]: errno
    End If
End Sub

Private Sub ConditionalExpressionPath()
    Dim As ZString * 16 TemplateText = "fblint-XXXXXX"
    Dim As Long ResultValue = ErrnoMkstemp(@TemplateText)
    If IIf(ResultValue >= 0, errno <> 0, 0) Then '' EXPECT[macro-read:iif-success]: errno
        Print "undefined errno"
    End If
End Sub

Private Sub LoopPath()
    Dim As ZString * 16 TemplateText = "fblint-XXXXXX"
    Dim As Long ResultValue = ErrnoMkstemp(@TemplateText)
    While ResultValue >= 0
        If errno <> 0 Then Print "undefined errno" '' EXPECT[macro-read:loop-success]: errno
        Exit While
    Wend
End Sub

Private Sub MacroInvocationPath()
    Dim As ZString * 16 TemplateText = "fblint-XXXXXX"
    Dim As Long ResultValue = ErrnoMkstemp(@TemplateText)
    C_ERRNO_CHECK_SUCCESS(ResultValue) '' EXPECT[macro-invocation:macro-success]: C_ERRNO_CHECK_SUCCESS
End Sub

'' -------------------------------------------------------------------------
'' Identity and language controls
'' -------------------------------------------------------------------------

Private Sub IdentityControls()
    Dim As ZString * 16 TemplateText = "fblint-XXXXXX"
    Dim As Long ResultValue = UpperOpen(@TemplateText, 0)
    If ResultValue >= 0 Then
        If errno <> 0 Then Print "uppercase C alias is unrelated"
    End If

    ResultValue = ShortOpen(@TemplateText)
    If ResultValue >= 0 Then
        If errno <> 0 Then Print "wrong arity is unrelated"
    End If

    ResultValue = LocalMkstemp(@TemplateText)
    If ResultValue >= 0 Then
        If errno <> 0 Then Print "local body is unrelated"
    End If

    ResultValue = ErrnoMkstemp(@TemplateText)
    If ResultValue >= 0 AndAlso Err <> 0 Then Print "FreeBASIC Err is unrelated"
End Sub

Private Sub UnreachableControl(ByVal StreamValue As Any Ptr)
    Exit Sub
    ErrnoRewind(StreamValue)
    ErrnoPuts("unreachable overwrite")
End Sub

Private Sub ExerciseErrnoFixture()
    DescriptorResultPaths()
    PointerResultPaths()
    ZeroResultPaths()
    MustCheckTransfers(0)
    ReadOutsideCondition()
    PointerAliasTransfers(0)
    ItemCountPaths()
    ZeroSizedItemPath()
    PositiveByteCountPath()
    ZeroByteCountPath()
    UnknownByteCountPath(4)
    MessageCountPaths()
    PreservedSuccessPaths(0)
    PositionAndDescriptorPreserve(0)
    OffsetSuccessPath(0)
    ConditionalExpressionPath()
    LoopPath()
    MacroInvocationPath()
    IncludedDescriptorPath()
    IdentityControls()
    UnreachableControl(0)
End Sub

'' Procedure-pointer calls have a compiler ACC/call role. It is valid
'' source evidence, but it does not describe a read or write of errno.
Sub IndirectCallbackRole(ByVal Callback As Sub(ByVal Value As Long))
    Callback(0)
End Sub

If Command(0) = "__fblint_c_errno_fixture__" Then ExerciseErrnoFixture()

'' end of test_c_errno_semantics.bas
