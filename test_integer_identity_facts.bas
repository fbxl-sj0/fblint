' Project: fb-linter integer identity tests
' File: test_integer_identity_facts.bas
' Purpose: Exercise the production policy without rebuilding the whole linter.
' Responsibilities: Native acceptance, exact policy sites and bounded query guards.
' This file intentionally does NOT duplicate the semantic reader or parse BASIC.
#lang "fb"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = FBLINT_TEST_SYMBOL_LIMIT
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = FBLINT_TEST_PARAMETER_LIMIT
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = FBLINT_TEST_INTEGER_LIMIT
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = FBLINT_TEST_PARAM_CLASS
Const DECIMAL_RADIX As Integer = 10
#include "src/fb_linter_semantic_wire.bi"
#include "src/fb_linter_semantic_schema20.bi"
#include "src/fb_linter_semantic_schema27.bi"
#include "src/fb_linter_integer_identity_facts.bi"

Dim As String ModelPath = Command(1), FailureText
Dim As String LatestTypes()
Dim As LongInt CanonicalIds(), WorkLeft = 1000000
Dim As UByte References(), ConstantStates()
Dim As ULongInt ReferenceEpoch, ConstantEpoch
Dim As Integer GuardChecks
Sub RequireGuard(ByVal Passed As Integer, ByVal LabelText As String, ByRef Checks As Integer)
    If Passed = 0 Then Print "FAILED guard: "; LabelText: End 2
    Checks += 1
End Sub
If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then
    Print "FAILED model: "; Schema27Failure: End 1
End If
If SemanticValueReferenceUses(References(), ReferenceEpoch, WorkLeft, FailureText) = 0 OrElse _
   SemanticConstantContextInit(ConstantStates(), ConstantEpoch, WorkLeft, FailureText) = 0 Then
    Print "FAILED context: "; FailureText: End 1
