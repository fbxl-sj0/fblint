' Project: fb-linter conversion semantic policies
' File: fb_linter_unnecessary_cast_facts.bi
' Purpose: Prove redundant native scalar and pointer casts, including their storage.
' Responsibilities: Original cast ownership, exact types, values and storage.
' This file intentionally does NOT guess cast types or recommend literal suffixes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_UNNECESSARY_CAST_FACTS_BI
#Define FB_LINTER_UNNECESSARY_CAST_FACTS_BI
#Include Once "fb_linter_semantic_value_context.bi"

Function UnnecessaryCastEligible(ByVal RowIndex As LongInt, ByVal NativeEpoch As ULongInt, _
    ByRef Eligible As Integer, ByRef ParentFact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Eligible = 0
    Dim As SemanticExpressionFact EmptyFact
    ParentFact = EmptyFact
    If SemanticValueSpendWork(WorkLeft, "unnecessary cast query budget exceeded", FailureText) = 0 Then Return 0
    If Schema27FactsComplete = 0 OrElse NativeEpoch = 0 OrElse NativeEpoch <> Schema27Epoch Then
        FailureText = "unnecessary cast native epoch is stale": Return 0
    End If
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount OrElse Schema27Value(RowIndex, 0) <> "EX" Then
        FailureText = "unnecessary cast operation handle is invalid": Return 0
    End If
    If Schema27Value(RowIndex, 2) <> "cast" OrElse Schema27Value(RowIndex, 3) <> "cast" Then Return -1
    Dim As SemanticExpressionFact ChildFact
    If SemanticExpressionRead(Schema27Number(RowIndex, 1), ParentFact) = 0 OrElse _
       SemanticExpressionRead(Schema27Number(RowIndex, 4), ChildFact) = 0 OrElse _
       ChildFact.Identity >= ParentFact.Identity OrElse ChildFact.ModuleOrdinal <> ParentFact.ModuleOrdinal Then
        FailureText = "unnecessary cast original operand is unavailable": Return 0
    End If
    ' Numeric conversions, exact same-enum casts and pointers have a direct
    ' native value contract. Full subtype equality below keeps different
    ' enums distinct; nominal objects still need their own conversion policy.
    If SemanticExpressionIsNumeric(ParentFact) = 0 AndAlso ParentFact.PointerDepth = 0 AndAlso _
       ParentFact.Primitive <> "enum" Then Return -1
    ' An unindexed array is a descriptor/designator, not a scalar value.
    ' It needs a separate native shape contract, even with an element dtype.
    If ParentFact.ClassId = 25 OrElse ChildFact.ClassId = 25 Then Return -1
    ' A same-type, same-storage cast is also redundant in a scalar type query
    ' or a constant declaration. Requiring an emitted AST node would lose
    ' those cases. This policy therefore does not require runtime membership
    ' and makes no claim that a missing native node proves no evaluation.
    Return SemanticValueCastPreservesStorage(ParentFact, ChildFact, Eligible, FailureText)
End Function

#EndIf
' end of fb_linter_unnecessary_cast_facts.bi
