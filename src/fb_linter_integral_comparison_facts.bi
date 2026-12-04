' Project: fb-linter native integer comparison policies
' File: fb_linter_integral_comparison_facts.bi
' Purpose: Prove boundary and explicit upcast comparison propositions.
' Responsibilities: Original operands, selected coercions and universal relations.
' This file intentionally does NOT discard evaluation or propose source edits.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_INTEGRAL_COMPARISON_FACTS_BI
#Define FB_LINTER_INTEGRAL_COMPARISON_FACTS_BI
#Include Once "fb_linter_semantic_integral_domains.bi"

Const INTEGRAL_COMPARISON_BOUNDARY As Integer = 1
Const INTEGRAL_COMPARISON_UPCAST As Integer = 2
Const INTEGRAL_COMPARISON_TRUE As Integer = 1
Const INTEGRAL_COMPARISON_FALSE As Integer = 2
Const INTEGRAL_COMPARISON_EQUALITY As Integer = 3

Function IntegralComparisonKnownResult(ByRef ParentFact As SemanticExpressionFact, ByVal MessageKind As Integer, _
    ByRef FailureText As String) As Integer
    If ParentFact.ClassId <> 16 Then Return -1
    Dim As IntegralDomain ResultDomain
    If SemanticIntegralDomain(ParentFact, ResultDomain, FailureText) = 0 Then Return 0
    If ResultDomain.Count <> 1 Then FailureText = "integer comparison result is not a primitive integer": Return 0
    Dim As String ExpectedValue = IIf(MessageKind = INTEGRAL_COMPARISON_TRUE, "-1", "0")
    If SemanticIntegralValueIs(ParentFact, ExpectedValue) = 0 Then
        FailureText = "integer comparison constant result disagrees with its operand domains": Return 0
    End If
    Return -1
End Function

