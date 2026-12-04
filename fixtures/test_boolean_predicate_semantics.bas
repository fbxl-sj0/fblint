' Project: fb-linter regression tests
' File: test_boolean_predicate_semantics.bas
' Purpose: Verify bound predicate values and explicit logical grouping.
' Responsibilities: Selected promotions, Boolean types, effects and macro sites.
' This file intentionally does NOT execute the reviewed conditions.
#lang "fb"
Const FirstValue As Integer = 1
Const SecondValue As Integer = 2
#Define NegatedCheck(ValueArg) Not ValueArg = 1
Sub ReviewPredicates(ByVal ready As Boolean, ByVal other As Boolean, ByVal third As Boolean, _
    ByVal count As Integer, ByVal otherCount As Integer, ByVal flags As UInteger)
    If ready = 1 Then Print "flag" ' EXPECT: FBL-BOOL-004
    If 1 = CBool(count) Then Print "flag" ' EXPECT: FBL-BOOL-004
    If otherCount = 1 Then Print "integer state"
    If ready = True Then Print "normalized truth"
    If Not count = 1 Then Print "negation" ' EXPECT: FBL-BOOL-006
    If Not (count = 1) Then Print "grouped comparison"
    If (Not count) = 1 Then Print "grouped integer complement"
    If NegatedCheck(count) Then Print "macro negation" ' EXPECT: FBL-BOOL-006
    If ready And other Or third Then Print "mixed" ' EXPECT: FBL-BOOL-026
    If ready And other Or third And ready Then Print "mixed once" ' EXPECT: FBL-BOOL-026
    If (count = 1) And (count <> 2) Or (count = 3) Then Print "predicate grouping" ' EXPECT: FBL-BOOL-026
    If (ready And other) Or third Then Print "explicit grouping"
    If ready And (other Or third) Then Print "explicit grouping"
    If (flags And 1 Or 2) <> 0 Then Print "integer masks"
    If (count = 1) Or 4 Then Print "constant term" ' EXPECT: FBL-BOOL-011
    If (count = 1) OrElse CUInt(-1) Then Print "constant term" ' EXPECT: FBL-BOOL-011
    If (count = 1) Or 0 Then Print "zero term"
    If (count = 1) Or CUByte(256) Then Print "selected zero"
    If (count <> FirstValue) Or (count <> SecondValue) Then Print "conflicting exclusions" ' EXPECT: FBL-BOOL-012
    If (count = FirstValue) AndAlso (count = SecondValue) Then Print "conflicting alternatives" ' EXPECT: FBL-BOOL-012
    If (count = FirstValue) And (count = SecondValue) Then Print "conflicting alternatives" ' EXPECT: FBL-BOOL-012
    If (count = FirstValue) Or (count = SecondValue) Then Print "alternatives"
    If (count <> FirstValue) And (count <> SecondValue) Then Print "exclusions"
    If (count = FirstValue) And (otherCount = SecondValue) Then Print "different bindings"
    If (flags = -1) And (flags = CUInt(-1)) Then Print "same selected unsigned value"
    Dim As Double realValue
    If (realValue = 1) And (realValue = 2) Then Print "floating comparison"
    Dim elements(0 To 2) As Integer
    If (elements(0) = 1) And (elements(0) = 2) Then Print "indexed values"
End Sub
Sub SimilarNames()
    Dim ready As Integer
    Dim boolValue As Integer
    If ready = 1 Then Print "integer"
    If boolValue = 1 Then Print "integer"
End Sub
Type ComparedValue
    payload As Integer
End Type
Operator = (ByRef leftValue As ComparedValue, ByRef rightValue As ComparedValue) As Boolean
    Return leftValue.payload = rightValue.payload
End Operator
Sub OverloadedComparison(ByRef leftValue As ComparedValue, ByRef rightValue As ComparedValue)
    If Not leftValue = rightValue Then Print "selected operator"
End Sub
Dim Shared sharedCount As Integer
Sub UnstableStorage(ByRef borrowed As Integer)
    Static retained As Integer
    If (sharedCount = 1) And (sharedCount = 2) Then Print "shared observations"
    If (retained = 1) And (retained = 2) Then Print "retained observations"
    If (borrowed = 1) And (borrowed = 2) Then Print "aliased observations"
End Sub
#If 0
    If Not undefinedValue = 1 Then Print "inactive"
#EndIf
' end of test_boolean_predicate_semantics.bas