End If
If Command(2) = "guards" Then
    Dim As LongInt GuardRow = Schema27First("EX")
    Dim As Integer Eligible
    Dim As SemanticExpressionFact Fact
    Do While GuardRow > 0
        If IntegerIdentityEligible(GuardRow, References(), ReferenceEpoch, ConstantStates(), ConstantEpoch, _
            Eligible, Fact, WorkLeft, FailureText) = 0 Then Print "FAILED control: "; FailureText: End 2
        If Eligible Then Exit Do
        GuardRow = Schema27Rows(GuardRow).NextTag
    Loop
    RequireGuard (GuardRow > 0), "positive native control", GuardChecks
    Dim As SemanticExpressionOperation Operation
    RequireGuard SemanticExpressionGetOperation(Fact, Operation), "control ownership", GuardChecks
    Dim As ULongInt SavedConstantEpoch = ConstantEpoch, SavedReferenceEpoch = ReferenceEpoch
    Dim As Integer Pure, Materialized, Safe
    Dim As SemanticExpressionFact NextFact, StaleFact = Fact
    Dim As LongInt BadBudgets(0 To 2) = {0, -1, &h8000000000000000ll}
    For Slot As Integer = 0 To 2
        WorkLeft = BadBudgets(Slot)
        RequireGuard (IntegerIdentityEligible(GuardRow, References(), ReferenceEpoch, ConstantStates(), ConstantEpoch, _
            Eligible, Fact, WorkLeft, FailureText) = 0 AndAlso Eligible = 0 AndAlso WorkLeft = BadBudgets(Slot)), "identity budget", GuardChecks
        WorkLeft = BadBudgets(Slot)
        RequireGuard (SemanticValueReferenceUses(References(), ReferenceEpoch, WorkLeft, FailureText) = 0 AndAlso _
            ReferenceEpoch = 0 AndAlso WorkLeft = BadBudgets(Slot)), "reference build budget", GuardChecks
        ReferenceEpoch = SavedReferenceEpoch
        WorkLeft = BadBudgets(Slot)
        RequireGuard (SemanticConstantContextInit(ConstantStates(), ConstantEpoch, WorkLeft, FailureText) = 0 AndAlso _
            ConstantEpoch = 0 AndAlso WorkLeft = BadBudgets(Slot)), "constant build budget", GuardChecks
        ConstantEpoch = SavedConstantEpoch
        WorkLeft = BadBudgets(Slot)
        RequireGuard (SemanticConstantPure(Operation.OriginalRight, ConstantStates(), ConstantEpoch, Pure, WorkLeft, FailureText) = 0 AndAlso _
            Pure = 0 AndAlso ConstantEpoch = 0 AndAlso WorkLeft = BadBudgets(Slot)), "constant query budget", GuardChecks
        ConstantEpoch = SavedConstantEpoch
        WorkLeft = BadBudgets(Slot)
        RequireGuard (SemanticValueTransparentChild(Operation.Result, NextFact, WorkLeft, FailureText) = 0 AndAlso _
            NextFact.Identity = 0 AndAlso WorkLeft = BadBudgets(Slot)), "wrapper budget", GuardChecks
        WorkLeft = BadBudgets(Slot)
        RequireGuard (SemanticValueReplacementPreservesContext(Operation.Result, Operation.OriginalLeft, References(), ReferenceEpoch, _
            Safe, WorkLeft, FailureText) = 0 AndAlso Safe = 0 AndAlso WorkLeft = BadBudgets(Slot)), "replacement budget", GuardChecks
    Next Slot
    WorkLeft = 1000000
    RequireGuard (IntegerIdentityEligible(0, References(), ReferenceEpoch, ConstantStates(), ConstantEpoch, _
        Eligible, Fact, WorkLeft, FailureText) = 0 AndAlso Eligible = 0), "invalid row", GuardChecks
    RequireGuard (IntegerIdentityEligible(GuardRow, References(), 0, ConstantStates(), ConstantEpoch, _
        Eligible, Fact, WorkLeft, FailureText) = 0 AndAlso Eligible = 0), "zero reference epoch", GuardChecks
    ConstantEpoch = 0
    RequireGuard (IntegerIdentityEligible(GuardRow, References(), ReferenceEpoch, ConstantStates(), ConstantEpoch, _
        Eligible, Fact, WorkLeft, FailureText) = 0 AndAlso Eligible = 0), "zero constant epoch", GuardChecks
    ConstantEpoch = SavedConstantEpoch + 1
    RequireGuard (SemanticConstantPure(Operation.OriginalRight, ConstantStates(), ConstantEpoch, Pure, WorkLeft, FailureText) = 0 AndAlso _
        Pure = 0 AndAlso ConstantEpoch = 0), "stale constant epoch", GuardChecks
    ConstantEpoch = SavedConstantEpoch
    StaleFact.Epoch = 0
    RequireGuard (SemanticConstantPure(StaleFact, ConstantStates(), ConstantEpoch, Pure, WorkLeft, FailureText) = 0 AndAlso _
        Pure = 0 AndAlso ConstantEpoch = 0), "stale expression handle", GuardChecks
    Dim As UByte BadStates()
    ReDim BadStates(0 To Schema27RowCount + 1)
    ConstantEpoch = SavedConstantEpoch
    RequireGuard (SemanticConstantPure(Operation.OriginalRight, BadStates(), ConstantEpoch, Pure, WorkLeft, FailureText) = 0 AndAlso _
        Pure = 0 AndAlso ConstantEpoch = 0), "constant upper bound", GuardChecks
    ReDim BadStates(1 To Schema27RowCount)
    ConstantEpoch = SavedConstantEpoch
    RequireGuard (SemanticConstantPure(Operation.OriginalRight, BadStates(), ConstantEpoch, Pure, WorkLeft, FailureText) = 0 AndAlso _
        Pure = 0 AndAlso ConstantEpoch = 0), "constant lower bound", GuardChecks
    Dim As UByte BadReferences()
    ReDim BadReferences(0 To Schema27RowCount \ 8 + 1)
    RequireGuard (SemanticValueReplacementPreservesContext(Operation.Result, Operation.OriginalLeft, BadReferences(), ReferenceEpoch, _
        Safe, WorkLeft, FailureText) = 0 AndAlso Safe = 0), "reference upper bound", GuardChecks
    ReDim BadReferences(1 To Schema27RowCount \ 8)
    RequireGuard (SemanticValueReplacementPreservesContext(Operation.Result, Operation.OriginalLeft, BadReferences(), ReferenceEpoch, _
        Safe, WorkLeft, FailureText) = 0 AndAlso Safe = 0), "reference lower bound", GuardChecks
    ConstantEpoch = SavedConstantEpoch
    RequireGuard (SemanticConstantPure(Operation.OriginalRight, ConstantStates(), ConstantEpoch, Pure, WorkLeft, FailureText) <> 0 AndAlso Pure), _
        "reusable positive constant", GuardChecks
    Dim As LongInt SpentBefore = WorkLeft
    RequireGuard (SemanticConstantPure(Operation.OriginalRight, ConstantStates(), ConstantEpoch, Pure, WorkLeft, FailureText) <> 0 AndAlso _
        Pure AndAlso WorkLeft < SpentBefore), "bounded cached query", GuardChecks
    ResetSchema27Facts
    RequireGuard (SemanticConstantPure(Operation.OriginalRight, ConstantStates(), ConstantEpoch, Pure, WorkLeft, FailureText) = 0 AndAlso _
        Pure = 0 AndAlso ConstantEpoch = 0), "reset invalidation", GuardChecks
    Print "INTEGER_IDENTITY_GUARDS=passed; checks="; GuardChecks
    End 0
End If
Dim As LongInt RowIndex = Schema27First("EX")
Do While RowIndex > 0
    Dim As Integer Eligible
    Dim As SemanticExpressionFact Fact
    If IntegerIdentityEligible(RowIndex, References(), ReferenceEpoch, ConstantStates(), ConstantEpoch, _
        Eligible, Fact, WorkLeft, FailureText) = 0 Then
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
End 0
' end of test_integer_identity_facts.bas
