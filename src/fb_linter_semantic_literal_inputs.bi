' Project: fb-linter compiler grammar inputs
' File: fb_linter_semantic_literal_inputs.bi
' Purpose: Validate original array dimensions and directly parsed string tokens.
' Responsibilities: Statement ownership, typed expressions and exact group counts.
' This file intentionally does NOT parse bounds or decode escape spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_LITERAL_INPUTS_BI
#Define FB_LINTER_SEMANTIC_LITERAL_INPUTS_BI

Type ParsedLiteralInput
    PropertyRow As LongInt
    StatementRow As LongInt
    ExpressionId As LongInt
    Dimension As LongInt
    DefaultBase As LongInt
    KindText As String
    FormText As String
    HasSlash As Integer
    EscapesActive As Integer
End Type

Function IndexParsedLiteralInputs(Inputs() As ParsedLiteralInput, ByRef InputCount As LongInt) As Integer
    InputCount = 0
    ReDim Inputs(0 To Schema27Count("K"))
    Dim As Long ArrayCounts(), StringCounts()
    ReDim ArrayCounts(0 To Schema27RowCount), StringCounts(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = 16 * SCHEMA27_ROW_LIMIT, RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3), FamilyText, TailText
        Dim As Integer IsCount
        If Left(KeyText, Len("array-dimension-input:")) = "array-dimension-input:" Then
            FamilyText = "array-dimension": TailText = Mid(KeyText, Len("array-dimension-input:") + 1)
        ElseIf Left(KeyText, Len("string-literal-input:")) = "string-literal-input:" Then
            FamilyText = "string-literal": TailText = Mid(KeyText, Len("string-literal-input:") + 1)
        ElseIf Left(KeyText, Len("array-dimension-count:")) = "array-dimension-count:" Then
            FamilyText = "array-dimension": TailText = Mid(KeyText, Len("array-dimension-count:") + 1): IsCount = -1
        ElseIf Left(KeyText, Len("string-literal-count:")) = "string-literal-count:" Then
            FamilyText = "string-literal": TailText = Mid(KeyText, Len("string-literal-count:") + 1): IsCount = -1
        End If
        If Len(FamilyText) Then
            Dim As LongInt ColonPosition = InStr(TailText, ":"), StatementId, Ordinal
            Dim As String StatementText = TailText
            If IsCount = 0 Then
                If ColonPosition < 2 Then Return 0
                StatementText = Left(TailText, ColonPosition - 1)
                If AssignmentInputDecimal(Mid(TailText, ColonPosition + 1), 1, Ordinal) = 0 Then Return 0
            End If
            If AssignmentInputDecimal(StatementText, 1, StatementId) = 0 Then Return 0
            Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As String FeatureText = IIf(FamilyText = "array-dimension", "array-dimension-inputs", "string-literal-inputs")
            If StatementRow = 0 Then Return 0
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 2) <> Schema27Value(StatementRow, 4) OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), FeatureText), 3) <> "available" Then Return 0
            If IsCount Then
                Dim As LongInt Expected
                If AssignmentInputDecimal(Schema27Value(RowIndex, 4), 0, Expected) = 0 OrElse Expected > 2097152 Then Return 0
            Else
                Dim As String Payload = Schema27Value(RowIndex, 4)
                WorkLeft -= Len(Payload): If WorkLeft < 0 OrElse FblintTsvFieldCount(Payload) <> 4 Then Return 0
                InputCount += 1
                With Inputs(InputCount)
                    .PropertyRow = RowIndex: .StatementRow = StatementRow: .KindText = FamilyText
                    If FamilyText = "array-dimension" Then
                        If Ordinal <> ArrayCounts(StatementRow) + 1 Then Return 0
                        ArrayCounts(StatementRow) += 1
                        .FormText = FblintTsvField(Payload, 1)
                        If AssignmentInputDecimal(FblintTsvField(Payload, 0), 0, .Dimension) = 0 OrElse .Dimension > 7 OrElse _
                           AssignmentInputDecimal(FblintTsvField(Payload, 2), 0, .ExpressionId) = 0 OrElse _
                           FblintParseSemanticInteger(FblintTsvField(Payload, 3), .DefaultBase) = 0 Then Return 0
                        If .FormText <> "implicit" AndAlso .FormText <> "explicit" AndAlso .FormText <> "placeholder" Then Return 0
                        If .FormText = "placeholder" AndAlso .ExpressionId <> 0 Then Return 0
                        Dim As LongInt BaseRow = Schema27Find("OPT", Schema27Value(StatementRow, 6), "language-default", "base")
                        If BaseRow = 0 OrElse Schema27Number(BaseRow, 4) <> .DefaultBase Then Return 0
                    Else
                        If Ordinal <> StringCounts(StatementRow) + 1 Then Return 0
                        StringCounts(StatementRow) += 1
                        .FormText = FblintTsvField(Payload, 1)
                        If AssignmentInputDecimal(FblintTsvField(Payload, 0), 1, .ExpressionId) = 0 OrElse _
                           Schema20Choice(.FormText, "|plain|escaped|noescape|") = 0 OrElse _
                           Schema20Choice(FblintTsvField(Payload, 2), "|0|1|") = 0 OrElse _
                           Schema20Choice(FblintTsvField(Payload, 3), "|0|1|") = 0 Then Return 0
                        .HasSlash = CInt(ValInt(FblintTsvField(Payload, 2)))
                        .EscapesActive = CInt(ValInt(FblintTsvField(Payload, 3)))
                        Dim As LongInt EscapeRow = Schema27Find("OPT", Schema27Value(StatementRow, 6), "language-default", "escapestr")
                        If EscapeRow = 0 OrElse Abs(Schema27Number(EscapeRow, 4) <> 0) <> .EscapesActive Then Return 0
                    End If
                    If Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" Then Return 0
                    If .ExpressionId > 0 Then
                        Dim As String ExpressionText = LTrim(Str(.ExpressionId))
                        Dim As LongInt ExpressionRow = Schema27Find("E", ExpressionText)
                        If ExpressionRow = 0 OrElse Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                           Schema27Value(Schema27Find("OWN", "expression", ExpressionText), 3) <> StatementText Then Return 0
                        If FamilyText = "string-literal" Then
                            Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(ExpressionRow, 13))
                            Dim As LongInt ConstantRow = Schema27Find("C", "symbol", Schema27Value(ExpressionRow, 13))
                            If SymbolRow = 0 OrElse (Schema27Number(SymbolRow, 7) And &H400) = 0 OrElse _
                               Schema27Number(ExpressionRow, 8) <> 17 OrElse ConstantRow = 0 OrElse _
                               Schema20Choice(Schema27Value(ConstantRow, 3), "|bytes|wide-units|") = 0 Then Return 0
                        ElseIf (Schema27Number(ExpressionRow, 12) And &H1FF) <> 8 Then
                            Return 0
                        End If
                    End If
                End With
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        For FamilySlot As Integer = 0 To 1
            Dim As String FamilyText = IIf(FamilySlot = 0, "array-dimension", "string-literal")
            Dim As String FeatureText = FamilyText + "-inputs"
            If Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), FeatureText), 3) = "available" Then
                Dim As LongInt CountRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 4), FamilyText + "-count:" + Schema27Value(RowIndex, 1))
                Dim As LongInt Expected
                If CountRow = 0 Then Return 0
                If AssignmentInputDecimal(Schema27Value(CountRow, 4), 0, Expected) = 0 OrElse _
                   Expected <> IIf(FamilySlot = 0, ArrayCounts(RowIndex), StringCounts(RowIndex)) Then Return 0
            End If
        Next FamilySlot
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateParsedLiteralInputs() As Integer
    Dim As ParsedLiteralInput Inputs()
    Dim As LongInt InputCount
    Return IndexParsedLiteralInputs(Inputs(), InputCount)
End Function

#EndIf
' end of fb_linter_semantic_literal_inputs.bi
