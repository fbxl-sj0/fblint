' Project: fb-linter namespace audit probe
' File: public_header.bi
' Purpose: Exercise unnamed namespace ownership with an externally linked routine.
' Responsibilities: A header-local namespace, storage and observable initialization.
' This file intentionally does NOT assume C++ anonymous-namespace linkage.
Namespace
    Dim Shared HeaderValue As Integer = 7

    Public Function HeaderRead() As Integer
        Return HeaderValue
    End Function

    Private Sub HeaderInitialize() Constructor
        Print "anonymous-public:"; HeaderRead()
    End Sub
End Namespace
' end of public_header.bi
