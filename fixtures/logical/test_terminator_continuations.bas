' Project: fb-linter local-flow regression fixtures
' File: test_terminator_continuations.bas
' Purpose: Keep a continued Return expression inside its terminating statement.
' Responsibilities: Literal-only tails, comments and genuinely unreachable code.
' This file intentionally does NOT execute the unreachable statements.

Function LiteralTail() As String
    Return "first" + _
        "second"
End Function

Function MultipleTails() As String
    Return "first" + _
        "second" + _
        "third"
End Function

Function UnreachableAfterTail() As String
    Return "first" + _
        "second"
    Print "actually unreachable" ' EXPECT: FBL610 FBL-CF-001
End Function

Function NumericTail(ByVal Value As Integer) As Integer
    Return Value + _
        1
    Print "actually unreachable" ' EXPECT: FBL610 FBL-CF-001
End Function

Function CommentsBetween(ByVal Value As Integer) As Integer
    Return Value
    ' A comment does not reopen the local flow.

    Print "actually unreachable" ' EXPECT: FBL610 FBL-CF-001
End Function

Function FollowingRoutine() As String
    Return "normal"
End Function

Function ConditionalReturn(ByVal Value As Integer) As Integer
    If Value > 0 Then Return _
        Value
    Return -Value
End Function

Function InactiveReturn() As Integer
    #If 0
        Return 1
        Print "inactive"
    #EndIf
    Return 2
End Function

' end of test_terminator_continuations.bas
