' Project: fb-linter regression fixtures
' File: test_suspicious_grouping_variadic.bas
' Purpose: Review related operations containing selected Cdecl variadic calls.
' Responsibilities: Fixed slots, ordered tails, original types and quiet controls.
' This file intentionally does NOT execute foreign calls or infer replacements.
#Lang "fb"

Type VariadicPoint
    x As Double
    y As Double
End Type

Declare Function ReadVariadic CDecl(ByVal anchor As Double, ...) As Double
Declare Function ReadOther CDecl(ByVal anchor As Double, ...) As Double
Declare Function ReadFixed CDecl(ByVal anchor As Double) As Double

Sub Inputs(ByRef s1 As VariadicPoint, ByRef s2 As VariadicPoint, _
    ByVal callee As Function CDecl(ByVal As Double, ...) As Double)
    Dim As Double productValue
    productValue = ReadVariadic(0.0, s1.x) * ReadVariadic(0.0, s2.x) + ReadVariadic(0.0, s1.y) * ReadVariadic(0.0, s1.y) ' SITE: ReadVariadic(0.0, s1.y) * ReadVariadic(0.0, s1.y)|*
    productValue = ReadVariadic(0.0, s1.x, 7.0, 9.0) * ReadVariadic(0.0, s2.x, 7.0, 9.0) + ReadVariadic(0.0, s1.y, 7.0, 9.0) * ReadVariadic(0.0, s1.y, 7.0, 9.0) ' SITE: ReadVariadic(0.0, s1.y, 7.0, 9.0) * ReadVariadic(0.0, s1.y, 7.0, 9.0)|*
    productValue = ReadVariadic(s1.x) * ReadVariadic(s2.x) + ReadVariadic(s1.y) * ReadVariadic(s1.y) ' SITE: ReadVariadic(s1.y) * ReadVariadic(s1.y)|*
    productValue = callee(0.0, s1.x, 7.0) * callee(0.0, s2.x, 7.0) + callee(0.0, s1.y, 7.0) * callee(0.0, s1.y, 7.0) ' SITE: callee(0.0, s1.y, 7.0) * callee(0.0, s1.y, 7.0)|*
    productValue = ReadVariadic(0.0, ReadFixed(s1.x), 7.0) * ReadVariadic(0.0, ReadFixed(s2.x), 7.0) + ReadVariadic(0.0, ReadFixed(s1.y), 7.0) * ReadVariadic(0.0, ReadFixed(s1.y), 7.0) ' SITE: ReadVariadic(0.0, ReadFixed(s1.y), 7.0) * ReadVariadic(0.0, ReadFixed(s1.y), 7.0)|*
    ' Changing tail order, arity, original input type or selected target does
    ' not establish the same operand shape, even when promotion is identical.
    productValue = ReadVariadic(0.0, s1.x, 7.0, 9.0) * ReadVariadic(0.0, s2.x, 7.0, 9.0) + ReadVariadic(0.0, s1.y, 9.0, 7.0) * ReadVariadic(0.0, s1.y, 7.0, 9.0)
    productValue = ReadVariadic(0.0, s1.x) * ReadVariadic(0.0, s2.x) + ReadVariadic(0.0, s1.y, 7.0) * ReadVariadic(0.0, s1.y)
    productValue = ReadVariadic(0.0, s1.x) * ReadVariadic(0.0, s2.x) + ReadVariadic(0.0, CSng(s1.y)) * ReadVariadic(0.0, s1.y)
    productValue = ReadVariadic(0.0, s1.x) * ReadVariadic(0.0, s2.x) + ReadOther(0.0, s1.y) * ReadVariadic(0.0, s1.y)
    productValue = ReadVariadic(0.0, s1.x) * ReadVariadic(0.0, s2.x) + ReadVariadic(0.0, s1.y) * ReadVariadic(0.0, s2.y)
End Sub

' end of test_suspicious_grouping_variadic.bas
