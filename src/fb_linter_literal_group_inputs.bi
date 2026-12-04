' Project: fb-linter original literal group inputs
' File: fb_linter_literal_group_inputs.bi
' Purpose: Validate original token and join ownership for literal policies.
' Responsibilities: Bounded origin traversal and complete adjacency coverage.
' This file intentionally does NOT publish diagnostics or scan source quotes.
#Ifndef FB_LINTER_LITERAL_GROUP_INPUTS_BI
#Define FB_LINTER_LITERAL_GROUP_INPUTS_BI
#Include Once "fb_linter_literal_adjacency_inputs.bi"
#Include Once "fb_linter_semantic_preprocessor_expressions.bi"

Const IMPLICIT_LITERAL_WORK_LIMIT As LongInt = 32000000

Private Function ImplicitLiteralOriginKnown(ByRef Fact As SemanticExpressionFact, ByRef Index As LiteralAdjacencyIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current
    If SemanticExpressionUngroup(Fact, Current, WorkLeft) = 0 Then FailureText = "implicit literal grouping is unavailable": Return 0
    For Depth As Integer = 0 To 127
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "implicit literal origin budget exceeded": Return 0
        If Index.LiteralSlots(Current.RowIndex) > 0 OrElse Index.LeftRows(Current.RowIndex) > 0 Then Return -1
        If Current.OperatorRow > 0 OrElse (Current.ClassId <> 17 AndAlso Current.ClassId <> 9) Then Return -1
        Dim As String IdentityText = LTrim(Str(Current.Identity))
        If Schema27Find("K", "expression", IdentityText, "string-intrinsic-kind") > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, "constant-atom-kind") > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, "bound-value-symbol") > 0 Then Return -1
        Dim As SemanticExpressionFact Previous
        If SemanticExpressionPredecessor(Current, Previous) = 0 Then
            If Current.ValueKind = "bytes" OrElse Current.ValueKind = "wide-units" Then FailureText = "implicit literal source origin is incomplete": Return 0
            Return -1
        End If
        If Previous.Identity >= Current.Identity OrElse Previous.StatementRow <> Current.StatementRow OrElse _
           Previous.ClassId <> Current.ClassId OrElse Previous.SymbolId <> Current.SymbolId OrElse SemanticExpressionSameType(Previous, Current) = 0 Then
            If Current.ValueKind = "bytes" OrElse Current.ValueKind = "wide-units" Then FailureText = "implicit literal source snapshot is inconsistent": Return 0
            Return -1
        End If
        Current = Previous
    Next Depth
    FailureText = "implicit literal origin depth exceeded": Return 0
End Function

' Validate every original pooled string expression, not only the joins still
' present in the model. Otherwise removing all edges and resetting their count
' to zero could disguise an unclassified folded literal as absence of joins.
Private Function ImplicitLiteralCoverage(ByRef Index As LiteralAdjacencyIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As UByte PreprocessorExpressions()
    If SemanticPreprocessorExpressions(PreprocessorExpressions(), FailureText) = 0 Then Return 0
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "implicit literal coverage budget exceeded": Return 0
        If PreprocessorExpressions(RowIndex) = 0 AndAlso _
           Schema27Number(RowIndex, 8) = 17 AndAlso Schema27Find("C", "expression", Schema27Value(RowIndex, 1)) > 0 Then
            Dim As SemanticExpressionFact Fact
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then FailureText = "implicit literal expression is unavailable": Return 0
            If Fact.ValueKind = "bytes" OrElse Fact.ValueKind = "wide-units" Then
                If ImplicitLiteralOriginKnown(Fact, Index, WorkLeft, FailureText) = 0 Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function LiteralUngroupedJoin(ByRef InputFact As SemanticExpressionFact, ByRef Adjacency As LiteralAdjacencyIndex, _
    ByRef GroupRow As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    GroupRow = 0
    Dim As SemanticExpressionFact Current = InputFact
    For Depth As Integer = 0 To 127
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "ungrouped literal origin budget exceeded": Return 0
        ' Parentheses are intentional grouping. Do not use Ungroup here: an
        ' EX parentheses receipt is the very exemption this policy preserves.
        If Current.OperatorRow > 0 Then Return -1
        If Adjacency.LeftRows(Current.RowIndex) > 0 Then GroupRow = Current.RowIndex: Return -1
        If Adjacency.LiteralSlots(Current.RowIndex) > 0 Then Return -1
        If Current.ClassId <> 17 AndAlso Current.ClassId <> 9 Then Return -1
        Dim As String IdentityText = LTrim(Str(Current.Identity))
        If Schema27Find("K", "expression", IdentityText, "string-intrinsic-kind") > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, "constant-atom-kind") > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, "bound-value-symbol") > 0 Then Return -1
        Dim As SemanticExpressionFact Previous
        If SemanticExpressionPredecessor(Current, Previous) = 0 Then
            If Current.ValueKind = "bytes" OrElse Current.ValueKind = "wide-units" Then FailureText = "ungrouped literal origin is incomplete": Return 0
            Return -1
        End If
        If Previous.Identity >= Current.Identity OrElse Previous.StatementRow <> Current.StatementRow OrElse _
           Previous.ClassId <> Current.ClassId OrElse Previous.SymbolId <> Current.SymbolId OrElse SemanticExpressionSameType(Previous, Current) = 0 Then
            If Current.ValueKind = "bytes" OrElse Current.ValueKind = "wide-units" Then FailureText = "ungrouped literal snapshot is inconsistent": Return 0
            Return -1
        End If
        Current = Previous
    Next Depth
    FailureText = "ungrouped literal origin depth exceeded": Return 0
End Function

#EndIf
' end of fb_linter_literal_group_inputs.bi