Function IntegralUpcastDomain(ByRef Original As SemanticExpressionFact, ByRef Selected As SemanticExpressionFact, _
    ByRef Domain As IntegralDomain, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As IntegralDomain EmptyDomain, CastDomain, ChildDomain
    Dim As SemanticExpressionFact CastFact, Child
    Domain = EmptyDomain
    If SemanticIntegralUngroup(Original, CastFact, WorkLeft, FailureText) = 0 Then Return 0
    If CastFact.OperatorRow = 0 OrElse Schema27Value(CastFact.OperatorRow, 2) <> "cast" OrElse _
       Schema27Value(CastFact.OperatorRow, 3) <> "cast" Then Return -1
    If SemanticIntegralDomain(CastFact, CastDomain, FailureText) = 0 Then Return 0
    If CastDomain.Count = 0 Then Return -1
    If SemanticExpressionRead(Schema27Number(CastFact.OperatorRow, 4), Child) = 0 OrElse _
       Child.ModuleOrdinal <> CastFact.ModuleOrdinal OrElse Child.Identity >= CastFact.Identity Then
        FailureText = "integer upcast original child is unavailable": Return 0
    End If
    If SemanticIntegralDomain(Child, ChildDomain, FailureText) = 0 Then Return 0
    If ChildDomain.Count = 0 OrElse ChildDomain.Bits >= CastDomain.Bits Then Return -1
    Dim As IntegralDomain Converted
    If SemanticIntegralCoerce(ChildDomain, CastFact, Converted, FailureText) = 0 Then Return 0
    Return SemanticIntegralCoerce(Converted, Selected, Domain, FailureText)
End Function

Function IntegralBoundaryKind(ByRef VariableDomain As IntegralDomain, ByRef ConstantDomain As IntegralDomain, _
    ByVal OperatorText As String, ByVal ConstantLeft As Integer) As Integer
    If VariableDomain.Count = 0 OrElse ConstantDomain.Count <> 1 OrElse _
       IntegralBoundCompare(ConstantDomain.Intervals(0).Lower, ConstantDomain.Intervals(0).Upper) <> 0 Then Return 0
    Dim As IntegralBound Value = ConstantDomain.Intervals(0).Lower
    Dim As Integer AtMinimum = (IntegralBoundCompare(Value, VariableDomain.Intervals(0).Lower) = 0)
    Dim As Integer AtMaximum = (IntegralBoundCompare(Value, VariableDomain.Intervals(VariableDomain.Count - 1).Upper) = 0)
    If AtMinimum = 0 AndAlso AtMaximum = 0 Then Return 0
    ' Strict ordering at an endpoint is impossible or unconditional. The
    ' opposite inclusive ordering has only its equality case left. Equality
    ' itself remains meaningful and is not a boundary-style diagnostic.
    Select Case OperatorText
    Case "less-than", "greater-than": Return -1
    Case "less-or-equal"
        If (ConstantLeft AndAlso AtMaximum) OrElse (ConstantLeft = 0 AndAlso AtMinimum) Then _
            Return INTEGRAL_COMPARISON_EQUALITY
        Return -1
    Case "greater-or-equal"
        If (ConstantLeft AndAlso AtMinimum) OrElse (ConstantLeft = 0 AndAlso AtMaximum) Then _
            Return INTEGRAL_COMPARISON_EQUALITY
        Return -1
    End Select
    Return 0
End Function

Function IntegralComparisonEligible(ByVal RowIndex As LongInt, ByVal NativeEpoch As ULongInt, ByVal Modes As Integer, _
    ByRef RuleKind As Integer, ByRef MessageKind As Integer, ByRef ParentFact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    RuleKind = 0: MessageKind = 0
    Dim As SemanticExpressionFact EmptyFact
    ParentFact = EmptyFact
    If SemanticValueSpendWork(WorkLeft, "integer comparison query budget exceeded", FailureText) = 0 Then Return 0
    If Schema27FactsComplete = 0 OrElse NativeEpoch = 0 OrElse NativeEpoch <> Schema27Epoch Then
        FailureText = "integer comparison native epoch is stale": Return 0
    End If
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount OrElse Schema27Value(RowIndex, 0) <> "EX" OrElse _
       Modes < 1 OrElse Modes > 3 Then FailureText = "integer comparison query handle is invalid": Return 0
    If Schema27Value(RowIndex, 2) <> "binary" Then Return -1
    Dim As String OperatorText = Schema27Value(RowIndex, 3)
    Select Case OperatorText
    Case "equal", "not-equal", "less-than", "less-or-equal", "greater-than", "greater-or-equal"
    Case Else: Return -1
    End Select
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionRead(Schema27Number(RowIndex, 1), ParentFact) = 0 OrElse _
       SemanticExpressionGetOperation(ParentFact, Operation) = 0 Then
        FailureText = "integer comparison native operands are unavailable": Return 0
    End If
    If SemanticNumericBuiltinResult(Operation) = 0 OrElse SemanticNumericOperandsCovered(Operation) = 0 Then Return -1
    If SemanticExpressionIsInteger(Operation.OriginalLeft) = 0 OrElse SemanticExpressionIsInteger(Operation.OriginalRight) = 0 OrElse _
       Operation.OriginalLeft.Primitive = "boolean" OrElse Operation.OriginalRight.Primitive = "boolean" Then Return -1
    If SemanticExpressionHasCapability(ParentFact, "selected-numeric-operands") = 0 OrElse Operation.HasSelectedOperands = 0 Then
        FailureText = "integer comparison requires selected numeric operands": Return 0
    End If
    If SemanticNumericSelectionConsistent(Operation.OriginalLeft, Operation.SelectedLeft) = 0 OrElse _
       SemanticNumericSelectionConsistent(Operation.OriginalRight, Operation.SelectedRight) = 0 Then
        FailureText = "integer comparison selected constant values disagree": Return 0
    End If
    Dim As IntegralDomain OriginalLeft, OriginalRight, LeftDomain, RightDomain
    If SemanticIntegralDomain(Operation.OriginalLeft, OriginalLeft, FailureText) = 0 OrElse _
       SemanticIntegralDomain(Operation.OriginalRight, OriginalRight, FailureText) = 0 OrElse _
       SemanticIntegralCoerce(OriginalLeft, Operation.SelectedLeft, LeftDomain, FailureText) = 0 OrElse _
       SemanticIntegralCoerce(OriginalRight, Operation.SelectedRight, RightDomain, FailureText) = 0 Then Return 0
    If LeftDomain.Count = 0 OrElse RightDomain.Count = 0 Then Return -1
    If LeftDomain.Bits <> RightDomain.Bits OrElse LeftDomain.SignedValue <> RightDomain.SignedValue OrElse _
       (Operation.SelectedLeft.Dtype And &h1ff) <> (Operation.SelectedRight.Dtype And &h1ff) Then
        FailureText = "integer comparison operands have different selected native types": Return 0
    End If
    For Side As Integer = 0 To 1
        Dim As SemanticExpressionFact Original, Selected, OtherSelected
        Dim As IntegralDomain OtherDomain, SideDomain
        If Side = 0 Then
            Original = Operation.OriginalLeft: Selected = Operation.SelectedLeft
            OtherSelected = Operation.SelectedRight: OtherDomain = RightDomain
        Else
            Original = Operation.OriginalRight: Selected = Operation.SelectedRight
            OtherSelected = Operation.SelectedLeft: OtherDomain = LeftDomain
        End If
        If OtherSelected.ClassId <> 16 Then Continue For
        If Modes And INTEGRAL_COMPARISON_UPCAST Then
            If IntegralUpcastDomain(Original, Selected, SideDomain, WorkLeft, FailureText) = 0 Then Return 0
            If SideDomain.Count > 0 Then
                Dim As Integer Known, Truth
                If Side = 0 Then
                    If IntegralDomainRelation(SideDomain, OtherDomain, OperatorText, Known, Truth) = 0 Then Return 0
                Else
                    If IntegralDomainRelation(OtherDomain, SideDomain, OperatorText, Known, Truth) = 0 Then Return 0
                End If
                If Known Then
                    Dim As Integer ProvenKind = IIf(Truth, INTEGRAL_COMPARISON_TRUE, INTEGRAL_COMPARISON_FALSE)
                    If IntegralComparisonKnownResult(ParentFact, ProvenKind, FailureText) = 0 Then Return 0
                    RuleKind = INTEGRAL_COMPARISON_UPCAST: MessageKind = ProvenKind: Return -1
                End If
            End If
        End If
    Next Side
    If (Modes And INTEGRAL_COMPARISON_BOUNDARY) = 0 Then Return -1
    For Side As Integer = 0 To 1
        Dim As SemanticExpressionFact Original, Selected, OtherSelected
        Dim As IntegralDomain OtherDomain
        If Side = 0 Then
            Original = Operation.OriginalLeft: Selected = Operation.SelectedLeft
            OtherSelected = Operation.SelectedRight: OtherDomain = RightDomain
        Else
            Original = Operation.OriginalRight: Selected = Operation.SelectedRight
            OtherSelected = Operation.SelectedLeft: OtherDomain = LeftDomain
        End If
        If OtherSelected.ClassId <> 16 Then Continue For
        Dim As IntegralDomain TypeDomain, CoercedType
        If SemanticIntegralDomain(Original, TypeDomain, FailureText, 0) = 0 OrElse _
           SemanticIntegralCoerce(TypeDomain, Selected, CoercedType, FailureText, 0) = 0 Then Return 0
        Dim As Integer BoundaryKind = IntegralBoundaryKind(CoercedType, OtherDomain, OperatorText, (Side <> 0))
        If BoundaryKind Then
            Dim As Integer Known, Truth
            If IntegralDomainRelation(LeftDomain, RightDomain, OperatorText, Known, Truth) = 0 Then Return 0
            If Known Then
                Dim As Integer ProvenKind = IIf(Truth, INTEGRAL_COMPARISON_TRUE, INTEGRAL_COMPARISON_FALSE)
                If IntegralComparisonKnownResult(ParentFact, ProvenKind, FailureText) = 0 Then Return 0
                MessageKind = ProvenKind
            ElseIf BoundaryKind = INTEGRAL_COMPARISON_EQUALITY Then
                MessageKind = INTEGRAL_COMPARISON_EQUALITY
            End If
            If MessageKind Then RuleKind = INTEGRAL_COMPARISON_BOUNDARY: Return -1
        End If
    Next Side
    Return -1
End Function

#EndIf
' end of fb_linter_integral_comparison_facts.bi
