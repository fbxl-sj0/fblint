''
'' Project: fb-linter self-assignment path qualification
'' ----------------------------------------------------
''
'' File: cxx_self_assignment_probe.bas
''
'' Purpose:
''
''     Expose copy Operator Let bodies whose pointer lifetime changes when the
''     source and receiver are the same object.
''
'' Responsibilities:
''
''     * exercise Delete and Deallocate release families
''     * exercise direct identity guards and compiler control flow
''     * retain safe copy-first, replacement-first and unrelated-field controls
''
'' This file intentionally does NOT contain:
''
''     * automatic repairs
''     * inferred ownership based on field or procedure names
''     * runtime execution of dangling-pointer reads
''
#Lang "fb"

'' -------------------------------------------------------------------------
'' Definite faults under the self-alias assumption
'' -------------------------------------------------------------------------

Type DeleteThenRead
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As DeleteThenRead)
End Type

Operator DeleteThenRead.Let(ByRef Other As DeleteThenRead)
    Delete This.Data
    This.Data = New Integer(*Other.Data)
End Operator

Type RawThenRead
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As RawThenRead)
End Type

Operator RawThenRead.Let(ByRef Other As RawThenRead)
    Deallocate This.Data
    This.Data = Other.Data
End Operator

Type DoubleRelease
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As DoubleRelease)
End Type

Operator DoubleRelease.Let(ByRef Other As DoubleRelease)
    Delete This.Data
    Delete Other.Data
End Operator

Type BranchRelease
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As BranchRelease)
End Type

Operator BranchRelease.Let(ByRef Other As BranchRelease)
    If Other.Data <> 0 Then Delete This.Data
    This.Data = New Integer(*Other.Data)
End Operator

'' -------------------------------------------------------------------------
'' Exact guards and safe ordering
'' -------------------------------------------------------------------------

Type ExitGuard
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As ExitGuard)
End Type

Operator ExitGuard.Let(ByRef Other As ExitGuard)
    If @This = @Other Then Exit Operator
    Delete This.Data
    This.Data = New Integer(*Other.Data)
End Operator

Type BodyGuard
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As BodyGuard)
End Type

Operator BodyGuard.Let(ByRef Other As BodyGuard)
    If @This <> @Other Then
        Delete This.Data
        This.Data = New Integer(*Other.Data)
    End If
End Operator

Type CopyFirst
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As CopyFirst)
End Type

Operator CopyFirst.Let(ByRef Other As CopyFirst)
    Dim As Integer Saved = *Other.Data
    Delete This.Data
    This.Data = New Integer(Saved)
End Operator

Type ReplaceFirst
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As ReplaceFirst)
End Type

Operator ReplaceFirst.Let(ByRef Other As ReplaceFirst)
    Delete This.Data
    This.Data = New Integer(1)
    Print *Other.Data
End Operator

Type OtherField
    First As Integer Ptr
    Second As Integer Ptr
    Declare Operator Let(ByRef Other As OtherField)
End Type

Operator OtherField.Let(ByRef Other As OtherField)
    Delete This.First
    This.Second = New Integer(*Other.Second)
End Operator

Type ScalarValue
    Value As Integer
    Declare Operator Let(ByRef Other As ScalarValue)
End Type

Operator ScalarValue.Let(ByRef Other As ScalarValue)
    This.Value = Other.Value
End Operator

'' -------------------------------------------------------------------------
'' Selected copy roots
'' -------------------------------------------------------------------------

Sub ExerciseAssignments()
    Dim As DeleteThenRead A1, A2
    Dim As RawThenRead B1, B2
    Dim As DoubleRelease C1, C2
    Dim As BranchRelease D1, D2
    Dim As ExitGuard E1, E2
    Dim As BodyGuard F1, F2
    Dim As CopyFirst G1, G2
    Dim As ReplaceFirst H1, H2
    Dim As OtherField I1, I2
    Dim As ScalarValue J1, J2

    A1 = A2
    B1 = B2
    C1 = C2
    D1 = D2
    E1 = E2
    F1 = F2
    G1 = G2
    H1 = H2
    I1 = I2
    J1 = J2
End Sub

'' end of cxx_self_assignment_probe.bas
