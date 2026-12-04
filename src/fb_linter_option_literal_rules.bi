' Project: fb-linter option literal policies
' File: fb_linter_option_literal_rules.bi
' Purpose: Review omitted array lower bounds and OPTION ESCAPE string values.
' Responsibilities: Accepted grammar inputs, literal forms and fresh physical sites.
' This file intentionally does NOT recognize parentheses or escape spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_OPTION_LITERAL_RULES_BI
#Define FB_LINTER_OPTION_LITERAL_RULES_BI

Private Sub OptionLiteralPolicySite(ByRef Entry As ParsedLiteralInput, ByRef RootPath As String, _
    ByRef SitePath As String, ByRef SiteLine As Integer, ByRef SiteColumn As Integer)
    EmptyBodyReportSite RootPath, Entry.StatementRow, SitePath, SiteLine, SiteColumn
    If Entry.KindText <> "string-literal" Then Exit Sub
    Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(Entry.ExpressionId)))
    If Schema27Number(ExpressionRow, 2) <> 1 Then Exit Sub
    Dim As LongInt LineValue = Schema27Number(ExpressionRow, 4), ColumnValue = Schema27Number(ExpressionRow, 5)
    If LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Exit Sub
    SitePath = Schema27Value(ExpressionRow, 3): SiteLine = CInt(LineValue): SiteColumn = CInt(ColumnValue + 1)
End Sub

Private Function OptionLiteralContainsNull(ByVal ConstantRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As String ValueText = Schema27Value(ConstantRow, 4)
    Dim As Integer UnitWidth = IIf(Schema27Value(ConstantRow, 3) = "wide-units", 8, 2)
    Dim As String ZeroText = String(UnitWidth, "0")
    ' Wire values preserve embedded zero units. Compare aligned units; a
    ' substring spanning two nonzero bytes must not become a null escape.
    For Position As LongInt = 1 To Len(ValueText) Step UnitWidth
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Mid(ValueText, Position, UnitWidth) = ZeroText Then Return -1
    Next Position
    Return 0
End Function

Sub RunSemanticOptionLiteralChecks(ByRef RootPath As String)
    Dim As Integer CheckArray = RuleIsEnabled("FBL-OPT-003", "opt")
    Dim As Integer CheckSlash = RuleIsEnabled("FBL-OPT-005", "opt")
    Dim As Integer CheckNull = RuleIsEnabled("FBL-OPT-006", "opt")
    If Options.SemanticAnalysis = 0 OrElse (CheckArray = 0 AndAlso CheckSlash = 0 AndAlso CheckNull = 0) Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: OPTION literal policies require complete compiler statements for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If (CheckArray AndAlso Schema27Value(Schema27Find("CAP", ModuleText, "array-dimension-inputs"), 3) <> "available") OrElse _
           ((CheckSlash OrElse CheckNull) AndAlso Schema27Value(Schema27Find("CAP", ModuleText, "string-literal-inputs"), 3) <> "available") Then
            RecordAnalysisFailure "fb-linter: OPTION literal policies require original parser inputs for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As ParsedLiteralInput Inputs()
    Dim As LongInt InputCount, WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As String FailureText, KeywordNames(), SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If IndexParsedLiteralInputs(Inputs(), InputCount) = 0 OrElse EmptyBodyKeywordNames(KeywordNames()) = 0 Then
        RecordAnalysisFailure "fb-linter: original array/string inputs are incomplete for " + RootPath: Exit Sub
    End If
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As DeclarationTypeFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To Schema27RowCount)
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Inputs(Slot)
            If .KindText = "array-dimension" Then
                Dim As String KeywordText = EmptyBodyKeyword(.StatementRow, KeywordNames())
                If CheckArray AndAlso .FormText = "implicit" AndAlso (KeywordText = "DIM" OrElse KeywordText = "REDIM") Then
                    Dim As LongInt ConstantRow = Schema27Find("C", "expression", LTrim(Str(.ExpressionId)))
                    ' Preserve the existing one-element zero-bound exemption,
                    ' using the actual typed upper value rather than its text.
                    If Schema20Choice(Schema27Value(ConstantRow, 3), "|signed|unsigned|") AndAlso _
                       Schema27Value(ConstantRow, 4) = "0" Then Continue For
                    AddDeclarationTypeFinding Pending(), PendingCount, .StatementRow, 0, 0, "FBL-OPT-003", _
                        "Accepted array dimension uses the module's default lower bound; write both bounds when compatibility permits."
                End If
            ElseIf .EscapesActive AndAlso .HasSlash AndAlso .FormText = "escaped" Then
                If CheckSlash Then AddDeclarationTypeFinding Pending(), PendingCount, .StatementRow, Slot, 0, "FBL-OPT-005", _
                    "Parsed string literal contains backslashes with OPTION ESCAPE active; review the accepted escape interpretation."
                If CheckNull Then
                    Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(.ExpressionId)))
                    Dim As LongInt ConstantRow = Schema27Find("C", "symbol", Schema27Value(ExpressionRow, 13))
                    If OptionLiteralContainsNull(ConstantRow, WorkLeft) Then AddDeclarationTypeFinding Pending(), PendingCount, _
                        .StatementRow, Slot, 0, "FBL-OPT-006", "Parsed escaped string contains an embedded null value with OPTION ESCAPE active."
                End If
            End If
        End With
    Next Slot
    If WorkLeft < 0 Then FailureText = "OPTION literal traversal budget exceeded"
    If Len(FailureText) OrElse PendingCount < 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            Dim As ParsedLiteralInput SiteEntry
            SiteEntry.StatementRow = .StatementRow
            If .InputSlot > 0 Then SiteEntry = Inputs(.InputSlot)
            Dim As String SitePath = RootPath
            Dim As Integer SiteLine, SiteColumn
            OptionLiteralPolicySite SiteEntry, RootPath, SitePath, SiteLine, SiteColumn
            If SiteLine < 1 OrElse PlanFindingPublication(SitePath, SiteLine, SiteColumn, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: OPTION literal publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            Dim As ParsedLiteralInput SiteEntry
            SiteEntry.StatementRow = .StatementRow
            If .InputSlot > 0 Then SiteEntry = Inputs(.InputSlot)
            Dim As String SitePath = RootPath
            Dim As Integer SiteLine, SiteColumn
            OptionLiteralPolicySite SiteEntry, RootPath, SitePath, SiteLine, SiteColumn
            ConstantReportAt SitePath, SiteLine, SiteColumn, .RuleId, .MessageText, "opt"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_option_literal_rules.bi
