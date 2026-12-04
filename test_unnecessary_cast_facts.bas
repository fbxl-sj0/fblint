' Project: fb-linter native conversion tests
' File: test_unnecessary_cast_facts.bas
' Purpose: Exercise native cast and expression-use queries in a small driver.
' Responsibilities: Original sites, copied-value controls, budgets and epochs.
' This file intentionally does NOT manufacture valid compiler evidence.
#lang "fb"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = FBLINT_TEST_SYMBOL_LIMIT
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = FBLINT_TEST_PARAMETER_LIMIT
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = FBLINT_TEST_INTEGER_LIMIT
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = FBLINT_TEST_PARAM_CLASS
Const DECIMAL_RADIX As Integer = 10
#include "src/fb_linter_semantic_wire.bi"
#include "src/fb_linter_semantic_schema20.bi"
#include "src/fb_linter_semantic_schema27.bi"
#include "src/fb_linter_semantic_expression_uses.bi"
#include "src/fb_linter_unnecessary_cast_facts.bi"
Dim As String ModelPath = Command(1), FailureText, LatestTypes()
Dim As LongInt CanonicalIds(), WorkLeft = 1000000
Dim As ULongInt UseEpoch
Dim As UByte Uses()
Sub RequireGuard(ByVal Passed As Integer, ByVal LabelText As String, ByRef Checks As Integer)
    If Passed = 0 Then Print "FAILED guard: "; LabelText: End 2
    Checks += 1
End Sub
If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then
    Print "FAILED model: "; Schema27Failure: End 1
End If
If SemanticExpressionUsesInit(Uses(), UseEpoch, WorkLeft, FailureText) = 0 Then
    Print "FAILED uses: "; FailureText: End 1
