''
'' Project: fb-linter regression fixtures
'' --------------------------------------
''
'' File: test_c_stream_control_flow.bas
''
'' Purpose:
''
''     Exercise loop, termination and conservative C stream boundaries.
''
'' Responsibilities:
''
''     * distinguish closed and leaking loop iterations
''     * preserve complementary pointer guards across control-flow joins
''     * avoid claiming ownership through parameters, fields or array elements
''     * treat embedded assembly and process termination conservatively
''
'' This file intentionally does NOT contain:
''
''     * runtime execution of the unsafe paths
''     * interprocedural ownership contracts
''     * BASIC file-number I/O
''
#Lang "fb"
#Include Once "crt/stdio.bi"

Type StreamHolder
    StreamValue As FILE Ptr
End Type

'' -------------------------------------------------------------------------
'' Loop state
'' -------------------------------------------------------------------------

Private Sub ClosedEachIteration()
    For Index As Long = 1 To 3
        Dim StreamValue As FILE Ptr = tmpfile()
        If StreamValue <> 0 Then fclose(StreamValue)
    Next Index
End Sub

Private Sub LeakedEachIteration()
    For Index As Long = 1 To 3
        Dim StreamValue As FILE Ptr = tmpfile() '' EXPECT: leak
        If StreamValue = 0 Then Continue For
        Dim CharacterValue As Long = fgetc(StreamValue)
    Next Index
End Sub

Private Sub ReacquiredEachIteration()
    Dim StreamValue As FILE Ptr
    For Index As Long = 1 To 3
        StreamValue = tmpfile() '' EXPECT: leak
        If StreamValue = 0 Then Continue For
        Dim CharacterValue As Long = fgetc(StreamValue)
    Next Index
    If StreamValue <> 0 Then fclose(StreamValue)
End Sub

Private Sub AliasClosesEachIteration()
    For Index As Long = 1 To 3
        Dim StreamValue As FILE Ptr = tmpfile()
        If StreamValue = 0 Then Continue For
        Dim AliasValue As FILE Ptr = StreamValue
        StreamValue = 0
        fclose(AliasValue)
    Next Index
End Sub

'' -------------------------------------------------------------------------
'' Correlated stream state
'' -------------------------------------------------------------------------

Private Sub ComplementaryPointerGuards()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    If StreamValue <> 0 Then
        fclose(StreamValue)
    Else
        Exit Sub
    End If
End Sub

Private Sub ComplementaryResultGuards()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Dim ResultValue As Long = fgetc(StreamValue)
    If ResultValue = -1 Then
        If ResultValue <> -1 Then ResultValue = fgetc(StreamValue)
    End If
    fclose(StreamValue)
End Sub

'' -------------------------------------------------------------------------
'' Conservative ownership boundaries
'' -------------------------------------------------------------------------

Private Sub BorrowedParameter(ByVal StreamValue As FILE Ptr)
    If StreamValue <> 0 Then
        Dim CharacterValue As Long = fgetc(StreamValue)
    End If
End Sub

Private Function ReturnedOwnership() As FILE Ptr
    Dim StreamValue As FILE Ptr = tmpfile()
    Return StreamValue
End Function

Private Sub CloseReturnedOwnership()
    Dim StreamValue As FILE Ptr = ReturnedOwnership()
    If StreamValue <> 0 Then fclose(StreamValue)
End Sub

Private Sub AggregateAndArrayStorage()
    Dim HolderValue As StreamHolder
    Dim ArrayValue(0 To 1) As FILE Ptr
    HolderValue.StreamValue = tmpfile()
    ArrayValue(0) = tmpfile()
    BorrowedParameter(HolderValue.StreamValue)
    BorrowedParameter(ArrayValue(0))
End Sub

Private Sub EmbeddedAssemblyBoundary()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then Exit Sub
    Asm
        nop
    End Asm
End Sub

Private Sub TerminatingPath()
    Dim StreamValue As FILE Ptr = tmpfile()
    If StreamValue = 0 Then End 0
    End 0
End Sub

'' -------------------------------------------------------------------------
'' Dormant driver
'' -------------------------------------------------------------------------

Private Sub ExerciseControlFlow()
    ClosedEachIteration()
    LeakedEachIteration()
    ReacquiredEachIteration()
    AliasClosesEachIteration()
    ComplementaryPointerGuards()
    ComplementaryResultGuards()
    CloseReturnedOwnership()
    AggregateAndArrayStorage()
    EmbeddedAssemblyBoundary()
    TerminatingPath()
End Sub

If Command(0) = "__fblint_c_stream_control_flow__" Then ExerciseControlFlow()

'' end of test_c_stream_control_flow.bas
