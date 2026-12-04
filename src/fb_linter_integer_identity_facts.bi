' Project: fb-linter numeric semantic policies
' File: fb_linter_integer_identity_facts.bi
' Purpose: Prove built-in integral operations that leave one operand unchanged.
' Responsibilities: Native values, exact types, discarded effects and storage copies.
' This file intentionally does NOT parse expressions, calculate BASIC or rewrite source.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_INTEGER_IDENTITY_FACTS_BI
#Define FB_LINTER_INTEGER_IDENTITY_FACTS_BI
#Include Once "fb_linter_semantic_numeric_values.bi"

' -------------------------------------------------------------------------
' Native neutral operands
' -------------------------------------------------------------------------

Function IntegerIdentityFullMask(ByRef Fact As SemanticExpressionFact, ByRef Result As SemanticExpressionFact) As Integer
    If SemanticExpressionIsInteger(Fact) = 0 OrElse Fact.ValueRow = 0 OrElse _
       Fact.HasStorageBytes = 0 OrElse Result.HasStorageBytes = 0 OrElse Fact.StorageBytes <> Result.StorageBytes Then Return 0
    If Fact.ValueKind = "signed" Then Return (Fact.ValueText = "-1")
    If Fact.ValueKind <> "unsigned" Then Return 0
    ' Compare canonical native payloads. These are full masks for 8, 16, 32
    ' and 64-bit target storage, without overflowing a signed accumulator or
    ' shifting by its width. No source literal or host-sized Val conversion.
    Select Case Fact.StorageBytes
    Case 1: Return (Fact.ValueText = "255")
    Case 2: Return (Fact.ValueText = "65535")
    Case 4: Return (Fact.ValueText = "4294967295")
    Case 8: Return (Fact.ValueText = "18446744073709551615")
    End Select
    Return 0
End Function

Function IntegerIdentityEligible(ByVal RowIndex As LongInt, References() As UByte, _
    ByVal ReferenceEpoch As ULongInt, ConstantStates() As UByte, ByRef ConstantEpoch As ULongInt, _
    ByRef Eligible As Integer, ByRef ParentFact As SemanticExpressionFact, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Eligible = 0
    Dim As SemanticExpressionFact EmptyFact
    ParentFact = EmptyFact
    If SemanticValueSpendWork(WorkLeft, "integer identity query budget exceeded", FailureText) = 0 Then Return 0
    If Schema27FactsComplete = 0 OrElse ReferenceEpoch = 0 OrElse ReferenceEpoch <> Schema27Epoch OrElse _
       ConstantEpoch = 0 OrElse ConstantEpoch <> Schema27Epoch Then
        FailureText = "integer identity query epoch is stale": Return 0
    End If
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount Then
        FailureText = "integer identity operation handle is invalid": Return 0
    End If
    If Schema27Value(RowIndex, 2) <> "binary" Then Return -1
    Dim As String OperatorText = Schema27Value(RowIndex, 3)
    Select Case OperatorText
    Case "add", "subtract", "multiply", "integer-divide", "and", "or", "xor", "shift-left", "shift-right", "modulo"
    Case Else: Return -1
    End Select
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionRead(Schema27Number(RowIndex, 1), ParentFact) = 0 OrElse _
       SemanticExpressionGetOperation(ParentFact, Operation) = 0 Then
        FailureText = "integer identity native operands are unavailable": Return 0
    End If
    If SemanticExpressionIsInteger(ParentFact) = 0 OrElse SemanticNumericBuiltinResult(Operation) = 0 Then Return -1
    If SemanticNumericOperandsCovered(Operation) = 0 Then Return -1
    If SemanticExpressionHasCapability(ParentFact, "selected-numeric-operands") = 0 OrElse Operation.HasSelectedOperands = 0 Then
        FailureText = "integer identity requires selected native numeric operands": Return 0
    End If
    If SemanticNumericSelectionConsistent(Operation.OriginalLeft, Operation.SelectedLeft) = 0 OrElse _
       SemanticNumericSelectionConsistent(Operation.OriginalRight, Operation.SelectedRight) = 0 Then
        FailureText = "integer identity original and selected constant values disagree": Return 0
    End If
    For Side As Integer = 0 To 1
        Dim As SemanticExpressionFact Replacement, Discarded, SelectedReplacement, SelectedDiscarded
        If Side = 0 Then
            Replacement = Operation.OriginalLeft: Discarded = Operation.OriginalRight
            SelectedReplacement = Operation.SelectedLeft: SelectedDiscarded = Operation.SelectedRight
        Else
            Replacement = Operation.OriginalRight: Discarded = Operation.OriginalLeft
            SelectedReplacement = Operation.SelectedRight: SelectedDiscarded = Operation.SelectedLeft
        End If
        ' Replacing with an original operand must not remove promotion or
        ' change overload selection in an enclosing expression or call.
        If SemanticExpressionSameType(ParentFact, Replacement) = 0 OrElse _
           SemanticExpressionSameType(Replacement, SelectedReplacement) = 0 Then Continue For
        Dim As Integer Neutral
        Select Case OperatorText
        Case "add", "or", "xor": Neutral = SemanticIntegralValueIs(SelectedDiscarded, "0")
        Case "subtract", "shift-left", "shift-right"
            If Side = 0 Then Neutral = SemanticIntegralValueIs(SelectedDiscarded, "0")
            ' One shifted by zero commonly spells the first bit of a mask.
            If OperatorText = "shift-left" AndAlso SemanticIntegralValueIs(Replacement, "1") Then Neutral = 0
        Case "multiply": Neutral = SemanticIntegralValueIs(SelectedDiscarded, "1")
        Case "integer-divide"
            If Side = 0 Then Neutral = SemanticIntegralValueIs(SelectedDiscarded, "1")
        Case "and": Neutral = IntegerIdentityFullMask(SelectedDiscarded, ParentFact)
        Case "modulo"
            ' Native folding is the arithmetic oracle. Equality avoids Abs
            ' overflow at signed minimum and covers both operand signs.
            If Side = 0 AndAlso ParentFact.ValueRow > 0 AndAlso Replacement.ValueRow > 0 AndAlso _
               ParentFact.ValueKind = Replacement.ValueKind AndAlso ParentFact.ValueText = Replacement.ValueText AndAlso _
               SemanticIntegralValueIs(SelectedDiscarded, "0") = 0 Then
                Dim As Integer PureLeft
                If SemanticConstantPure(Replacement, ConstantStates(), ConstantEpoch, PureLeft, WorkLeft, FailureText) = 0 Then Return 0
                Neutral = PureLeft
            End If
        End Select
        If Neutral = 0 Then Continue For
        Dim As Integer PureDiscarded
        If SemanticConstantPure(Discarded, ConstantStates(), ConstantEpoch, PureDiscarded, WorkLeft, FailureText) = 0 Then Return 0
        If PureDiscarded = 0 Then Continue For
        If Replacement.ValueRow > 0 AndAlso (ParentFact.ValueRow = 0 OrElse _
           ParentFact.ValueKind <> Replacement.ValueKind OrElse ParentFact.ValueText <> Replacement.ValueText) Then
            FailureText = "integer identity native constant values disagree": Return 0
        End If
        If SemanticValueReplacementPreservesContext(ParentFact, Replacement, References(), ReferenceEpoch, _
            Eligible, WorkLeft, FailureText) = 0 Then Return 0
        If Eligible Then Exit For
    Next Side
    Return -1
End Function

#EndIf
' end of fb_linter_integer_identity_facts.bi
