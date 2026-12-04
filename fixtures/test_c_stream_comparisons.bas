''
'' Project: fb-linter regression fixtures
'' --------------------------------------
''
'' File: test_c_stream_comparisons.bas
''
'' Purpose:
''
''     Exercise path refinement for C stream results and pointer guards.
''
'' Responsibilities:
''
''     * cover all six numeric comparisons in both operand orders
''     * keep relational FILE pointer comparisons conservative
''     * keep deliberately invalid operations dormant
''
'' This file intentionally does NOT contain:
''
''     * runtime assertions
''     * BASIC file-number I/O
''     * execution of the unsafe branches
''
#Lang "fb"
#Include Once "crt/stdio.bi"

'' -------------------------------------------------------------------------
'' Numeric result comparisons
'' -------------------------------------------------------------------------

Private Sub EqualForward()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        If feof(StreamValue) <> 0 Then
            ResultValue = fgetc(StreamValue) '' EXPECT: eof
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub EqualReverse()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If -1 = ResultValue Then
        If feof(StreamValue) <> 0 Then
            ResultValue = fgetc(StreamValue) '' EXPECT: eof
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub NotEqualForward()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue <> -1 Then
        If feof(StreamValue) <> 0 Then ResultValue = fgetc(StreamValue)
    End If
    fclose(StreamValue)
End Sub

Private Sub NotEqualReverse()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If -1 <> ResultValue Then
        If feof(StreamValue) <> 0 Then ResultValue = fgetc(StreamValue)
    End If
    fclose(StreamValue)
End Sub

Private Sub LessForward()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue < 0 Then
        If feof(StreamValue) <> 0 Then
            ResultValue = fgetc(StreamValue) '' EXPECT: eof
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub LessReverse()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If 0 > ResultValue Then
        If feof(StreamValue) <> 0 Then
            ResultValue = fgetc(StreamValue) '' EXPECT: eof
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub LessEqualForward()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue <= -1 Then
        If feof(StreamValue) <> 0 Then
            ResultValue = fgetc(StreamValue) '' EXPECT: eof
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub LessEqualReverse()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If -1 >= ResultValue Then
        If feof(StreamValue) <> 0 Then
            ResultValue = fgetc(StreamValue) '' EXPECT: eof
        End If
    End If
    fclose(StreamValue)
End Sub

Private Sub GreaterForward()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue > -1 Then
        If feof(StreamValue) <> 0 Then ResultValue = fgetc(StreamValue)
    End If
    fclose(StreamValue)
End Sub

Private Sub GreaterReverse()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If -1 < ResultValue Then
        If feof(StreamValue) <> 0 Then ResultValue = fgetc(StreamValue)
    End If
    fclose(StreamValue)
End Sub

Private Sub GreaterEqualForward()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue >= 0 Then
        If feof(StreamValue) <> 0 Then ResultValue = fgetc(StreamValue)
    End If
    fclose(StreamValue)
End Sub

Private Sub GreaterEqualReverse()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If 0 <= ResultValue Then
        If feof(StreamValue) <> 0 Then ResultValue = fgetc(StreamValue)
    End If
    fclose(StreamValue)
End Sub

'' -------------------------------------------------------------------------
'' Relational pointer comparisons
'' -------------------------------------------------------------------------

Private Sub PointerLessForward()
    Dim StreamValue As FILE Ptr = tmpfile() '' EXPECT: leak
    If StreamValue = 0 Then Exit Sub
    If StreamValue < CPtr(FILE Ptr, 0) Then Exit Sub
    fclose(StreamValue)
End Sub

Private Sub PointerLessReverse()
    Dim StreamValue As FILE Ptr = tmpfile() '' EXPECT: leak
    If StreamValue = 0 Then Exit Sub
    If CPtr(FILE Ptr, 0) > StreamValue Then Exit Sub
    fclose(StreamValue)
End Sub

Private Sub PointerLessEqualForward()
    Dim StreamValue As FILE Ptr = tmpfile() '' EXPECT: leak
    If StreamValue = 0 Then Exit Sub
    If StreamValue <= CPtr(FILE Ptr, 0) Then
        fclose(StreamValue)
    Else
        Exit Sub
    End If
End Sub

Private Sub PointerLessEqualReverse()
    Dim StreamValue As FILE Ptr = tmpfile() '' EXPECT: leak
    If StreamValue = 0 Then Exit Sub
    If CPtr(FILE Ptr, 0) >= StreamValue Then
        fclose(StreamValue)
    Else
        Exit Sub
    End If
End Sub

Private Sub PointerGreaterForward()
    Dim StreamValue As FILE Ptr = tmpfile() '' EXPECT: leak
    If StreamValue = 0 Then Exit Sub
    If StreamValue > CPtr(FILE Ptr, 0) Then Exit Sub
    fclose(StreamValue)
End Sub

Private Sub PointerGreaterReverse()
    Dim StreamValue As FILE Ptr = tmpfile() '' EXPECT: leak
    If StreamValue = 0 Then Exit Sub
    If CPtr(FILE Ptr, 0) < StreamValue Then Exit Sub
    fclose(StreamValue)
End Sub

Private Sub PointerGreaterEqualForward()
    Dim StreamValue As FILE Ptr = tmpfile() '' EXPECT: leak
    If StreamValue = 0 Then Exit Sub
    If StreamValue >= CPtr(FILE Ptr, 0) Then
        fclose(StreamValue)
    Else
        Exit Sub
    End If
End Sub

Private Sub PointerGreaterEqualReverse()
    Dim StreamValue As FILE Ptr = tmpfile() '' EXPECT: leak
    If StreamValue = 0 Then Exit Sub
    If CPtr(FILE Ptr, 0) <= StreamValue Then
        fclose(StreamValue)
    Else
        Exit Sub
    End If
End Sub

'' -------------------------------------------------------------------------
'' Dormant driver
'' -------------------------------------------------------------------------

Private Sub ExerciseComparisons()
    EqualForward()
    EqualReverse()
    NotEqualForward()
    NotEqualReverse()
    LessForward()
    LessReverse()
    LessEqualForward()
    LessEqualReverse()
    GreaterForward()
    GreaterReverse()
    GreaterEqualForward()
    GreaterEqualReverse()
    PointerLessForward()
    PointerLessReverse()
    PointerLessEqualForward()
    PointerLessEqualReverse()
    PointerGreaterForward()
    PointerGreaterReverse()
    PointerGreaterEqualForward()
    PointerGreaterEqualReverse()
End Sub

If Command(0) = "__fblint_c_stream_comparisons__" Then ExerciseComparisons()

'' end of test_c_stream_comparisons.bas
