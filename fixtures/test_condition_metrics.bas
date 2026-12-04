' Project: fb-linter regression tests
' File: test_condition_metrics.bas
' Purpose: Exercise compiler-owned Boolean condition complexity.
' Responsibilities: Nested clauses, continuations and non-logical controls.
' This file intentionally does NOT infer operator meaning from its spelling.
#Lang "fb"

#Define SixClauses(a, b, c, d, e, f) (((a) AndAlso (b)) OrElse ((c) AndAlso (d)) OrElse ((e) AndAlso (f)))
#Define EagerPair(a, b) ((a) And (b))
#Include Once "test_condition_metrics.bi"

Function Predicate(ByVal ResultValue As Boolean) As Boolean
    Return ResultValue
End Function

Type FlagValue
    Value As Boolean
End Type

Operator And(ByRef FirstValue As FlagValue, ByRef SecondValue As FlagValue) As Boolean
    Return FirstValue.Value AndAlso SecondValue.Value
End Operator

Sub GroupedClauses(ByVal A As Boolean, ByVal B As Boolean, ByVal C As Boolean, _
    ByVal D As Boolean, ByVal E As Boolean, ByVal F As Boolean)
    If (A AndAlso (B OrElse C)) OrElse (D AndAlso (E OrElse F)) Then ' EXPECT-CLAUSES: 6
        Print "grouped"
    End If
    If A And B And C And D And E And F Then ' EXPECT-CLAUSES: 6; EXPECT-EAGER: 5
        Print "eager Boolean"
    End If
    If A AndAlso _
        B AndAlso C AndAlso D AndAlso E AndAlso F Then ' EXPECT-CLAUSES: 6; EXPECT-LINE-OFFSET: -1
        Print "continued"
    End If
    If A Then
        Print "one clause"
    ElseIf (B OrElse C) AndAlso (D OrElse E OrElse F) Then ' EXPECT-CLAUSES: 5
        Print "nested ElseIf"
    End If
    If SixClauses(A, B, C, D, E, F) Then ' EXPECT-CLAUSES: 6; EXPECT-METRIC-COLUMN: 8
        Print "macro condition"
    End If
    If Predicate(SixClauses(A, B, C, D, E, F)) Then ' NEGATIVE: call is one clause
        Print "call atom"
    End If
    If Not (A AndAlso B AndAlso C AndAlso D AndAlso E AndAlso F) Then ' NEGATIVE: NOT is one clause
        Print "not atom"
    End If
    If CBool(A AndAlso B AndAlso C AndAlso D AndAlso E AndAlso F) Then ' NEGATIVE: cast is one clause
        Print "cast atom"
    End If
    If (A AndAlso B AndAlso C AndAlso D AndAlso E AndAlso F) = True Then ' NEGATIVE: comparison is one clause
        Print "comparison atom"
    End If
    If Predicate(SixClauses(A, B, C, D, E, F)) AndAlso A AndAlso B AndAlso C AndAlso D AndAlso E Then ' EXPECT-CLAUSES: 6; EXPECT-METRIC-ANCHOR
        Print "call and five clauses"
    End If
    If A And Predicate(B) Then ' EXPECT-CLAUSES: 2; NEGATIVE-EAGER: RHS call effects are unknown
        Print "eager call"
    End If
    If Predicate(A) And B Then ' EXPECT-CLAUSES: 2; EXPECT-EAGER: 1
        Print "left call remains evaluated"
    End If
    If A And (Not B Or C) Then ' EXPECT-CLAUSES: 3; EXPECT-EAGER: 2
        Print "pure compound RHS"
    End If
    If EagerPair(A, B) Then ' EXPECT-CLAUSES: 2; EXPECT-EAGER: 1; EXPECT-METRIC-COLUMN: 8; EXPECT-EAGER-ANCHOR
        Print "expanded eager operator"
    End If
#Ifdef __FB_WIN32__
    If A AndAlso B AndAlso C AndAlso D AndAlso E AndAlso F Then ' EXPECT-WINDOWS: 6
        Print "selected Windows condition"
    End If
#Else
    If A AndAlso B AndAlso C AndAlso D AndAlso E Then ' EXPECT-LINUX: 5
        Print "selected Linux condition"
    End If
#EndIf
End Sub

Sub BitMasks(ByVal A As Integer, ByVal B As Integer, ByVal C As Integer, _
    ByVal D As Integer, ByVal E As Integer, ByVal F As Integer)
    If A And B And C And D And E And F Then
        Print "integer bit masks are not six Boolean clauses"
    End If
    If (A > 0) And (B > 0) And (C > 0) And (D > 0) And (E > 0) And (F > 0) Then ' EXPECT-CLAUSES: 6; EXPECT-EAGER: 5
        Print "Boolean-valued comparisons"
    End If
    If A AndAlso B AndAlso C AndAlso D AndAlso E AndAlso F Then ' EXPECT-CLAUSES: 6
        Print "integer truth tests"
    End If
    If (A > 0) And (B \ C > 0) Then ' EXPECT-CLAUSES: 2; NEGATIVE-EAGER: integer division can trap
        Print "possibly trapping RHS"
    End If
End Sub

Sub OverloadedCondition(ByVal A As Boolean, ByVal B As Boolean, ByVal C As Boolean, _
    ByVal D As Boolean, ByVal E As Boolean)
    Dim As FlagValue FirstValue = (False)
    Dim As FlagValue SecondValue = (True)
    If (FirstValue And SecondValue) AndAlso A AndAlso B AndAlso C AndAlso D AndAlso E Then ' EXPECT-CLAUSES: 6
        Print "overloaded atom and five clauses"
    End If
    Dim As Boolean Flags(0 To 1)
    If A And Flags(0) Then ' EXPECT-CLAUSES: 2; NEGATIVE-EAGER: array evaluation is not proven safe
        Print "array RHS"
    End If
End Sub

Sub UnsafeRightSides(ByVal A As Boolean, ByVal FloatValue As Double, ByVal TextValue As String)
    Dim As Boolean Ptr FlagPointer = 0
    If A And (FloatValue > 0.0) Then Print "runtime floating-point comparison" ' EXPECT-CLAUSES: 2
    If A And (TextValue = "value") Then Print "runtime string comparison" ' EXPECT-CLAUSES: 2
    If A And *FlagPointer Then Print "pointer dereference" ' EXPECT-CLAUSES: 2
End Sub

GroupedClauses(0, 0, 0, 0, 0, 0)
BitMasks(0, 0, 1, 0, 0, 0)
OverloadedCondition(False, False, False, False, False)
IncludedCondition(False, False, False, False, False, False)
Print "condition metric fixture executed"
' end of test_condition_metrics.bas
