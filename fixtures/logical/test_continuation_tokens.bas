' Project: fb-linter continuation token fixtures
' File: test_continuation_tokens.bas
' Purpose: Keep trailing identifier underscores distinct from continuation tokens.
' Responsibilities: Identifier, numeric and punctuation adjacency controls.
' This file intentionally does NOT execute unreachable statements.

Function TrailingName(ByVal Value_ As Integer) As Integer
    Return Value_
    Print "unreachable" ' EXPECT: FBL610 FBL-CF-001
End Function

Function AdjacentNumeric() As Integer
    Return 1+_
        2
End Function

Function AdjacentHex() As Integer
    Return &h1_ ' The standalone underscore follows a numeric token.
        + 2
End Function

Sub NameChains(ByVal Value_ As Integer, ByVal Other__ As Integer)
    Print Value_ < Other__ < Value_ ' EXPECT: FBL-BOOL-013
End Sub

' end of test_continuation_tokens.bas
