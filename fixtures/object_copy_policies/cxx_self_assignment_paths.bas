''
'' Project: fb-linter self-assignment path qualification
'' File: cxx_self_assignment_paths.bas
'' Purpose: Exercise guarded and ordered pointer-field lifetime paths.
'' Responsibilities: Cover release, read, write and alias-guard transitions.
'' This file intentionally does NOT allocate memory or execute the operators.
''

#Lang "fb"

Type DeleteThenRead
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As DeleteThenRead)
End Type

Operator DeleteThenRead.Let(ByRef Other As DeleteThenRead)
    Delete This.Data
    Print Other.Data
End Operator

Type DoubleRelease
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As DoubleRelease)
End Type

Operator DoubleRelease.Let(ByRef Other As DoubleRelease)
    Delete This.Data
    Delete Other.Data
End Operator

Type ExitGuard
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As ExitGuard)
End Type

Operator ExitGuard.Let(ByRef Other As ExitGuard)
    If @This = @Other Then Exit Operator
    Delete This.Data
    Print Other.Data
End Operator

Type BodyGuard
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As BodyGuard)
End Type

Operator BodyGuard.Let(ByRef Other As BodyGuard)
    If @This <> @Other Then
        Delete This.Data
        Print Other.Data
    End If
End Operator

Type CopyFirst
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As CopyFirst)
End Type

Operator CopyFirst.Let(ByRef Other As CopyFirst)
    Dim As Integer Ptr Saved = Other.Data
    Delete This.Data
    This.Data = Saved
End Operator

Type ReplaceFirst
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As ReplaceFirst)
End Type

Operator ReplaceFirst.Let(ByRef Other As ReplaceFirst)
    Delete This.Data
    This.Data = 0
    Print Other.Data
End Operator

Type OtherField
    First As Integer Ptr
    Second As Integer Ptr
    Declare Operator Let(ByRef Other As OtherField)
End Type

Operator OtherField.Let(ByRef Other As OtherField)
    Delete This.First
    This.Second = Other.Second
End Operator

Sub SelectCopyOperators()
    Dim As DeleteThenRead A1, A2
    Dim As DoubleRelease B1, B2
    Dim As ExitGuard C1, C2
    Dim As BodyGuard D1, D2
    Dim As CopyFirst E1, E2
    Dim As ReplaceFirst F1, F2
    Dim As OtherField G1, G2
    A1 = A2
    B1 = B2
    C1 = C2
    D1 = D2
    E1 = E2
    F1 = F2
    G1 = G2
End Sub

'' end of cxx_self_assignment_paths.bas
