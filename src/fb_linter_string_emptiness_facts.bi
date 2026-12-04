' Project: fb-linter native string emptiness policy
' File: fb_linter_string_emptiness_facts.bi
' Purpose: Prove when an integral LEN comparison asks only about emptiness.
' Responsibilities: Built-in operators, selected coercions and complementary domains.
' This file intentionally does NOT infer types from text or discard evaluation.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STRING_EMPTINESS_FACTS_BI
#Define FB_LINTER_STRING_EMPTINESS_FACTS_BI
#Include Once "fb_linter_semantic_string_lengths.bi"

Const STRING_EMPTINESS_EMPTY As Integer = 1
Const STRING_EMPTINESS_NONEMPTY As Integer = 2
Const STRING_EMPTINESS_CONSTANT As Integer = 3

Function StringEmptinessFacts(ByVal RowIndex As LongInt, ByVal NativeEpoch As ULongInt, _
    ByRef MessageKind As Integer, ByRef Parent As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact NoFact
    MessageKind = 0: Parent = NoFact
    If SemanticValueSpendWork(WorkLeft, "string emptiness query budget exceeded", FailureText) = 0 Then Return 0
    If Schema27FactsComplete = 0 OrElse NativeEpoch = 0 OrElse NativeEpoch <> Schema27Epoch Then
        FailureText = "string emptiness epoch is stale": Return 0
    End If
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount OrElse Schema27Value(RowIndex, 0) <> "EX" Then
        FailureText = "string emptiness operation handle is invalid": Return 0
    End If
    If Schema27Value(RowIndex, 2) <> "binary" Then Return -1
    Dim As String OperatorText = Schema27Value(RowIndex, 3)
    Select Case OperatorText
    Case "equal", "not-equal", "less-than", "less-or-equal", "greater-than", "greater-or-equal"
    Case Else: Return -1
    End Select
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionRead(Schema27Number(RowIndex, 1), Parent) = 0 OrElse _
       SemanticExpressionGetOperation(Parent, Operation) = 0 Then
        FailureText = "string emptiness operands are unavailable": Return 0
    End If
    If SemanticNumericBuiltinResult(Operation) = 0 OrElse SemanticNumericOperandsCovered(Operation) = 0 Then Return -1
    If SemanticExpressionIsInteger(Operation.OriginalLeft) = 0 OrElse SemanticExpressionIsInteger(Operation.OriginalRight) = 0 OrElse _
       Operation.OriginalLeft.Primitive = "boolean" OrElse Operation.OriginalRight.Primitive = "boolean" Then Return -1
    If SemanticExpressionHasCapability(Parent, "selected-numeric-operands") = 0 OrElse Operation.HasSelectedOperands = 0 Then
        FailureText = "string emptiness requires selected numeric operands": Return 0
    End If
    If SemanticNumericSelectionConsistent(Operation.OriginalLeft, Operation.SelectedLeft) = 0 OrElse _
       SemanticNumericSelectionConsistent(Operation.OriginalRight, Operation.SelectedRight) = 0 Then
        FailureText = "string emptiness selected constants disagree": Return 0
    End If
    Dim As IntegralDomain OriginalLeft, OriginalRight, ActualLeft, ActualRight
    If SemanticIntegralDomain(Operation.OriginalLeft, OriginalLeft, FailureText) = 0 OrElse _
       SemanticIntegralDomain(Operation.OriginalRight, OriginalRight, FailureText) = 0 OrElse _
       SemanticIntegralCoerce(OriginalLeft, Operation.SelectedLeft, ActualLeft, FailureText) = 0 OrElse _
       SemanticIntegralCoerce(OriginalRight, Operation.SelectedRight, ActualRight, FailureText) = 0 Then Return 0
    If ActualLeft.Count = 0 OrElse ActualRight.Count = 0 Then Return -1
    If ActualLeft.Bits <> ActualRight.Bits OrElse ActualLeft.SignedValue <> ActualRight.SignedValue OrElse _
       (Operation.SelectedLeft.Dtype And &h1ff) <> (Operation.SelectedRight.Dtype And &h1ff) Then
        FailureText = "string emptiness selected types disagree": Return 0
    End If
    If Parent.ClassId = 16 Then
        Dim As Integer Known, Truth
        If IntegralDomainRelation(ActualLeft, ActualRight, OperatorText, Known, Truth) = 0 Then Return 0
        If Known = 0 OrElse SemanticIntegralValueIs(Parent, IIf(Truth, "-1", "0")) = 0 Then
            FailureText = "string emptiness folded comparison disagrees with its operands": Return 0
        End If
    End If
    For Side As Integer = 0 To 1
        Dim As SemanticExpressionFact Original, Selected, Other, LengthFact
        Dim As IntegralDomain OtherDomain
        If Side = 0 Then
            Original = Operation.OriginalLeft: Selected = Operation.SelectedLeft
            Other = Operation.SelectedRight: OtherDomain = ActualRight
        Else
            Original = Operation.OriginalRight: Selected = Operation.SelectedRight
            Other = Operation.SelectedLeft: OtherDomain = ActualLeft
        End If
        If Other.ClassId <> 16 Then Continue For
        Dim As IntegralDomain EmptyDomain, NonemptyDomain, EmptyImage, NonemptyImage
        If SemanticStringLengthDomains(Original, EmptyDomain, NonemptyDomain, LengthFact, WorkLeft, FailureText) = 0 Then Return 0
        If EmptyDomain.Count = 0 OrElse NonemptyDomain.Count = 0 Then Continue For
        If SemanticIntegralCoerce(EmptyDomain, Selected, EmptyImage, FailureText, 0) = 0 OrElse _
           SemanticIntegralCoerce(NonemptyDomain, Selected, NonemptyImage, FailureText, 0) = 0 Then Return 0
        Dim As Integer EmptyKnown, EmptyTruth, NonemptyKnown, NonemptyTruth
        If Side = 0 Then
            If IntegralDomainRelation(EmptyImage, OtherDomain, OperatorText, EmptyKnown, EmptyTruth) = 0 OrElse _
               IntegralDomainRelation(NonemptyImage, OtherDomain, OperatorText, NonemptyKnown, NonemptyTruth) = 0 Then Return 0
        Else
            If IntegralDomainRelation(OtherDomain, EmptyImage, OperatorText, EmptyKnown, EmptyTruth) = 0 OrElse _
               IntegralDomainRelation(OtherDomain, NonemptyImage, OperatorText, NonemptyKnown, NonemptyTruth) = 0 Then Return 0
        End If
        If EmptyKnown AndAlso NonemptyKnown AndAlso EmptyTruth <> NonemptyTruth Then
            MessageKind = IIf(EmptyTruth, STRING_EMPTINESS_EMPTY, STRING_EMPTINESS_NONEMPTY)
            If LengthFact.ClassId = 16 Then MessageKind = STRING_EMPTINESS_CONSTANT
            Return -1
        End If
    Next Side
    Return -1
End Function

#EndIf
' end of fb_linter_string_emptiness_facts.bi
