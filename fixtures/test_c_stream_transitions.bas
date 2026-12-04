''
'' Project: fb-linter regression fixtures
'' --------------------------------------
''
'' File: test_c_stream_transitions.bas
''
'' Purpose:
''
''     Exercise precise C stream indicator and result-state transitions.
''
'' Responsibilities:
''
''     * distinguish EOF, FERROR and no-indicator failure paths
''     * preserve or repair an indeterminate position only when specified
''     * model portable nonzero query results and exact close/read results
''     * verify successful and failed ungetc state changes
''
'' This file intentionally does NOT contain:
''
''     * runtime execution of deliberately invalid operations
''     * BASIC file-number I/O
''     * interprocedural stream ownership
''
#Lang "fb"
#Include Once "crt/stdio.bi"

'' -------------------------------------------------------------------------
'' Indicator correlation
'' -------------------------------------------------------------------------

Private Sub ErrorCannotBecomeEof()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        Dim ErrorValue As Long = ferror(StreamValue)
        If ErrorValue <> 0 Then
            Dim EofValue As Long = feof(StreamValue)
            If EofValue <> 0 Then ResultValue = fgetc(StreamValue)
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub FalseEofKeepsUnknownPosition()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        If feof(StreamValue) = 0 Then
            ResultValue = fgetc(StreamValue) '' EXPECT: indeterminate
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub ScanFailureWithoutIndicator()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim NumberValue As Long
    Dim ResultValue As Long = fscanf(StreamValue, "%d", @NumberValue)
    If ResultValue = -1 Then
        If feof(StreamValue) = 0 Then
            If ferror(StreamValue) = 0 Then
                ResultValue = fgetc(StreamValue) '' EXPECT: indeterminate
            End If
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub ScanFailureWithError()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim NumberValue As Long
    Dim ResultValue As Long = fscanf(StreamValue, "%d", @NumberValue)
    If ResultValue = -1 Then
        If feof(StreamValue) = 0 Then
            If ferror(StreamValue) <> 0 Then
                ResultValue = fgetc(StreamValue) '' EXPECT: indeterminate
            End If
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub ScanFailureAtEof()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim NumberValue As Long
    Dim ResultValue As Long = fscanf(StreamValue, "%d", @NumberValue)
    If ResultValue = -1 Then
        If feof(StreamValue) <> 0 Then
            ResultValue = fgetc(StreamValue) '' EXPECT: eof
        End If
    End If
    fclose(StreamValue)
End Sub

'' -------------------------------------------------------------------------
'' Portable nonzero results
'' -------------------------------------------------------------------------

Private Sub NegativeEofResult()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        Dim EofValue As Long = feof(StreamValue)
        If EofValue < 0 Then
            ResultValue = fgetc(StreamValue) '' EXPECT: eof
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub PositiveEofResult()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        Dim EofValue As Long = feof(StreamValue)
        If EofValue > 0 Then
            ResultValue = fgetc(StreamValue) '' EXPECT: eof
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub NegativeErrorResult()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        If feof(StreamValue) = 0 Then
            Dim ErrorValue As Long = ferror(StreamValue)
            If ErrorValue < 0 Then
                ResultValue = fgetc(StreamValue) '' EXPECT: indeterminate
            End If
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub PositiveErrorResult()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        If feof(StreamValue) = 0 Then
            Dim ErrorValue As Long = ferror(StreamValue)
            If ErrorValue > 0 Then
                ResultValue = fgetc(StreamValue) '' EXPECT: indeterminate
            End If
        End If
    End If
    fclose(StreamValue)
End Sub

'' -------------------------------------------------------------------------
'' Position repair
'' -------------------------------------------------------------------------

Private Sub SuccessfulFlushRepairsError()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        If ferror(StreamValue) <> 0 Then
            Dim FlushValue As Long = fflush(StreamValue)
            If FlushValue = 0 Then ResultValue = fgetc(StreamValue)
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub ClearedErrorCannotRepairPosition()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        If ferror(StreamValue) <> 0 Then
            clearerr(StreamValue)
            Dim FlushValue As Long = fflush(StreamValue)
            If FlushValue = 0 Then
                ResultValue = fgetc(StreamValue) '' EXPECT: indeterminate
            End If
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub FailedFlushKeepsPositionUnknown()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        If ferror(StreamValue) <> 0 Then
            Dim FlushValue As Long = fflush(StreamValue)
            If FlushValue = -1 Then
                ResultValue = fgetc(StreamValue) '' EXPECT: indeterminate
            End If
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub SetPositionRepairsError()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim PositionValue As fpos_t
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        If ferror(StreamValue) <> 0 Then
            Dim PositionResult As Long = fsetpos(StreamValue, @PositionValue)
            If PositionResult = 0 Then ResultValue = fgetc(StreamValue)
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub SeekRepairsError()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        If ferror(StreamValue) <> 0 Then
            Dim SeekResult As Long = fseek(StreamValue, 0, SEEK_SET)
            If SeekResult = 0 Then ResultValue = fgetc(StreamValue)
        End If
    End If
    fclose(StreamValue)
End Sub

'' -------------------------------------------------------------------------
'' Exact operation results
'' -------------------------------------------------------------------------

Private Sub PositiveCloseResultIsImpossible()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim CloseValue As Long = fclose(StreamValue)
    If CloseValue > 0 Then fgetc(StreamValue)
End Sub

Private Sub ReadAtEofReturnsZero()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ByteValue As UByte
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        If feof(StreamValue) <> 0 Then
            Dim CountValue As size_t = _
                fread(@ByteValue, 1, 1, StreamValue) '' EXPECT: eof
            If CountValue > 0 Then
                fclose(StreamValue)
                ResultValue = fgetc(StreamValue)
            End If
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub SuccessfulPushbackClearsEof()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        If feof(StreamValue) <> 0 Then
            Dim PushbackValue As Long = ungetc(65, StreamValue)
            If PushbackValue <> -1 Then ResultValue = fgetc(StreamValue)
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub FailedPushbackKeepsEof()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        If feof(StreamValue) <> 0 Then
            Dim PushbackValue As Long = ungetc(-1, StreamValue)
            If PushbackValue = -1 Then
                ResultValue = fgetc(StreamValue) '' EXPECT: eof
            End If
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub EofPushbackCannotSucceed()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        If feof(StreamValue) <> 0 Then
            Dim PushbackValue As Long = ungetc(-1, StreamValue)
            If PushbackValue <> -1 Then
                fclose(StreamValue)
                ResultValue = fgetc(StreamValue)
            End If
        End If
    End If
    fclose(StreamValue)
End Sub

'' -------------------------------------------------------------------------
'' Dormant driver
'' -------------------------------------------------------------------------

Private Sub ExerciseTransitions()
    ErrorCannotBecomeEof()
    FalseEofKeepsUnknownPosition()
    ScanFailureWithoutIndicator()
    ScanFailureWithError()
    ScanFailureAtEof()
    NegativeEofResult()
    PositiveEofResult()
    NegativeErrorResult()
    PositiveErrorResult()
    SuccessfulFlushRepairsError()
    ClearedErrorCannotRepairPosition()
    FailedFlushKeepsPositionUnknown()
    SetPositionRepairsError()
    SeekRepairsError()
    PositiveCloseResultIsImpossible()
    ReadAtEofReturnsZero()
    SuccessfulPushbackClearsEof()
    FailedPushbackKeepsEof()
    EofPushbackCannotSucceed()
End Sub

If Command(0) = "__fblint_c_stream_transitions__" Then ExerciseTransitions()

'' end of test_c_stream_transitions.bas
