' Project: fb-linter integer erasing tests
' File: test_integer_erasing_facts.bas
' Purpose: Exercise the production policy before compiling the full product.
' Responsibilities: Accepted native sites, budgets, stale handles and scalar values.
' This file intentionally does NOT reconstruct compiler expression facts.
#lang "fb"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = FBLINT_TEST_SYMBOL_LIMIT
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = FBLINT_TEST_PARAMETER_LIMIT
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = FBLINT_TEST_INTEGER_LIMIT
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = FBLINT_TEST_PARAM_CLASS
Const DECIMAL_RADIX As Integer = 10
#include "src/fb_linter_semantic_wire.bi"
#include "src/fb_linter_semantic_schema20.bi"
#include "src/fb_linter_semantic_schema27.bi"
#include "src/fb_linter_integer_erasing_facts.bi"
Dim As String ModelPath = Command(1), FailureText, LatestTypes()
Dim As LongInt CanonicalIds(), WorkLeft = 1000000
Dim As ULongInt NativeEpoch
Dim As Integer GuardChecks
Sub RequireGuard(ByVal Passed As Integer, ByVal LabelText As String, ByRef Checks As Integer)
    If Passed = 0 Then Print "FAILED guard: "; LabelText: End 2
    Checks += 1
End Sub
If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then
    Print "FAILED model: "; Schema27Failure: End 1
End If
NativeEpoch = Schema27Epoch
If Command(2) = "guards" Then
    Dim As LongInt GuardRow = Schema27First("EX")
    Dim As Integer Eligible
    Dim As SemanticExpressionFact Fact
    Do While GuardRow > 0
        If IntegerErasingEligible(GuardRow, NativeEpoch, Eligible, Fact, WorkLeft, FailureText) = 0 Then _
            Print "FAILED control: "; FailureText: End 2
        If Eligible Then Exit Do
        GuardRow = Schema27Rows(GuardRow).NextTag
    Loop
    RequireGuard (GuardRow > 0), "positive native control", GuardChecks
    Dim As SemanticExpressionOperation Operation
    RequireGuard SemanticExpressionGetOperation(Fact, Operation), "control ownership", GuardChecks
    Dim As SemanticExpressionFact ZeroFact = Operation.SelectedRight
    If SemanticIntegralValueIs(Operation.SelectedLeft, "0") Then ZeroFact = Operation.SelectedLeft
    Dim As LongInt BadBudgets(0 To 2) = {0, -1, &h8000000000000000ll}
    For Slot As Integer = 0 To 2
        WorkLeft = BadBudgets(Slot)
        RequireGuard (IntegerErasingEligible(GuardRow, NativeEpoch, Eligible, Fact, WorkLeft, FailureText) = 0 AndAlso _
            Eligible = 0 AndAlso WorkLeft = BadBudgets(Slot)), "erasing budget", GuardChecks
    Next Slot
    WorkLeft = 1000000
    RequireGuard (IntegerErasingEligible(0, NativeEpoch, Eligible, Fact, WorkLeft, FailureText) = 0 AndAlso Eligible = 0), _
        "invalid row", GuardChecks
    RequireGuard (IntegerErasingEligible(Schema27First("M"), NativeEpoch, Eligible, Fact, WorkLeft, FailureText) = 0 AndAlso Eligible = 0), _
        "wrong row family", GuardChecks
    RequireGuard (IntegerErasingEligible(GuardRow, NativeEpoch + 1, Eligible, Fact, WorkLeft, FailureText) = 0 AndAlso Eligible = 0), _
        "stale epoch", GuardChecks
    RequireGuard (IntegerErasingEligible(GuardRow, 0, Eligible, Fact, WorkLeft, FailureText) = 0 AndAlso Eligible = 0), _
        "zero epoch", GuardChecks
    Dim As SemanticExpressionFact InvalidFact = ZeroFact
    InvalidFact.ClassId = 17
    RequireGuard (SemanticIntegralValueIs(InvalidFact, "0") = 0), "variable is not a native CONST", GuardChecks
    InvalidFact = ZeroFact: InvalidFact.Epoch = 0
    RequireGuard (SemanticIntegralValueIs(InvalidFact, "0") = 0), "stale scalar handle", GuardChecks
    InvalidFact = ZeroFact: InvalidFact.ValueRow = 0
    RequireGuard (SemanticIntegralValueIs(InvalidFact, "0") = 0), "missing scalar value", GuardChecks
    InvalidFact = ZeroFact: InvalidFact.Primitive = "double"
    RequireGuard (SemanticIntegralValueIs(InvalidFact, "0") = 0), "floating result is not integral", GuardChecks
    InvalidFact = ZeroFact: InvalidFact.PointerDepth = 1
    RequireGuard (SemanticIntegralValueIs(InvalidFact, "0") = 0), "pointer is not integral", GuardChecks
    ResetSchema27Facts
    RequireGuard (SemanticIntegralValueIs(ZeroFact, "0") = 0), "reset scalar invalidation", GuardChecks
    RequireGuard (IntegerErasingEligible(GuardRow, NativeEpoch, Eligible, Fact, WorkLeft, FailureText) = 0 AndAlso Eligible = 0), _
        "reset query invalidation", GuardChecks
    Print "INTEGER_ERASING_GUARDS=passed; checks="; GuardChecks
    End 0
End If
Dim As LongInt RowIndex = Schema27First("EX")
Do While RowIndex > 0
    Dim As Integer Eligible
    Dim As SemanticExpressionFact Fact
    If IntegerErasingEligible(RowIndex, NativeEpoch, Eligible, Fact, WorkLeft, FailureText) = 0 Then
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
' end of test_integer_erasing_facts.bas
