' Project: fb-linter numeric semantic policies
' File: fb_linter_integer_rounding_facts.bi
' Purpose: Prove that one built-in integer rounding wrapper is unnecessary.
' Responsibilities: Exact types, native values and shared storage-context guards.
' This file intentionally does NOT read source text, publish findings or rewrite code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_INTEGER_ROUNDING_FACTS_BI
#Define FB_LINTER_INTEGER_ROUNDING_FACTS_BI

#Include Once "fb_linter_semantic_value_context.bi"

' -------------------------------------------------------------------------
' One-wrapper value and type equivalence
' -------------------------------------------------------------------------

Function IntegerRoundingEligible(ByVal RowIndex As LongInt, References() As UByte, _
    ByVal ReferenceEpoch As ULongInt, ByRef Eligible As Integer, ByRef ParentFact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Eligible = 0
    If Schema27FactsComplete = 0 OrElse ReferenceEpoch = 0 OrElse ReferenceEpoch <> Schema27Epoch Then
        FailureText = "integer rounding reference-use epoch is stale": Return 0
    End If
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount Then
        FailureText = "integer rounding operation handle is invalid": Return 0
    End If
    If Schema27Value(RowIndex, 2) <> "intrinsic-unary" OrElse _
       (Schema27Value(RowIndex, 3) <> "floor" AndAlso Schema27Value(RowIndex, 3) <> "truncate") Then Return -1
    Dim As SemanticExpressionFact ChildFact
    If SemanticExpressionRead(Schema27Number(RowIndex, 1), ParentFact) = 0 OrElse _
       SemanticExpressionRead(Schema27Number(RowIndex, 4), ChildFact) = 0 Then
        FailureText = "integer rounding typed operand ownership is unavailable": Return 0
    End If
    If Schema27Value(ParentFact.RowIndex, 11) <> "builtin" OrElse _
       SemanticExpressionIsInteger(ChildFact) = 0 OrElse SemanticExpressionSameType(ParentFact, ChildFact) = 0 Then Return -1
    If ChildFact.ValueRow > 0 AndAlso (ParentFact.ValueRow = 0 OrElse _
       ParentFact.ValueKind <> ChildFact.ValueKind OrElse ParentFact.ValueText <> ChildFact.ValueText) Then
        FailureText = "integer rounding native constant values disagree": Return 0
    End If
    Return SemanticValueReplacementPreservesContext(ParentFact, ChildFact, References(), ReferenceEpoch, _
        Eligible, WorkLeft, FailureText)
End Function

#EndIf
' end of fb_linter_integer_rounding_facts.bi
