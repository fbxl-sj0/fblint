' Project: fb-linter compiler model consumers
' File: fb_linter_expression_provenance.bi
' Purpose: Index parser contributions and unevaluated query inputs.
' Responsibilities: Per-root graph storage and bounded traversal of validated IDs.
' This file intentionally does NOT claim equivalent values or runtime aliases.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_EXPRESSION_PROVENANCE_BI
#Define FB_LINTER_EXPRESSION_PROVENANCE_BI

#Include Once "fb_linter_semantic_producer.bi"

#Include Once "crt/string.bi"

' Wire validation is independent of the consumer's compiler-code policy.
' Raw AST classes, dtype codes and storage attributes need a known producer.
Function Schema27CurrentProducerAvailable() As Integer
    Return (Schema27FactsComplete AndAlso FblintSemanticAuthoritative AndAlso _
        FblintSemanticProducerSupported(FblintSemanticCompilerVersion) <> 0)
End Function

' Follow only grouping and the latest same-type parser snapshot. Source
' predecessors can describe several contributions to a folded value; choosing
' an arbitrary one could turn an effectful expression into a pure-looking read.
Function ExpressionProvenanceOriginal(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To 128
        WorkLeft -= 1: If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", IdentityText), InputRow
        If OperandRow Then
            If Schema27Value(OperandRow, 2) <> "group" Then Return ExpressionRow
            InputRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        Else
            Dim As LongInt Identity = Schema27Number(ExpressionRow, 1), PreviousId
            If Identity < 1 OrElse Identity > UBound(OriginHeads) Then Return ExpressionRow
            Dim As LongInt OriginRow = OriginHeads(Identity)
            Do While OriginRow > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If Schema27Number(OriginRow, 4) > PreviousId Then PreviousId = Schema27Number(OriginRow, 4)
                OriginRow = NextOrigins(OriginRow)
            Loop
            If PreviousId = 0 Then Return ExpressionRow
            InputRow = Schema27Find("E", LTrim(Str(PreviousId)))
        End If
        If InputRow = 0 OrElse Schema27Value(InputRow, 12) <> Schema27Value(ExpressionRow, 12) OrElse _
           Schema27Value(InputRow, 14) <> Schema27Value(ExpressionRow, 14) OrElse _
           Schema27Rows(InputRow).ModuleOrdinal <> Schema27Rows(ExpressionRow).ModuleOrdinal Then Return ExpressionRow
        ExpressionRow = InputRow
    Next Depth
    WorkLeft = -1: Return 0
End Function

' Arrays belong to the calling pass and are released when that pass returns.
' A parser predecessor can contribute to a different folded value. It can
' establish unevaluated provenance, but cannot substitute for a value proof.
Sub ExpressionProvenanceMarkUnevaluated(ByVal ExpressionId As LongInt, Unevaluated() As UByte, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > 128 Then WorkLeft = -1: Exit Sub
    If ExpressionId < 1 OrElse ExpressionId > UBound(Unevaluated) Then Exit Sub
    If Unevaluated(ExpressionId) Then Exit Sub
    Unevaluated(ExpressionId) = 1
    Dim As String IdentityText = LTrim(Str(ExpressionId))
    Dim As LongInt OperandRow = Schema27Find("EX", IdentityText)
    If OperandRow > 0 Then
        ExpressionProvenanceMarkUnevaluated Schema27Number(OperandRow, 4), Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
        ExpressionProvenanceMarkUnevaluated Schema27Number(OperandRow, 5), Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
    End If
    OperandRow = Schema27Find("K", "expression", IdentityText, "pointer-address-operand")
    If OperandRow > 0 Then ExpressionProvenanceMarkUnevaluated Schema27Number(OperandRow, 4), Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
    OperandRow = Schema27Find("K", "expression", IdentityText, "pointer-dereference-operand")
    If OperandRow > 0 Then ExpressionProvenanceMarkUnevaluated Schema27Number(OperandRow, 4), Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
    OperandRow = Schema27Find("K", "expression", IdentityText, "pointer-index-operand")
    If OperandRow > 0 Then ExpressionProvenanceMarkUnevaluated Schema27Number(OperandRow, 4), Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
    OperandRow = Schema27Find("K", "expression", IdentityText, "pointer-index-index")
    If OperandRow > 0 Then ExpressionProvenanceMarkUnevaluated Schema27Number(OperandRow, 4), Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
    OperandRow = Schema27Find("K", "expression", IdentityText, "array-bound-dimension")
    If OperandRow > 0 Then ExpressionProvenanceMarkUnevaluated Schema27Number(OperandRow, 4), Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
    OperandRow = Schema27Find("K", "expression", IdentityText, "array-bound-selected-dimension")
    If OperandRow > 0 Then ExpressionProvenanceMarkUnevaluated Schema27Number(OperandRow, 4), Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
    OperandRow = Schema27Find("K", "expression", IdentityText, "array-subscript-rank")
    For DimensionIndex As Integer = 0 To CInt(Schema27Number(OperandRow, 4)) - 1
        Dim As String DimensionText = LTrim(Str(DimensionIndex))
        Dim As LongInt InputRow = Schema27Find("K", "expression", IdentityText, "array-subscript-index:" + DimensionText)
        ExpressionProvenanceMarkUnevaluated Schema27Number(InputRow, 4), Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
        InputRow = Schema27Find("K", "expression", IdentityText, "array-subscript-selected-index:" + DimensionText)
        ExpressionProvenanceMarkUnevaluated Schema27Number(InputRow, 4), Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
    Next DimensionIndex
    ' IIf lowering can detach the original condition and either result arm.
    ' A surrounding unevaluated query also owns those parser inputs, even when
    ' the completed IIf folds to a constant with no surviving EX operands.
    OperandRow = Schema27Find("K", "expression", IdentityText, "original-iif-inputs")
    If OperandRow > 0 Then
        Dim As String InputText = Schema27Value(OperandRow, 4)
        If FblintTsvFieldCount(InputText) <> 3 Then WorkLeft = -1: Exit Sub
        For Ordinal As Integer = 0 To 2
            Dim As LongInt InputId
            If FblintParseSemanticInteger(FblintTsvField(InputText, Ordinal), InputId) = 0 Then WorkLeft = -1: Exit Sub
            ExpressionProvenanceMarkUnevaluated InputId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
        Next Ordinal
    End If
    OperandRow = OriginHeads(ExpressionId)
    Do While OperandRow > 0 AndAlso WorkLeft >= 0
        ExpressionProvenanceMarkUnevaluated Schema27Number(OperandRow, 4), Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1
        OperandRow = NextOrigins(OperandRow)
    Loop
End Sub

Sub ExpressionProvenanceBuildIndex(ByRef MaxExpressionId As LongInt, Unevaluated() As UByte, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt)
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Number(RowIndex, 1) > MaxExpressionId Then MaxExpressionId = Schema27Number(RowIndex, 1)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ReDim Unevaluated(0 To MaxExpressionId)
    ReDim OriginHeads(0 To MaxExpressionId)
    ReDim NextOrigins(0 To Schema27RowCount)
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "parsed-expression-source" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            NextOrigins(RowIndex) = OriginHeads(ExpressionId)
            OriginHeads(ExpressionId) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "unevaluated-query-input" Then _
            ExpressionProvenanceMarkUnevaluated Schema27Number(RowIndex, 2), Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "size-query-operand" Then
            Dim As String QueryId = Schema27Value(RowIndex, 2)
            If Schema27Value(Schema27Find("K", "expression", QueryId, "size-query-kind"), 4) = "sizeof" OrElse _
               Schema27Find("C", "expression", QueryId) > 0 Then _
                ExpressionProvenanceMarkUnevaluated Schema27Number(RowIndex, 4), Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

' -------------------------------------------------------------------------
' One bounded index cache and caller-owned copies
' -------------------------------------------------------------------------

' Several rule families request the same provenance graph. Keep one complete
' result for the exact live row index. IDs refer to that index, never to a
' replacement model. Callers may modify or release their own copied arrays.
' The scan is single-threaded. This ceiling covers all three retained arrays.
Const EXPRESSION_PROVENANCE_CACHE_BYTES As LongInt = 128 * 1024 * 1024
Dim Shared As LongInt ExpressionProvenanceCacheNonce, ExpressionProvenanceCacheSeed
Dim Shared As LongInt ExpressionProvenanceCacheMax, ExpressionProvenanceCacheRows
Dim Shared As LongInt ExpressionProvenanceCacheWork
Dim Shared ExpressionProvenanceCacheUnevaluated() As UByte
Dim Shared ExpressionProvenanceCacheHeads() As LongInt
Dim Shared ExpressionProvenanceCacheNext() As LongInt

Sub ExpressionProvenanceCopy(Unevaluated() As UByte, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, SourceUnevaluated() As UByte, SourceHeads() As LongInt, _
    SourceNext() As LongInt, ByVal MaxExpressionId As LongInt, ByVal RowCount As LongInt)
    ReDim Unevaluated(0 To MaxExpressionId)
    ReDim OriginHeads(0 To MaxExpressionId)
    ReDim NextOrigins(0 To RowCount)
    ' Validated nonnegative bounds give at least one element in every array.
    memcpy @Unevaluated(0), @SourceUnevaluated(0), CULngInt(MaxExpressionId + 1)
    memcpy @OriginHeads(0), @SourceHeads(0), CULngInt(MaxExpressionId + 1) * Sizeof(LongInt)
    memcpy @NextOrigins(0), @SourceNext(0), CULngInt(RowCount + 1) * Sizeof(LongInt)
End Sub

Sub ExpressionProvenanceIndex(ByRef MaxExpressionId As LongInt, Unevaluated() As UByte, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt)
    Dim As LongInt InitialMax = MaxExpressionId
    Dim As LongInt InitialWork = WorkLeft
    Dim As Integer CanCache = Schema27CurrentProducerAvailable() AndAlso Schema27IndexNonce > 0
    If CanCache AndAlso ExpressionProvenanceCacheNonce = Schema27IndexNonce AndAlso _
       ExpressionProvenanceCacheRows = Schema27RowCount AndAlso _
       ExpressionProvenanceCacheSeed = InitialMax AndAlso WorkLeft >= ExpressionProvenanceCacheWork Then
        MaxExpressionId = ExpressionProvenanceCacheMax
        ExpressionProvenanceCopy Unevaluated(), OriginHeads(), NextOrigins(), _
            ExpressionProvenanceCacheUnevaluated(), ExpressionProvenanceCacheHeads(), _
            ExpressionProvenanceCacheNext(), MaxExpressionId, Schema27RowCount
        ' Caching must not relax a consumer's traversal budget.
        WorkLeft -= ExpressionProvenanceCacheWork
        Exit Sub
    End If
    ExpressionProvenanceBuildIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    If CanCache = 0 OrElse WorkLeft < 0 OrElse InitialMax < 0 OrElse _
       MaxExpressionId < 0 OrElse MaxExpressionId > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES OrElse _
       Schema27RowCount < 0 OrElse Schema27RowCount > SCHEMA27_ROW_LIMIT Then Exit Sub
    Dim As LongInt ByteCount = (MaxExpressionId + 1) * (Sizeof(UByte) + Sizeof(LongInt)) + _
        (CLngInt(Schema27RowCount) + 1) * Sizeof(LongInt)
    If ByteCount > EXPRESSION_PROVENANCE_CACHE_BYTES Then Exit Sub
    ExpressionProvenanceCacheNonce = 0
    ExpressionProvenanceCopy ExpressionProvenanceCacheUnevaluated(), ExpressionProvenanceCacheHeads(), _
        ExpressionProvenanceCacheNext(), Unevaluated(), OriginHeads(), NextOrigins(), _
        MaxExpressionId, Schema27RowCount
    ExpressionProvenanceCacheSeed = InitialMax
    ExpressionProvenanceCacheMax = MaxExpressionId
    ExpressionProvenanceCacheRows = Schema27RowCount
    ExpressionProvenanceCacheWork = InitialWork - WorkLeft
    ExpressionProvenanceCacheNonce = Schema27IndexNonce
End Sub

' Follow the latest parser predecessor to a complete operation or leaf.
' This recovers syntax relationships after lowering; consumers must
' still obtain values and types from the original compiler records.
Function ExpressionParsedResult(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While Depth <= 128
        Depth += 1
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
        If Schema27Find("EX", IdentityText) > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, "size-query-kind") > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, "array-bound-kind") > 0 Then Return ExpressionRow
        Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1)
        If ExpressionId < 1 OrElse ExpressionId > UBound(OriginHeads) Then Return 0
        Dim As LongInt OriginRow = OriginHeads(ExpressionId)
        Dim As LongInt PreviousId
        Do While OriginRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If Schema27Number(OriginRow, 4) > PreviousId Then PreviousId = Schema27Number(OriginRow, 4)
            OriginRow = NextOrigins(OriginRow)
        Loop
        If PreviousId = 0 Then Return ExpressionRow
        ExpressionRow = Schema27Find("E", LTrim(Str(PreviousId)))
    Loop
    WorkLeft = -1
    Return 0
End Function

#EndIf
' end of fb_linter_expression_provenance.bi
