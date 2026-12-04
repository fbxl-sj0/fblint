' Project: fb-linter decimal-input policies
' File: fb_linter_decimal_float_inputs.bi
' Purpose: Validate compiler-selected string constructor alternatives.
' Responsibilities: Complete query counts, typed identities and explicit edges.
' This file intentionally does NOT infer constructor overload selection.
#Ifndef FB_LINTER_DECIMAL_FLOAT_INPUTS_BI
#Define FB_LINTER_DECIMAL_FLOAT_INPUTS_BI

Const DECIMAL_FLOAT_WORK_LIMIT As LongInt = 32000000
Const DECIMAL_FLOAT_DEPTH_LIMIT As Integer = 64

Type DecimalStringQuery
    PropertyRow As LongInt
    ExpressionId As LongInt
    Values(0 To 9) As LongInt
    StatusText As String
End Type

Private Function DecimalStringParameter(ByVal ProcedureId As LongInt) As Integer
    Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), "0")
    If FormalRow = 0 Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
    If Schema27Number(TypeRow, 5) <> 0 OrElse Schema27Number(TypeRow, 6) > 1 Then Return 0
    Return Schema20Choice(Schema27Value(TypeRow, 4), "|string|fixed-string|zstring|wstring|ustring|")
End Function

Private Function DecimalStringQueries(Queries() As DecimalStringQuery, ByRef Count As LongInt, _
    Heads() As LongInt, NextRows() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Count = 0
    Dim As LongInt Modules = Schema27Count("M"), Total
    Dim As LongInt Counts(0 To Modules), Bases(0 To Modules), Observed(0 To Modules)
    ReDim Heads(0 To Schema27Count("E"))
    For ModuleOrdinal As LongInt = 1 To Modules
        If ExpressionReceiptCapability(ModuleOrdinal, "constructor-string-inputs") = 0 Then
            FailureText = "decimal constructor string lookup observations are unavailable": Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "decimal constructor count budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3), Prefix = "constructor-string-query-count:"
        If Left(KeyText, Len(Prefix)) = Prefix Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal, Value
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse ModuleOrdinal < 1 OrElse ModuleOrdinal > Modules OrElse _
               Mid(KeyText, Len(Prefix) + 1) <> LTrim(Str(ModuleOrdinal)) OrElse Counts(ModuleOrdinal) <> 0 OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), Value) = 0 OrElse Value < 0 OrElse Value > Schema27Count("K") Then
                FailureText = "decimal constructor query count is invalid": Return 0
            End If
            Counts(ModuleOrdinal) = Value + 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To Modules
        If Counts(ModuleOrdinal) = 0 Then FailureText = "decimal constructor query count is missing": Return 0
        Counts(ModuleOrdinal) -= 1: Bases(ModuleOrdinal) = Total: Total += Counts(ModuleOrdinal)
        If Total > Schema27Count("K") Then FailureText = "decimal constructor query count exceeds its model": Return 0
    Next ModuleOrdinal
    ' Most models have many unrelated properties and few constructor queries.
    ' Size the owned records by their independently checked count.
    ReDim Queries(0 To Total): ReDim NextRows(0 To Total)
    Dim As UByte Seen(0 To Total)
    Dim As LongInt EdgeHeads(0 To UBound(Heads)), EdgeNext(0 To Schema27RowCount), EdgeCount, UsedEdges
    Dim As LongInt EdgeRow = Schema27First("H")
    Do While EdgeRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "decimal constructor edge index budget exceeded": Return 0
        Dim As String RelationText = Schema27Value(EdgeRow, 5)
        If Left(RelationText, Len("constructor-string-original:")) = "constructor-string-original:" OrElse _
           Left(RelationText, Len("constructor-string-alternative:")) = "constructor-string-alternative:" Then
            Dim As LongInt ExpressionId = Schema27Number(EdgeRow, 2)
            If Schema27Value(EdgeRow, 1) <> "expression" OrElse Schema27Value(EdgeRow, 3) <> "symbol" OrElse _
               ExpressionId < 1 OrElse ExpressionId > UBound(EdgeHeads) Then
                FailureText = "decimal constructor edge identity is invalid": Return 0
            End If
            EdgeNext(EdgeRow) = EdgeHeads(ExpressionId): EdgeHeads(ExpressionId) = EdgeRow: EdgeCount += 1
        End If
        EdgeRow = Schema27Rows(EdgeRow).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "decimal constructor query budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3), Prefix = "constructor-string-query:"
        If Left(KeyText, Len(Prefix)) = Prefix Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal, Ordinal, ExpressionId
            If Schema27Value(RowIndex, 1) <> "expression" OrElse ModuleOrdinal < 1 OrElse ModuleOrdinal > Modules OrElse _
               FblintParseSemanticInteger(Mid(KeyText, Len(Prefix) + 1), Ordinal) = 0 OrElse Ordinal < 1 OrElse Ordinal > Counts(ModuleOrdinal) OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 2), ExpressionId) = 0 OrElse ExpressionId < 1 OrElse ExpressionId > UBound(Heads) Then
                FailureText = "decimal constructor query identity is invalid": Return 0
            End If
            If Seen(Bases(ModuleOrdinal) + Ordinal) Then FailureText = "decimal constructor query is repeated": Return 0
            Seen(Bases(ModuleOrdinal) + Ordinal) = 1: Observed(ModuleOrdinal) += 1
            Count += 1
            With Queries(Count)
                .PropertyRow = RowIndex: .ExpressionId = ExpressionId
                Dim As String Payload, Encoded = Schema27Value(RowIndex, 4)
                If Len(Encoded) > 1024 OrElse FblintSemanticDecodeField(Encoded, Payload) = 0 Then
                    FailureText = "decimal constructor query payload is invalid": Return 0
                End If
                If FblintTsvFieldCount(Payload) <> 10 Then FailureText = "decimal constructor query payload is incomplete": Return 0
                For FieldIndex As Integer = 0 To 9
                    If FieldIndex = 6 Then
                        .StatusText = FblintTsvField(Payload, FieldIndex)
                    ElseIf FieldIndex = 4 Then
                        If FblintParseSemanticSignedInteger(FblintTsvField(Payload, FieldIndex), .Values(FieldIndex)) = 0 Then
                            FailureText = "decimal constructor argument mode is invalid": Return 0
                        End If
                    ElseIf FblintParseSemanticInteger(FblintTsvField(Payload, FieldIndex), .Values(FieldIndex)) = 0 Then
                        FailureText = "decimal constructor query integer is invalid": Return 0
                    End If
                Next FieldIndex
                If .Values(0) <> 1 OrElse .Values(3) < 1 OrElse .Values(4) < -1 OrElse .Values(4) > 4 OrElse .Values(7) < 0 OrElse _
                   Schema20Choice(.StatusText, "|selected|inaccessible|ambiguous|no-match|") = 0 Then
                    FailureText = "decimal constructor query state is invalid": Return 0
                End If
                Dim As SemanticExpressionFact InputFact
                If SemanticExpressionRead(ExpressionId, InputFact) = 0 OrElse InputFact.Dtype <> .Values(9) OrElse _
                   (InputFact.Primitive <> "single" AndAlso InputFact.Primitive <> "double") OrElse InputFact.PointerDepth <> 0 Then
                    FailureText = "decimal constructor query source type is invalid": Return 0
                End If
                For FieldIndex As Integer = 1 To 2
                    .Values(FieldIndex) = NativeLifetimeIdentity(.Values(FieldIndex), FailureText)
                    If Len(FailureText) Then Return 0
                Next FieldIndex
                If ContractSymbols(.Values(1)).ProcedureKind <> "constructor" OrElse ContractSymbols(.Values(1)).OwnerId <> .Values(2) OrElse _
                   ContractSymbols(.Values(2)).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
                    FailureText = "decimal constructor query owner is invalid": Return 0
                End If
                If .Values(5) > 0 Then
                    .Values(5) = NativeLifetimeIdentity(.Values(5), FailureText): If Len(FailureText) Then Return 0
                    If ContractSymbols(.Values(5)).ProcedureKind <> "constructor" OrElse ContractSymbols(.Values(5)).OwnerId <> .Values(2) Then
                        FailureText = "decimal string alternative owner is invalid": Return 0
                    End If
                End If
                If ((.StatusText = "selected" OrElse .StatusText = "inaccessible") <> (.Values(5) > 0)) Then
                    FailureText = "decimal string alternative state is inconsistent": Return 0
                End If
                Dim As LongInt Edge = EdgeHeads(ExpressionId), OriginalEdges, AlternativeEdges
                Do While Edge > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "decimal constructor query edge budget exceeded": Return 0
                    If Schema27Value(Edge, 1) = "expression" AndAlso Schema27Number(Edge, 2) = ExpressionId AndAlso Schema27Value(Edge, 3) = "symbol" Then
                        If Schema27Value(Edge, 5) = "constructor-string-original:" + LTrim(Str(Ordinal)) Then
                            If Schema27Number(Edge, 4) <> .Values(1) Then FailureText = "decimal original constructor edge disagrees": Return 0
                            OriginalEdges += 1
                        ElseIf Schema27Value(Edge, 5) = "constructor-string-alternative:" + LTrim(Str(Ordinal)) Then
                            If Schema27Number(Edge, 4) <> .Values(5) Then FailureText = "decimal alternative constructor edge disagrees": Return 0
                            AlternativeEdges += 1
                        End If
                    End If
                    Edge = EdgeNext(Edge)
                Loop
                If OriginalEdges <> 1 OrElse AlternativeEdges <> IIf(.Values(5) > 0, 1, 0) Then
                    FailureText = "decimal constructor query edges are incomplete": Return 0
                End If
                UsedEdges += OriginalEdges + AlternativeEdges
            End With
            NextRows(Count) = Heads(ExpressionId): Heads(ExpressionId) = Count
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To Modules
        If Observed(ModuleOrdinal) <> Counts(ModuleOrdinal) Then FailureText = "decimal constructor query coverage is incomplete": Return 0
    Next ModuleOrdinal
    If UsedEdges <> EdgeCount Then FailureText = "decimal constructor query edge coverage is incomplete": Return 0
    Return -1
End Function

#EndIf
' end of fb_linter_decimal_float_inputs.bi
