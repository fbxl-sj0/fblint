' Project: fb-linter array module policies
' File: fb_linter_array_module_rules.bi
' Purpose: Review accepted implicit dimensions and module bound conventions.
' Responsibilities: Parser-owned bounds, effective dialects and actual bound queries.
' This file intentionally does NOT parse parentheses or infer array traversal.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ARRAY_MODULE_RULES_BI
#Define FB_LINTER_ARRAY_MODULE_RULES_BI

Sub RunSemanticArrayModuleChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticArrayModuleRulesEnabled() = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    Dim As Integer CheckBase = (Options.EnableQbCompat OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL520", "arrays")
    Dim As Integer CheckQueries = RuleIsEnabled("FBL521", "arrays")
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "array-dimension-inputs") = 0 OrElse _
           (CheckBase AndAlso ExpressionReceiptCapability(ModuleOrdinal, "option-declaration-routes") = 0) OrElse _
           (CheckQueries AndAlso ExpressionReceiptCapability(ModuleOrdinal, "array-bound-query-inputs") = 0) Then
            RecordAnalysisFailure "fb-linter: array module policies require original compiler inputs for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As ParsedLiteralInput Inputs()
    Dim As LongInt InputCount, WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As Long OptionRoutes()
    Dim As String KeywordNames(), FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If IndexParsedLiteralInputs(Inputs(), InputCount) = 0 OrElse EmptyBodyKeywordNames(KeywordNames()) = 0 Then
        RecordAnalysisFailure "fb-linter: array module inputs are incomplete for " + RootPath: Exit Sub
    End If
    If CheckBase AndAlso IndexOptionRoutes(OptionRoutes()) = 0 Then
        RecordAnalysisFailure "fb-linter: array module OPTION routes are incomplete for " + RootPath: Exit Sub
    End If
    Dim As Long ModuleCount = Schema27Count("M")
    Dim As UByte HasBase(), HasQuery()
    Dim As Long FirstImplicit(), FirstResize()
    ReDim HasBase(0 To ModuleCount), HasQuery(0 To ModuleCount)
    ReDim FirstImplicit(0 To ModuleCount), FirstResize(0 To ModuleCount)
    Dim As LongInt RowIndex = Schema27First("ST")
    If CheckBase Then
        Do While RowIndex > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
            Dim As Long ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If OptionRoutes(RowIndex) > 0 AndAlso Schema27Number(OptionRoutes(RowIndex), 4) = OPTION_ROUTE_BASE Then HasBase(ModuleOrdinal) = 1
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If
    If CheckQueries Then
        RowIndex = Schema27First("K")
        Do While RowIndex > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
            ' These receipts survive static folding and represent real LBOUND
            ' or UBOUND queries. Either query satisfies the existing module
            ' convention; this policy makes no claim about traversal or CFG.
            If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "array-bound-kind" Then _
                HasQuery(Schema27Rows(RowIndex).ModuleOrdinal) = 1
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Inputs(Slot)
            If .KindText <> "array-dimension" OrElse .FormText <> "implicit" Then Continue For
            Dim As String KeywordText = EmptyBodyKeyword(.StatementRow, KeywordNames())
            If KeywordText <> "DIM" AndAlso KeywordText <> "STATIC" AndAlso KeywordText <> "REDIM" Then Continue For
            Dim As Long ModuleOrdinal = Schema27Rows(.StatementRow).ModuleOrdinal
            Dim As LongInt LanguageRow = Schema27Find("OPT", Schema27Value(.StatementRow, 6), "compiler", "lang")
            ' Modern FB has explicit declarations and rejects OPTION BASE.
            ' Compatibility advice applies only where that directive exists.
            If CheckBase AndAlso Schema27Number(LanguageRow, 4) > 0 AndAlso FirstImplicit(ModuleOrdinal) = 0 Then _
                FirstImplicit(ModuleOrdinal) = .StatementRow
            If CheckQueries AndAlso KeywordText = "REDIM" AndAlso FirstResize(ModuleOrdinal) = 0 Then _
                FirstResize(ModuleOrdinal) = .StatementRow
        End With
    Next Slot
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: array module traversal budget exceeded for " + RootPath: Exit Sub
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As DeclarationTypeFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To ModuleCount * 2)
    For ModuleOrdinal As Long = 1 To ModuleCount
        If FirstImplicit(ModuleOrdinal) > 0 AndAlso HasBase(ModuleOrdinal) = 0 Then _
            AddDeclarationTypeFinding Pending(), PendingCount, FirstImplicit(ModuleOrdinal), 0, 0, "FBL520", _
                "Compiler-selected compatibility module uses implicit array lower bounds without an accepted OPTION BASE."
        If FirstResize(ModuleOrdinal) > 0 AndAlso HasQuery(ModuleOrdinal) = 0 Then _
            AddDeclarationTypeFinding Pending(), PendingCount, FirstResize(ModuleOrdinal), 0, 0, "FBL521", _
                "Compiler-selected module resizes an array using an implicit lower bound and contains no accepted LBOUND or UBOUND query."
    Next ModuleOrdinal
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            Dim As String SitePath
            Dim As Integer SiteLine, SiteColumn
            EmptyBodyReportSite RootPath, .StatementRow, SitePath, SiteLine, SiteColumn
            If SiteLine < 1 OrElse PlanFindingPublication(SitePath, SiteLine, SiteColumn, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: array module publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            Dim As String SitePath
            Dim As Integer SiteLine, SiteColumn
            EmptyBodyReportSite RootPath, .StatementRow, SitePath, SiteLine, SiteColumn
            ConstantReportAt SitePath, SiteLine, SiteColumn, .RuleId, .MessageText, "arrays"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_array_module_rules.bi
