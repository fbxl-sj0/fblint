' Project: fb-linter logical-expression regression fixtures
' File: test_chained_semantics.bas
' Purpose: Verify native association, component boundaries and operator kinds.
' Responsibilities: Long components, nested groups, casts and overload controls.
' This file intentionally does NOT execute the deliberately misleading chains.

Type OrderedValue
    Value As Integer
End Type

Operator <(ByRef LeftValue As OrderedValue, ByRef RightValue As OrderedValue) As Integer
    Return LeftValue.Value < RightValue.Value
End Operator

Sub CheckComponents(ByVal A As Integer, ByVal B As Integer, ByVal C As Integer, ByVal D As Integer)
    Print A < B < C < D ' EXPECT: second <
    Print A < B = C < D ' EXPECT: =
    Print (A < B < C) < D ' EXPECT: inner second <
    Print A < (B < C < D) ' EXPECT: inner second <
    Print (A < B) = (C < D)
    Print CInt(A < B) < C
    Print A < CInt(B < C)
    Print A < B AndAlso C < D
    Print A < B; C < D
    Dim As OrderedValue FirstValue, SecondValue
    Print FirstValue < SecondValue < 1
End Sub

' end of test_chained_semantics.bas
