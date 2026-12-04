' Project: fb-linter logical-expression regression fixtures
' File: test_chained_comparisons.bas
' Purpose: Distinguish comparison chains from cast width punctuation.
' Responsibilities: Expression contexts, grouping and physical continuations.
' This file intentionally does NOT execute the deliberately misleading chains.

Sub Accept(ByVal FirstValue As Integer, ByVal SecondValue As Integer)
End Sub

Sub CheckExpressions(ByVal Lower As Integer, ByVal Value As Integer, ByVal Upper As Integer)
    Dim As Integer Narrow = CInt<8>(Value)
    Narrow = CUInt<SizeOf(Long) * 8>(Value)
    If CInt<8>(Value) < Upper Then Print "one comparison"
    Dim As Integer Result = Lower < Value < Upper ' EXPECT: FBL-BOOL-013
    Result = Lower <= Value <> Upper ' EXPECT: FBL-BOOL-013
    Accept(Lower < Value < Upper, Upper) ' EXPECT: FBL-BOOL-013
    Print Lower < Value < Upper; Lower = Value = Upper ' EXPECT: FBL-BOOL-013 FBL-BOOL-013
    Print (Lower < Value) < Upper
    Accept(Lower < Value, Value < Upper)
    If Lower < Value AndAlso Value < Upper Then Print "two comparisons"
    Result = Lower < _
        Value < Upper ' EXPECT: FBL-BOOL-013
    Result = CInt<8>(Value) < _
        Upper < Lower ' EXPECT: FBL-BOOL-013
    Result = (Lower < _
        Value) < Upper
    Print "literal < punctuation >"
End Sub

Function CheckReturn(ByVal Lower As Integer, ByVal Value As Integer, ByVal Upper As Integer) As Integer
    Return Lower < Value < Upper ' EXPECT: FBL-BOOL-013
End Function

Sub StringChains(ByRef FirstValue As String, ByRef SecondValue As String)
    Print "first" < SecondValue < 1 ' EXPECT: FBL-BOOL-013
    Print ("first" < SecondValue) < 1
End Sub

' end of test_chained_comparisons.bas