End If
Dim As LongInt RowIndex = Schema27First("EX")
If Command(2) = "guards" Then
    Dim As SemanticExpressionFact Fact, Child, EmptyFact
    Dim As Integer Eligible, Preserves, Checks, HasUse
    Dim As LongInt RootRow = Schema27First("H"), QueryRow = Schema27First("K")
    Dim As SemanticExpressionFact NativeUse, QueryInput
    Do While RootRow > 0 AndAlso Schema27Value(RootRow, 5) <> "source-expression"
        RootRow = Schema27Rows(RootRow).NextTag
    Loop
    RequireGuard (RootRow > 0 AndAlso SemanticExpressionRead(Schema27Number(RootRow, 4), NativeUse)), "native use root", Checks
    RequireGuard (SemanticExpressionHasUse(NativeUse, Uses(), UseEpoch, HasUse, WorkLeft, FailureText) AndAlso HasUse), "positive native use", Checks
    Do While QueryRow > 0 AndAlso Schema27Value(QueryRow, 3) <> "size-query-operand"
        QueryRow = Schema27Rows(QueryRow).NextTag
    Loop
    RequireGuard (QueryRow > 0 AndAlso SemanticExpressionRead(Schema27Number(QueryRow, 4), QueryInput)), "native size-query input", Checks
    ' This control's input has no native node root. Keep it out of the
    ' positive index without turning absent membership into a dead-code proof.
    RequireGuard (SemanticExpressionHasUse(QueryInput, Uses(), UseEpoch, HasUse, WorkLeft, FailureText) AndAlso HasUse = 0), "size query not seeded", Checks
    Do While RowIndex > 0
        RequireGuard UnnecessaryCastEligible(RowIndex, UseEpoch, Eligible, Fact, WorkLeft, FailureText), "native query", Checks
        If Eligible Then Exit Do
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RequireGuard (RowIndex > 0), "positive native cast", Checks
    RequireGuard SemanticExpressionRead(Schema27Number(RowIndex, 4), Child), "original cast input", Checks
    RequireGuard (SemanticValueCastPreservesStorage(Fact, Child, Preserves, FailureText) AndAlso Preserves), "native storage", Checks
    Dim As SemanticExpressionFact Changed = Child
    Changed.ClassId += 1
    RequireGuard (SemanticValueCastPreservesStorage(Fact, Changed, Preserves, FailureText) AndAlso Preserves = 0), "different result shape", Checks
    Changed = Child: Changed.SymbolId += 1
    RequireGuard (SemanticValueCastPreservesStorage(Fact, Changed, Preserves, FailureText) AndAlso Preserves = 0), "different storage symbol", Checks
    Changed = Child: Changed.Dtype Xor= 512
    RequireGuard (SemanticValueCastPreservesStorage(Fact, Changed, Preserves, FailureText) AndAlso Preserves = 0), "different constness", Checks
    Changed = Child: Changed.SubtypeId += 1
    RequireGuard (SemanticValueCastPreservesStorage(Fact, Changed, Preserves, FailureText) AndAlso Preserves = 0), "different nominal type", Checks
    Changed = Child: Changed.StorageBytes += 1
    RequireGuard (SemanticValueCastPreservesStorage(Fact, Changed, Preserves, FailureText) AndAlso Preserves = 0), "different native width", Checks
    Changed = Child: Changed.Epoch = 0
    RequireGuard (SemanticValueCastPreservesStorage(Fact, Changed, Preserves, FailureText) = 0 AndAlso Preserves = 0), "stale input", Checks
    Dim As LongInt BadBudgets(0 To 2) = {0, -1, &h8000000000000000ll}
    For Slot As Integer = 0 To 2
        WorkLeft = BadBudgets(Slot)
        RequireGuard (UnnecessaryCastEligible(RowIndex, UseEpoch, Eligible, Changed, WorkLeft, FailureText) = 0 AndAlso _
            Eligible = 0 AndAlso WorkLeft = BadBudgets(Slot)), "cast budget", Checks
        RequireGuard (SemanticExpressionHasUse(Fact, Uses(), UseEpoch, HasUse, WorkLeft, FailureText) = 0 AndAlso _
            HasUse = 0 AndAlso WorkLeft = BadBudgets(Slot)), "use budget", Checks
    Next Slot
    WorkLeft = 1000000
    RequireGuard (UnnecessaryCastEligible(0, UseEpoch, Eligible, Changed, WorkLeft, FailureText) = 0), "invalid cast row", Checks
    RequireGuard (UnnecessaryCastEligible(Schema27First("M"), UseEpoch, Eligible, Changed, WorkLeft, FailureText) = 0), "wrong row family", Checks
    RequireGuard (UnnecessaryCastEligible(RowIndex, UseEpoch + 1, Eligible, Changed, WorkLeft, FailureText) = 0), "stale native epoch", Checks
    RequireGuard (SemanticExpressionHasUse(EmptyFact, Uses(), UseEpoch, HasUse, WorkLeft, FailureText) = 0), "empty use handle", Checks
    ReDim Uses(0 To 1)
    RequireGuard (SemanticExpressionHasUse(Fact, Uses(), UseEpoch, HasUse, WorkLeft, FailureText) = 0 AndAlso HasUse = 0), "invalid use scratch", Checks
    WorkLeft = 0
    RequireGuard (SemanticExpressionUsesInit(Uses(), UseEpoch, WorkLeft, FailureText) = 0 AndAlso UseEpoch = 0 AndAlso WorkLeft = 0), "initialization budget", Checks
    WorkLeft = 1000000
    RequireGuard SemanticExpressionUsesInit(Uses(), UseEpoch, WorkLeft, FailureText), "rebuild native uses", Checks
    ResetSchema27Facts
    RequireGuard (UnnecessaryCastEligible(RowIndex, UseEpoch, Eligible, Changed, WorkLeft, FailureText) = 0 AndAlso Eligible = 0), "reset invalidation", Checks
    Print "UNNECESSARY_CAST_GUARDS=passed; checks="; Checks
    End 0
End If
Do While RowIndex > 0
    Dim As Integer Eligible
    Dim As SemanticExpressionFact Fact
    If UnnecessaryCastEligible(RowIndex, UseEpoch, Eligible, Fact, WorkLeft, FailureText) = 0 Then
        Print "FAILED policy: "; FailureText: End 1
    End If
    If Eligible Then
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then Print "FAILED origin: "; Fact.Identity: End 1
        Print Origin.Path; Chr(9); Origin.LineNumber; Chr(9); Origin.ColumnNumber
    End If
    RowIndex = Schema27Rows(RowIndex).NextTag
Loop
End 0
' end of test_unnecessary_cast_facts.bas
