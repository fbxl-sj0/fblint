' Project: fb-linter modulo unit tests
' File: test_modulo_one_facts.bas
' Purpose: Exercise the production unit-divisor query before a full build.
' Responsibilities: Native sites, signed boundaries, budgets and stale handles.
' This file intentionally does NOT manufacture compiler operand facts.
#lang "fb"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = FBLINT_TEST_SYMBOL_LIMIT
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = FBLINT_TEST_PARAMETER_LIMIT
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = FBLINT_TEST_INTEGER_LIMIT
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = FBLINT_TEST_PARAM_CLASS
Const DECIMAL_RADIX As Integer = 10
#include "src/fb_linter_semantic_wire.bi"
#include "src/fb_linter_semantic_schema20.bi"
#include "src/fb_linter_semantic_schema27.bi"
#include "src/fb_linter_modulo_one_facts.bi"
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
    Dim As Integer MessageKind
    Dim As SemanticExpressionFact Fact
    Do While GuardRow > 0
        If ModuloOneEligible(GuardRow, NativeEpoch, MessageKind, Fact, WorkLeft, FailureText) = 0 Then _
            Print "FAILED control: "; FailureText: End 2
        If MessageKind > 0 Then Exit Do
        GuardRow = Schema27Rows(GuardRow).NextTag
    Loop
    RequireGuard (GuardRow > 0), "positive native control", GuardChecks
    Dim As SemanticExpressionOperation Operation
    RequireGuard SemanticExpressionGetOperation(Fact, Operation), "control ownership", GuardChecks
    RequireGuard SemanticNumericOperandsCovered(Operation), "primitive snapshot coverage", GuardChecks
    Dim As SemanticExpressionFact UnitFact = Operation.SelectedRight
    Dim As Integer SignedValue
    RequireGuard SemanticIntegralSigned(UnitFact, SignedValue), "native signedness", GuardChecks
    RequireGuard (Len(SemanticIntegralMinimum(UnitFact)) > 0), "native signed endpoint", GuardChecks
    Dim As LongInt BadBudgets(0 To 2) = {0, -1, &h8000000000000000ll}
    For Slot As Integer = 0 To 2
        WorkLeft = BadBudgets(Slot)
        RequireGuard (ModuloOneEligible(GuardRow, NativeEpoch, MessageKind, Fact, WorkLeft, FailureText) = 0 AndAlso _
            MessageKind = 0 AndAlso WorkLeft = BadBudgets(Slot)), "modulo query budget", GuardChecks
    Next Slot
    WorkLeft = 1000000
    RequireGuard (ModuloOneEligible(0, NativeEpoch, MessageKind, Fact, WorkLeft, FailureText) = 0 AndAlso MessageKind = 0), _
        "invalid row", GuardChecks
    RequireGuard (ModuloOneEligible(Schema27First("M"), NativeEpoch, MessageKind, Fact, WorkLeft, FailureText) = 0 AndAlso MessageKind = 0), _
        "wrong row family", GuardChecks
    RequireGuard (ModuloOneEligible(GuardRow, NativeEpoch + 1, MessageKind, Fact, WorkLeft, FailureText) = 0 AndAlso MessageKind = 0), _
        "stale epoch", GuardChecks
    RequireGuard (ModuloOneEligible(GuardRow, 0, MessageKind, Fact, WorkLeft, FailureText) = 0 AndAlso MessageKind = 0), _
        "zero epoch", GuardChecks
    Dim As SemanticExpressionFact InvalidFact = UnitFact
    InvalidFact.Epoch = 0
    RequireGuard (SemanticIntegralSigned(InvalidFact, SignedValue) = 0 AndAlso SignedValue = 0), "stale signedness", GuardChecks
    InvalidFact = UnitFact: InvalidFact.PointerDepth = 1
    RequireGuard (SemanticIntegralMinimum(InvalidFact) = ""), "pointer is not an integer endpoint", GuardChecks
    InvalidFact = UnitFact: InvalidFact.HasStorageBytes = 0
    RequireGuard (SemanticIntegralMinimum(InvalidFact) = ""), "missing native width", GuardChecks
    InvalidFact = UnitFact: InvalidFact.StorageBytes = 16
    RequireGuard (SemanticIntegralMinimum(InvalidFact) = ""), "unsupported native width", GuardChecks
    Operation.OriginalLeft = UnitFact: Operation.OriginalLeft.SubtypeId = 1
    RequireGuard (SemanticNumericOperandsCovered(Operation) = 0), "nominal input is outside primitive coverage", GuardChecks
    ResetSchema27Facts
    RequireGuard (SemanticIntegralMinimum(UnitFact) = ""), "reset endpoint invalidation", GuardChecks
    RequireGuard (ModuloOneEligible(GuardRow, NativeEpoch, MessageKind, Fact, WorkLeft, FailureText) = 0 AndAlso MessageKind = 0), _
        "reset query invalidation", GuardChecks
    Print "MODULO_ONE_GUARDS=passed; checks="; GuardChecks
    End 0
End If
Dim As LongInt RowIndex = Schema27First("EX")
Do While RowIndex > 0
    Dim As Integer MessageKind
    Dim As SemanticExpressionFact Fact
    If ModuloOneEligible(RowIndex, NativeEpoch, MessageKind, Fact, WorkLeft, FailureText) = 0 Then
        Print "FAILED policy: "; FailureText: End 1
    End If
    If MessageKind > 0 Then
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then Print "FAILED origin: "; Fact.Identity: End 1
        Print Origin.Path; Chr(9); Origin.LineNumber; Chr(9); Origin.ColumnNumber; Chr(9); MessageKind
    End If
    RowIndex = Schema27Rows(RowIndex).NextTag
Loop
End 0
' end of test_modulo_one_facts.bas
