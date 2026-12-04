' Project: fb-linter string append regression tests
' File: test_string_append_shared.bas
' Purpose: Preserve local and shared dynamic String descriptor identities.
' Responsibilities: Zero-offset compiler address wrappers inside accepted loops.
' This file intentionally does NOT execute its append routines.
#Lang "fb"

Dim Shared As String SharedResult

Sub AppendLocal()
    Dim As String LocalResult
    For Index As Integer = 1 To 2
        LocalResult += "x"
    Next Index
End Sub

Sub AppendShared()
    For Index As Integer = 1 To 2
        SharedResult += "x"
    Next Index
End Sub

' end of test_string_append_shared.bas
