' Project: fb-linter namespace audit probe
' File: private_header.bi
' Purpose: Exercise unnamed namespace ownership with an explicitly private routine.
' Responsibilities: Separate storage and observable per-module initialization.
' This file intentionally does NOT infer privacy merely from an unnamed namespace.
Namespace
    Dim Shared HeaderValue As Integer = 7

    Private Function HeaderRead() As Integer
        Return HeaderValue
    End Function

    Private Sub HeaderInitialize() Constructor
        Print "anonymous-private:"; HeaderRead()
    End Sub
End Namespace
' end of private_header.bi
