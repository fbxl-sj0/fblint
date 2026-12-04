' Project: fb-linter compiler integration
' File: fb_linter_semantic_array_subscripts.bi
' Purpose: Validate original array subscript groups before offset lowering.
' Responsibilities: Rank, selected element, input ownership and array closure.
' This file intentionally does NOT derive indices from byte offsets.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_ARRAY_SUBSCRIPTS_BI
#Define FB_LINTER_SEMANTIC_ARRAY_SUBSCRIPTS_BI

Function Schema27ArrayRankIndex(Ranks() As LongInt, Modules() As LongInt) As Integer
    ReDim Ranks(0 To FBLINT_MAX_SEMANTIC_SYMBOL_TYPES)
    ReDim Modules(0 To FBLINT_MAX_SEMANTIC_SYMBOL_TYPES)
    Dim As LongInt RowIndex = Schema27First("A")
    Do While RowIndex > 0
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 1))
        If SymbolId < 1 OrElse SymbolId > UBound(Ranks) Then
            Schema27Failure = "array rank has invalid symbol id " + LTrim(Str(SymbolId))
            Return 0
        End If
        If SymbolRow = 0 Then
            Schema27Failure = "array rank references missing symbol " + Schema27Value(RowIndex, 1)
            Return 0
        End If
        If Schema27Rows(SymbolRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then
            Schema27Failure = "array rank crosses module boundary for symbol " + Schema27Value(RowIndex, 1)
            Return 0
        End If
        Ranks(SymbolId) = Schema27Number(RowIndex, 2)
        Modules(SymbolId) = Schema27Rows(RowIndex).ModuleOrdinal
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Forward declarations retain their original S type. The compiler's
    ' canonical relation identifies the completed aggregate without guessing
    ' from a repeated name or a later expression's selected type.
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Dim As String AliasKey = Schema27Key("array-forward-target", Schema27Value(RowIndex, 2))
            Dim As LongInt ExistingRow = Schema27Alias(AliasKey)
            If ExistingRow = 0 Then
                If Schema27AddAlias(RowIndex, AliasKey) = 0 Then Return 0
            ElseIf Schema27Value(ExistingRow, 4) <> Schema27Value(RowIndex, 4) Then
                Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateArraySubscript(ByVal RowIndex As LongInt, Fields() As String, _
    Ranks() As LongInt, Modules() As LongInt) As Integer
    If Fields(1) <> "expression" Then Return 0
    Dim As LongInt ExpressionRow = Schema27Subject("expression", Fields(2))
    Dim As LongInt SymbolProperty = Schema27Find("K", "expression", Fields(2), "array-subscript-symbol")
    Dim As LongInt RankProperty = Schema27Find("K", "expression", Fields(2), "array-subscript-rank")
    If ExpressionRow = 0 OrElse SymbolProperty = 0 OrElse RankProperty = 0 Then Return 0
    Dim As String SymbolText = Schema27Value(SymbolProperty, 4)
    Dim As String RankText = Schema27Value(RankProperty, 4)
    If Schema20Decimal(SymbolText, 0) = 0 OrElse Schema20Decimal(RankText, 0) = 0 Then Return 0
    Dim As LongInt SymbolId = Schema27Number(SymbolProperty, 4)
    Dim As LongInt RankValue = Schema27Number(RankProperty, 4)
    If SymbolId < 1 OrElse SymbolId > UBound(Ranks) OrElse RankValue < 1 OrElse RankValue > 8 Then Return 0
    Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
    If Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(SymbolProperty).ModuleOrdinal <> ModuleOrdinal OrElse _
       Schema27Rows(RankProperty).ModuleOrdinal <> ModuleOrdinal OrElse Modules(SymbolId) <> ModuleOrdinal OrElse _
       (Ranks(SymbolId) <> -1 AndAlso Ranks(SymbolId) <> RankValue) OrElse _
       Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "array-subscript-inputs"), 3) <> "available" Then Return 0
    Dim As LongInt SymbolRow = Schema27Subject("symbol", SymbolText)
    If Schema27Number(SymbolRow, 3) <> 1 AndAlso Schema27Number(SymbolRow, 3) <> 12 Then Return 0
    Dim As LongInt SymbolType = Schema27Number(SymbolRow, 4), SymbolSubtype = Schema27Number(SymbolRow, 5)
    ' Native datatype 23 is a forward type; 20 is a resolved aggregate.
    ' Opaque pointer arrays can retain their original forward type. Resolve
    ' only a selected aggregate, preserving every pointer and const flag.
    If (SymbolType And 31) = 23 AndAlso (Schema27Number(ExpressionRow, 12) And 31) = 20 Then
        Dim As Integer Depth
        Do
            Dim As LongInt AliasRow = Schema27Alias(Schema27Key("array-forward-target", LTrim(Str(SymbolSubtype))))
            If AliasRow = 0 Then Return 0
            SymbolSubtype = Schema27Number(AliasRow, 4)
            Depth += 1
            If Depth > 32 Then Return 0
            If Schema27Alias(Schema27Key("array-forward-target", LTrim(Str(SymbolSubtype)))) = 0 Then Exit Do
        Loop
        Dim As LongInt ResolvedRow = Schema27Subject("symbol", LTrim(Str(SymbolSubtype)))
        If ResolvedRow = 0 Then Return 0
        If Schema27Rows(ResolvedRow).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27Number(ResolvedRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then Return 0
        SymbolType = (SymbolType And Not 31ll) Or (Schema27Number(ResolvedRow, 4) And 31)
    End If
    If (Schema27Number(ExpressionRow, 12) And Not &H200ll) <> (SymbolType And Not &H200ll) OrElse _
       Schema27Number(ExpressionRow, 14) <> SymbolSubtype Then Return 0
    Dim As String StatementText = Schema27Value(Schema27Find("OWN", "expression", Fields(2)), 3)
    If Len(StatementText) = 0 OrElse Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" Then Return 0
    If Fields(3) <> "array-subscript-symbol" AndAlso Fields(3) <> "array-subscript-rank" Then
        Dim As String DimensionText
        If Left(Fields(3), 22) = "array-subscript-index:" Then
            DimensionText = Mid(Fields(3), 23)
        ElseIf Left(Fields(3), 31) = "array-subscript-selected-index:" Then
            DimensionText = Mid(Fields(3), 32)
        Else
            Return 0
        End If
        If Schema20Decimal(DimensionText, 0) = 0 OrElse ValLng(DimensionText) >= RankValue Then Return 0
    End If
    For Dimension As LongInt = 0 To RankValue - 1
        Dim As LongInt InputProperty = Schema27Find("K", "expression", Fields(2), "array-subscript-index:" + LTrim(Str(Dimension)))
        Dim As String InputText = Schema27Value(InputProperty, 4)
        If InputProperty = 0 OrElse Schema20Decimal(InputText, 0) = 0 Then Return 0
        Dim As LongInt InputRow = Schema27Subject("expression", InputText)
        If InputRow = 0 OrElse Schema27Number(InputRow, 1) >= Schema27Number(ExpressionRow, 1) OrElse _
           Schema27Rows(InputRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(InputProperty).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27Value(Schema27Find("OWN", "expression", InputText), 3) <> StatementText Then Return 0
        Dim As LongInt SelectedProperty = Schema27Find("K", "expression", Fields(2), "array-subscript-selected-index:" + LTrim(Str(Dimension)))
        Dim As String SelectedText = Schema27Value(SelectedProperty, 4)
        If SelectedProperty = 0 OrElse Schema20Decimal(SelectedText, 0) = 0 Then Return 0
        Dim As LongInt SelectedRow = Schema27Subject("expression", SelectedText)
        If SelectedRow = 0 OrElse Schema27Number(SelectedRow, 1) < Schema27Number(InputRow, 1) OrElse _
           Schema27Number(SelectedRow, 1) >= Schema27Number(ExpressionRow, 1) OrElse _
           (Schema27Number(SelectedRow, 12) And &H1FF) <> 8 OrElse Schema27Number(SelectedRow, 14) <> 0 OrElse _
           Schema27Rows(SelectedRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(SelectedProperty).ModuleOrdinal <> ModuleOrdinal OrElse _
           Schema27Value(Schema27Find("OWN", "expression", SelectedText), 3) <> StatementText Then Return 0
    Next Dimension
    Return -1
End Function

Function Schema27ValidateArraySubscriptCoverage() As Integer
    Dim As UByte Marked()
    ReDim Marked(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 5) = "array-subscript" Then
            Dim As LongInt ExpressionRow = Schema27Subject("expression", Schema27Value(RowIndex, 4))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse _
               Schema27Value(RowIndex, 6) <> "0" OrElse ExpressionRow = 0 OrElse Marked(ExpressionRow) Then Return 0
            Dim As LongInt SymbolProperty = Schema27Find("K", "expression", Schema27Value(RowIndex, 4), "array-subscript-symbol")
            If SymbolProperty = 0 OrElse Schema27Value(SymbolProperty, 4) <> Schema27Value(RowIndex, 2) OrElse _
               Schema27Rows(ExpressionRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
            Marked(ExpressionRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 3) = "array-subscript-symbol" Then
            If Marked(Schema27Subject("expression", Schema27Value(RowIndex, 2))) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_array_subscripts.bi
