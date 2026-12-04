' Project: fb-linter integer rounding tests
' File: test_integer_rounding_facts.bas
' Purpose: Exercise the production policy without rebuilding the whole linter.
' Responsibilities: Native acceptance, exact policy sites and bounded queries.
' This file intentionally does NOT implement another semantic reader or source parser.
#lang "fb"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = FBLINT_TEST_SYMBOL_LIMIT
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = FBLINT_TEST_PARAMETER_LIMIT
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = FBLINT_TEST_INTEGER_LIMIT
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = FBLINT_TEST_PARAM_CLASS
Const DECIMAL_RADIX As Integer = 10
#include "src/fb_linter_semantic_wire.bi"
#include "src/fb_linter_semantic_schema20.bi"
#include "src/fb_linter_semantic_schema27.bi"
#include "src/fb_linter_integer_rounding_facts.bi"

Dim As String ModelPath = Command(1)
Dim As String LatestTypes()
Dim As LongInt CanonicalIds()
Dim As LongInt WorkLeft = 1000000
Dim As UByte References()
Dim As ULongInt ReferenceEpoch
Dim As String FailureText
If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then
    Print "FAILED model: "; Schema27Failure: End 1
End If
If SemanticValueReferenceUses(References(), ReferenceEpoch, WorkLeft, FailureText) = 0 Then
    Print "FAILED context: "; FailureText: End 1
End If
If Command(2) = "guards" Then
    Dim As LongInt GuardRow = Schema27First("EX")
    Dim As Integer Eligible
    Dim As SemanticExpressionFact Fact
    Do While GuardRow > 0
        If IntegerRoundingEligible(GuardRow, References(), ReferenceEpoch, Eligible, Fact, WorkLeft, FailureText) = 0 Then End 2
        If Eligible Then Exit Do
        GuardRow = Schema27Rows(GuardRow).NextTag
    Loop
    If GuardRow = 0 Then Print "FAILED missing guard control": End 3
    If IntegerRoundingEligible(GuardRow, References(), 0, Eligible, Fact, WorkLeft, FailureText) <> 0 OrElse Eligible <> 0 Then End 4
    If IntegerRoundingEligible(GuardRow, References(), ReferenceEpoch + 1, Eligible, Fact, WorkLeft, FailureText) <> 0 OrElse Eligible <> 0 Then End 5
    If IntegerRoundingEligible(0, References(), ReferenceEpoch, Eligible, Fact, WorkLeft, FailureText) <> 0 OrElse Eligible <> 0 Then End 6
    Dim As UByte BadReferences()
    ReDim BadReferences(0 To Schema27RowCount \ 8 + 1)
    If IntegerRoundingEligible(GuardRow, BadReferences(), ReferenceEpoch, Eligible, Fact, WorkLeft, FailureText) <> 0 OrElse Eligible <> 0 Then End 7
    ReDim BadReferences(1 To Schema27RowCount \ 8)
    If IntegerRoundingEligible(GuardRow, BadReferences(), ReferenceEpoch, Eligible, Fact, WorkLeft, FailureText) <> 0 OrElse Eligible <> 0 Then End 10
    Dim As Integer Materialized
    WorkLeft = 0
    If SemanticValueIsMaterialized(Fact, Materialized, WorkLeft, FailureText) <> 0 OrElse Materialized <> 0 Then End 11
    WorkLeft = 1000000
    Dim As SemanticExpressionFact StaleFact = Fact, NextFact
    StaleFact.Epoch = 0
    If SemanticValueTransparentChild(StaleFact, NextFact, WorkLeft, FailureText) <> 0 OrElse NextFact.Identity <> 0 Then End 12
    Dim As UByte RepeatedReferences()
    Dim As ULongInt RepeatedEpoch
    If SemanticValueReferenceUses(RepeatedReferences(), RepeatedEpoch, WorkLeft, FailureText) = 0 OrElse RepeatedEpoch <> ReferenceEpoch Then End 13
    For Slot As LongInt = 0 To UBound(References)
        If RepeatedReferences(Slot) <> References(Slot) Then End 14
    Next Slot
    Dim As ULongInt SavedEpoch = ReferenceEpoch
    WorkLeft = 0
    If SemanticValueReferenceUses(References(), ReferenceEpoch, WorkLeft, FailureText) <> 0 OrElse ReferenceEpoch <> 0 Then End 8
    ResetSchema27Facts
    If IntegerRoundingEligible(GuardRow, References(), SavedEpoch, Eligible, Fact, WorkLeft, FailureText) <> 0 OrElse Eligible <> 0 Then End 9
    Print "INTEGER_ROUNDING_GUARDS=passed; checks=10"
    End 0
End If
Dim As LongInt RowIndex = Schema27First("EX")
Do While RowIndex > 0
    Dim As Integer Eligible
    Dim As SemanticExpressionFact Fact
    If IntegerRoundingEligible(RowIndex, References(), ReferenceEpoch, Eligible, Fact, WorkLeft, FailureText) = 0 Then
        Print "FAILED policy: "; FailureText: End 1
    End If
    If Eligible Then
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then
            Print "FAILED origin: "; Fact.Identity: End 1
        End If
        Print Origin.Path; Chr(9); Origin.LineNumber; Chr(9); Origin.ColumnNumber
    End If
    RowIndex = Schema27Rows(RowIndex).NextTag
Loop
If WorkLeft < 0 Then Print "FAILED exhausted budget": End 1
End 0
' end of test_integer_rounding_facts.bas
