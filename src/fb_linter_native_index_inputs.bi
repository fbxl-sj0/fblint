' Project: fb-linter native index policies
' File: fb_linter_native_index_inputs.bi
' Purpose: Validate original and selected compiler index observations.
' Responsibilities: Family closure, dimension pairs and exact source ownership.
' This file intentionally does NOT reconstruct indexes from native offsets.
#Ifndef FB_LINTER_NATIVE_INDEX_INPUTS_BI
#Define FB_LINTER_NATIVE_INDEX_INPUTS_BI

Const NATIVE_INDEX_WORK_LIMIT As LongInt = 32000000

Private Function NativeIndexInputs(ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Modules = Schema27Count("M")
    Dim As LongInt Counts(0 To Modules, 0 To 3), Expected(0 To Modules, 0 To 3)
    Dim As UByte Closures(0 To Modules), Marked(0 To Schema27RowCount)
    Dim As LongInt EdgeHeads(0 To Schema27RowCount), NextEdges(0 To Schema27RowCount), EdgeCount, UsedEdges
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Left(Schema27Value(RowIndex, 5), Len("native-index-conversion:")) = "native-index-conversion:" Then
            Dim As LongInt ResultRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "expression" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse _
               ResultRow = 0 OrElse Schema27Rows(ResultRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then
                FailureText = "native index edge owner is invalid": Return 0
            End If
            NextEdges(RowIndex) = EdgeHeads(ResultRow): EdgeHeads(ResultRow) = RowIndex: EdgeCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If KeyText = "native-index-kind" Then
            Dim As SemanticExpressionFact ResultFact
            If Schema27Value(RowIndex, 1) <> "expression" OrElse SemanticExpressionRead(Schema27Number(RowIndex, 2), ResultFact) = 0 OrElse _
               ResultFact.ModuleOrdinal <> ModuleOrdinal OrElse Marked(ResultFact.RowIndex) Then
                FailureText = "native index group owner is invalid": Return 0
            End If
            Dim As String KindText = Schema27Value(RowIndex, 4), IdentityText = Schema27Value(RowIndex, 2)
            Dim As LongInt RankRow = Schema27Find("K", "expression", IdentityText, "native-index-rank"), RankValue
            If RankRow = 0 OrElse Schema27Rows(RankRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               FblintParseSemanticInteger(Schema27Value(RankRow, 4), RankValue) = 0 OrElse RankValue < 1 OrElse RankValue > 8 Then
                FailureText = "native index rank is invalid": Return 0
            End If
            Dim As Integer CountSlot
            Select Case KindText
            Case "array"
                CountSlot = 0
                If Schema27Number(Schema27Find("K", "expression", IdentityText, "array-subscript-rank"), 4) <> RankValue OrElse _
                   Schema27Find("K", "expression", IdentityText, "array-subscript-symbol") = 0 Then
                    FailureText = "native array index group disagrees with its source": Return 0
                End If
                Counts(ModuleOrdinal, 1) += RankValue
            Case "string": CountSlot = 2
            Case "pointer": CountSlot = 3
            Case Else: FailureText = "native index kind is invalid": Return 0
            End Select
            If CountSlot > 0 AndAlso RankValue <> 1 Then FailureText = "native scalar index rank is invalid": Return 0
            Counts(ModuleOrdinal, CountSlot) += 1: Marked(ResultFact.RowIndex) = 1
            Dim As UByte Seen(0 To 7)
            Dim As LongInt Edge = EdgeHeads(ResultFact.RowIndex), Observed
            Do While Edge > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                Dim As String OrdinalText = Mid(Schema27Value(Edge, 5), Len("native-index-conversion:") + 1)
                Dim As LongInt Ordinal
                If FblintParseSemanticInteger(OrdinalText, Ordinal) = 0 OrElse Ordinal < 0 OrElse Ordinal >= RankValue OrElse _
                   OrdinalText <> LTrim(Str(Ordinal)) OrElse Seen(Ordinal) Then
                    FailureText = "native index dimension edge is invalid": Return 0
                End If
                Seen(Ordinal) = 1: Observed += 1: UsedEdges += 1
                Dim As LongInt OriginalRow = Schema27Find("K", "expression", IdentityText, "native-index-original:" + OrdinalText)
                Dim As LongInt SelectedRow = Schema27Find("K", "expression", IdentityText, "native-index-selected:" + OrdinalText)
                Dim As SemanticExpressionFact OriginalFact, SelectedFact
                If OriginalRow = 0 OrElse SelectedRow = 0 OrElse Schema27Rows(OriginalRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Rows(SelectedRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Value(OriginalRow, 4) <> Schema27Value(Edge, 4) OrElse Schema27Value(SelectedRow, 4) <> Schema27Value(Edge, 6) OrElse _
                   SemanticExpressionRead(Schema27Number(OriginalRow, 4), OriginalFact) = 0 OrElse _
                   SemanticExpressionRead(Schema27Number(SelectedRow, 4), SelectedFact) = 0 Then
                    FailureText = "native index typed pair is incomplete": Return 0
                End If
                If OriginalFact.ModuleOrdinal <> ModuleOrdinal OrElse SelectedFact.ModuleOrdinal <> ModuleOrdinal OrElse _
                   OriginalFact.Identity > SelectedFact.Identity OrElse SelectedFact.Identity >= ResultFact.Identity OrElse _
                   OriginalFact.StatementRow = 0 OrElse OriginalFact.StatementRow <> SelectedFact.StatementRow OrElse _
                   OriginalFact.StatementRow <> ResultFact.StatementRow OrElse SelectedFact.PointerDepth <> 0 OrElse _
                   SelectedFact.SubtypeId <> 0 OrElse SelectedFact.Primitive <> "integer" OrElse _
                   SelectedFact.HasStorageBytes = 0 OrElse SelectedFact.StorageBytes <> Schema27Number(Schema27Find("Q", LTrim(Str(ModuleOrdinal))), 6) Then
                    FailureText = "native index conversion type or ownership is invalid": Return 0
                End If
                Dim As String OriginalKey, SelectedKey
                If KindText = "array" Then
                    OriginalKey = "array-subscript-index:" + OrdinalText: SelectedKey = "array-subscript-selected-index:" + OrdinalText
                Else
                    OriginalKey = KindText + "-index-index"
                End If
                If Schema27Value(Schema27Find("K", "expression", IdentityText, OriginalKey), 4) <> LTrim(Str(OriginalFact.Identity)) Then
                    FailureText = "native index original input disagrees": Return 0
                End If
                If Len(SelectedKey) Then
                    If Schema27Value(Schema27Find("K", "expression", IdentityText, SelectedKey), 4) <> LTrim(Str(SelectedFact.Identity)) Then
                        FailureText = "native array selected index disagrees": Return 0
                    End If
                End If
                Edge = NextEdges(Edge)
            Loop
            If Observed <> RankValue Then FailureText = "native index dimension coverage is incomplete": Return 0
        ElseIf Left(KeyText, Len("native-index-counts:")) = "native-index-counts:" Then
            Dim As LongInt NamespaceRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            Dim As String Payload, Encoded = Schema27Value(RowIndex, 4)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse NamespaceRow = 0 OrElse Schema27Number(NamespaceRow, 3) <> 8 OrElse _
               Schema27Rows(NamespaceRow).ModuleOrdinal <> ModuleOrdinal OrElse Closures(ModuleOrdinal) OrElse _
               Mid(KeyText, Len("native-index-counts:") + 1) <> LTrim(Str(ModuleOrdinal)) OrElse Len(Encoded) > 256 OrElse _
               FblintSemanticDecodeField(Encoded, Payload) = 0 OrElse FblintTsvFieldCount(Payload) <> 5 OrElse FblintTsvField(Payload, 0) <> "1" Then
                FailureText = "native index count closure is invalid": Return 0
            End If
            For Position As Integer = 0 To 3
                If FblintParseSemanticInteger(FblintTsvField(Payload, Position + 1), Expected(ModuleOrdinal, Position)) = 0 OrElse _
                   Expected(ModuleOrdinal, Position) > Schema27Count("E") Then
                    FailureText = "native index count is invalid": Return 0
                End If
            Next Position
            Closures(ModuleOrdinal) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To Modules
        If Closures(ModuleOrdinal) = 0 Then FailureText = "native index count closure is missing": Return 0
        For Position As Integer = 0 To 3
            If Counts(ModuleOrdinal, Position) <> Expected(ModuleOrdinal, Position) Then FailureText = "native index observation counts disagree": Return 0
        Next Position
    Next ModuleOrdinal
    If UsedEdges <> EdgeCount Then FailureText = "native index edge coverage is incomplete": Return 0
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If KeyText = "array-subscript-symbol" OrElse KeyText = "string-index-index" OrElse KeyText = "pointer-index-index" Then
            Dim As LongInt ResultRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            If ResultRow = 0 OrElse Marked(ResultRow) = 0 Then
                FailureText = "native index source group lacks its conversion observations": Return 0
            End If
        End If
        If Left(KeyText, Len("native-index-")) = "native-index-" AndAlso Left(KeyText, Len("native-index-counts:")) <> "native-index-counts:" Then
            Dim As LongInt ResultRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "expression" OrElse ResultRow = 0 OrElse Marked(ResultRow) = 0 Then
                FailureText = "native index property has no complete group": Return 0
            End If
            If KeyText <> "native-index-kind" AndAlso KeyText <> "native-index-rank" Then
                Dim As String Prefix = "native-index-original:"
                If Left(KeyText, Len("native-index-selected:")) = "native-index-selected:" Then Prefix = "native-index-selected:"
                Dim As LongInt Ordinal
                If Left(KeyText, Len(Prefix)) <> Prefix OrElse FblintParseSemanticInteger(Mid(KeyText, Len(Prefix) + 1), Ordinal) = 0 OrElse _
                   Mid(KeyText, Len(Prefix) + 1) <> LTrim(Str(Ordinal)) OrElse _
                   Ordinal >= Schema27Number(Schema27Find("K", "expression", Schema27Value(RowIndex, 2), "native-index-rank"), 4) Then
                    FailureText = "native index property dimension is invalid": Return 0
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "native index input budget exceeded": Return 0
    Return -1
End Function

#EndIf
' end of fb_linter_native_index_inputs.bi
