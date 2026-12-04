' Project: fb-linter numeric semantic policies
' File: fb_linter_integer_erasing_facts.bi
' Purpose: Prove integral operations whose defined result cannot be nonzero.
' Responsibilities: Selected constant values, native binding and original ownership.
' This file intentionally does NOT discard evaluation or authorize a replacement.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_INTEGER_ERASING_FACTS_BI
#Define FB_LINTER_INTEGER_ERASING_FACTS_BI
#Include Once "fb_linter_semantic_numeric_values.bi"

Function IntegerErasingEligible(ByVal RowIndex As LongInt, ByVal NativeEpoch As ULongInt, _
    ByRef Eligible As Integer, ByRef ParentFact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Eligible = 0
    Dim As SemanticExpressionFact EmptyFact
    ParentFact = EmptyFact
    If SemanticValueSpendWork(WorkLeft, "integer erasing query budget exceeded", FailureText) = 0 Then Return 0
    If Schema27FactsComplete = 0 OrElse NativeEpoch = 0 OrElse NativeEpoch <> Schema27Epoch Then
        FailureText = "integer erasing query epoch is stale": Return 0
    End If
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount Then
        FailureText = "integer erasing operation handle is invalid": Return 0
    End If
    If Schema27Value(RowIndex, 0) <> "EX" Then
        FailureText = "integer erasing operation handle is not an expression": Return 0
    End If
    If Schema27Value(RowIndex, 2) <> "binary" Then Return -1
    Dim As String OperatorText = Schema27Value(RowIndex, 3)
    Select Case OperatorText
    Case "multiply", "and", "integer-divide"
    Case Else: Return -1
    End Select
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionRead(Schema27Number(RowIndex, 1), ParentFact) = 0 OrElse _
       SemanticExpressionGetOperation(ParentFact, Operation) = 0 Then
        FailureText = "integer erasing native operands are unavailable": Return 0
    End If
    If SemanticExpressionIsInteger(ParentFact) = 0 OrElse SemanticNumericBuiltinResult(Operation) = 0 Then Return -1
    If SemanticNumericOperandsCovered(Operation) = 0 Then Return -1
    If SemanticExpressionHasCapability(ParentFact, "selected-numeric-operands") = 0 OrElse Operation.HasSelectedOperands = 0 Then
        FailureText = "integer erasing requires selected native numeric operands": Return 0
    End If
    If SemanticNumericSelectionConsistent(Operation.OriginalLeft, Operation.SelectedLeft) = 0 OrElse _
       SemanticNumericSelectionConsistent(Operation.OriginalRight, Operation.SelectedRight) = 0 Then
        FailureText = "integer erasing original and selected constant values disagree": Return 0
    End If
    For Side As Integer = 0 To 1
        ' A zero divisor does not erase the numerator. A zero numerator can
        ' only yield zero when division is defined; the caller must retain
        ' that qualification and must not remove a possible division fault.
        If OperatorText = "integer-divide" AndAlso Side <> 0 Then Exit For
        Dim As SemanticExpressionFact SelectedZero
        If Side = 0 Then
            SelectedZero = Operation.SelectedLeft
        Else
            SelectedZero = Operation.SelectedRight
        End If
        If SemanticIntegralValueIs(SelectedZero, "0") = 0 Then Continue For
        If ParentFact.ValueRow > 0 AndAlso SemanticIntegralValueIs(ParentFact, "0") = 0 Then
            FailureText = "integer erasing native constant result disagrees with zero": Return 0
        End If
        ' The native selected CONST proves its value, not that either original
        ' operand can be discarded. Calls, reads, conversions, nested erasing
        ' operations and faults remain evaluated. This consumer deliberately
        ' does not ask the identity rule's separate constant-purity question.
        Eligible = -1: Exit For
    Next Side
    Return -1
End Function

#EndIf
' end of fb_linter_integer_erasing_facts.bi
