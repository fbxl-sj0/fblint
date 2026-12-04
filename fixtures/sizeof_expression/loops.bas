' Project: fb-linter size loop controls
' File: loops.bas
' Purpose: Retain comparisons nested inside written loop predicates.
' Responsibilities: Unary, cast, call and native FOR predicate ancestry.
' This file intentionally does NOT execute its loop bounds.
Function TestPredicate(ByVal predicate As Integer) As Integer
    Return predicate
End Function
Sub Cases(ByVal count As Integer)
    Dim values(0 To 3) As Integer
    Dim sizeValue As Integer
    sizeValue = SizeOf(@values(0)) ' quiet-address-of-element
    While Not (count < SizeOf(values)) ' warn-negated-predicate
        Exit While
    Wend
    Do While CInt(count < SizeOf(values)) ' warn-cast-predicate
        Exit Do
    Loop
    While TestPredicate(count < SizeOf(values)) ' warn-call-argument-predicate
        Exit While
    Wend
    For count = 0 To TestPredicate(0 < SizeOf(values)) ' warn-for-limit-predicate
        Exit For
    Next count
    Do
        Exit Do
    Loop Until TestPredicate(SizeOf(values) > count) ' warn-post-test-call-predicate
    While count < TestPredicate(SizeOf(values)) ' quiet-size-passed-through-integer-call
        Exit While
    Wend
End Sub
' end of loops.bas
