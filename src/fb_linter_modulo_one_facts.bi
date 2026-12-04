' Project: fb-linter numeric semantic policies
' File: fb_linter_modulo_one_facts.bi
' Purpose: Prove selected unit divisors without discarding operand evaluation.
' Responsibilities: Native remainder types, converted divisors and overflow bounds.
' This file intentionally does NOT evaluate BASIC or authorize a replacement.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_MODULO_ONE_FACTS_BI
#Define FB_LINTER_MODULO_ONE_FACTS_BI
#Include Once "fb_linter_semantic_numeric_values.bi"

' Message kinds distinguish the selected divisor and its signed boundary.
' They belong to one synchronous query and are never persisted across epochs.
Const MODULO_ONE_POSITIVE As Integer = 1
Const MODULO_ONE_NEGATIVE_SAFE As Integer = 2
Const MODULO_ONE_NEGATIVE_BOUNDARY As Integer = 3

Function ModuloOneEligible(ByVal RowIndex As LongInt, ByVal NativeEpoch As ULongInt, _
    ByRef MessageKind As Integer, ByRef ParentFact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    MessageKind = 0
    Dim As SemanticExpressionFact EmptyFact
    ParentFact = EmptyFact
    If SemanticValueSpendWork(WorkLeft, "modulo unit query budget exceeded", FailureText) = 0 Then Return 0
    If Schema27FactsComplete = 0 OrElse NativeEpoch = 0 OrElse NativeEpoch <> Schema27Epoch Then
        FailureText = "modulo unit query epoch is stale": Return 0
    End If
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount Then
        FailureText = "modulo unit operation handle is invalid": Return 0
    End If
    If Schema27Value(RowIndex, 0) <> "EX" Then
        FailureText = "modulo unit operation handle is not an expression": Return 0
    End If
    If Schema27Value(RowIndex, 2) <> "binary" OrElse Schema27Value(RowIndex, 3) <> "modulo" Then Return -1
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionRead(Schema27Number(RowIndex, 1), ParentFact) = 0 OrElse _
       SemanticExpressionGetOperation(ParentFact, Operation) = 0 Then
        FailureText = "modulo unit native operands are unavailable": Return 0
    End If
    If SemanticExpressionIsInteger(ParentFact) = 0 OrElse SemanticNumericBuiltinResult(Operation) = 0 Then Return -1
    If SemanticNumericOperandsCovered(Operation) = 0 Then Return -1
    If SemanticExpressionHasCapability(ParentFact, "selected-numeric-operands") = 0 OrElse Operation.HasSelectedOperands = 0 Then
        FailureText = "modulo unit requires selected native numeric operands": Return 0
    End If
    If SemanticNumericSelectionConsistent(Operation.OriginalLeft, Operation.SelectedLeft) = 0 OrElse _
       SemanticNumericSelectionConsistent(Operation.OriginalRight, Operation.SelectedRight) = 0 Then
        FailureText = "modulo unit original and selected constant values disagree": Return 0
    End If
    If SemanticExpressionSameType(ParentFact, Operation.SelectedLeft) = 0 OrElse _
       SemanticExpressionSameType(ParentFact, Operation.SelectedRight) = 0 Then
        FailureText = "modulo unit selected operands disagree with the native result type": Return 0
    End If
    Dim As Integer SignedValue
    If SemanticIntegralValueIs(Operation.SelectedRight, "1") Then
        MessageKind = MODULO_ONE_POSITIVE
    ElseIf SemanticIntegralValueIs(Operation.SelectedRight, "-1") Then
        If SemanticIntegralSigned(Operation.SelectedRight, SignedValue) = 0 OrElse SignedValue = 0 Then
            FailureText = "modulo negative unit requires a signed selected divisor": Return 0
        End If
        Dim As String MinimumText = SemanticIntegralMinimum(Operation.SelectedLeft)
        If Len(MinimumText) = 0 Then
            FailureText = "modulo negative unit requires a supported native signed width": Return 0
        End If
        MessageKind = MODULO_ONE_NEGATIVE_BOUNDARY
        If Operation.SelectedLeft.ClassId = 16 AndAlso Operation.SelectedLeft.ValueRow > 0 Then
            If Operation.SelectedLeft.ValueKind <> "signed" Then
                FailureText = "modulo numerator payload disagrees with its signed type": Return 0
            End If
            If Operation.SelectedLeft.ValueText <> MinimumText Then MessageKind = MODULO_ONE_NEGATIVE_SAFE
        ElseIf SemanticExpressionIsInteger(Operation.OriginalLeft) AndAlso Operation.OriginalLeft.HasStorageBytes Then
            ' An integer widened from fewer bits cannot reach the selected
            ' signed minimum. A floating conversion or equal-width unsigned
            ' conversion does not establish that range and stays conservative.
            If Operation.OriginalLeft.StorageBytes < Operation.SelectedLeft.StorageBytes Then MessageKind = MODULO_ONE_NEGATIVE_SAFE
        End If
    End If
    If MessageKind > 0 AndAlso ParentFact.ValueRow > 0 AndAlso SemanticIntegralValueIs(ParentFact, "0") = 0 Then
        MessageKind = 0
        FailureText = "modulo unit native constant result disagrees with zero": Return 0
    End If
    Return -1
End Function

#EndIf
' end of fb_linter_modulo_one_facts.bi
