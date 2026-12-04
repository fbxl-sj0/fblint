' Project: fb-linter routine body policy
' File: fb_linter_empty_routine_rules.bi
' Purpose: Identify explicitly defined routines with no accepted body statements.
' Responsibilities: Original definitions, parser body ownership and fresh sites.
' This file intentionally does NOT count synthesized AST initialization as source.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_EMPTY_ROUTINE_RULES_BI
#Define FB_LINTER_EMPTY_ROUTINE_RULES_BI

Sub RunSemanticEmptyRoutineChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-METH-001", "method") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: empty routine policy requires accepted compiler bodies for " + RootPath: Exit Sub
    End If
    Dim As ProcedureTypeInput Headers()
    Dim As LongInt HeaderCount, WorkLeft = FormalSpanWorkBudget(), ByteCount
    If IndexProcedureTypes(Headers(), HeaderCount) = 0 Then
        RecordAnalysisFailure "fb-linter: original routine definitions are incomplete for " + RootPath: Exit Sub
    End If
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte EndStatements(), HasBody()
    ReDim EndStatements(0 To Schema27RowCount), HasBody(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("BEND")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 1))
        If Schema27Value(BlockRow, 5) = "procedure" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
            If StatementRow = 0 Then FailureText = "routine lacks an accepted closing statement": Exit Do
            EndStatements(StatementRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        ' Definitions enter their body after their header statement. The
        ' routine-closing statement belongs to the body but supplies no work.
        ' All other accepted declarations, labels and compound statements count.
        If EndStatements(RowIndex) = 0 AndAlso _
           Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 3) = "parsed" Then
            Dim As LongInt ProcedureRow = Schema27Find("F", Schema27Value(RowIndex, 4))
            If ProcedureRow > 0 Then HasBody(ProcedureRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As DeclarationTypeFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To HeaderCount)
    For Slot As LongInt = 1 To HeaderCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Headers(Slot)
            If .RoleText <> "definition" Then Continue For
            Dim As LongInt ProcedureRow = Schema27Find("F", Schema27Value(.SymbolRow, 1))
            If ProcedureRow = 0 Then FailureText = "routine definition has no compiler signature": Exit For
            If HasBody(ProcedureRow) = 0 Then AddDeclarationTypeFinding Pending(), PendingCount, .StatementRow, 0, 0, _
                "FBL-METH-001", "Accepted " + .KindText + " definition has no body statements; verify that the stub is intentional."
        End With
    Next Slot
    If WorkLeft < 0 Then FailureText = "empty routine traversal budget exceeded"
    If Len(FailureText) OrElse PendingCount < 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            Dim As String SitePath = RootPath
            Dim As Integer SiteLine, SiteColumn
            EmptyBodyReportSite RootPath, .StatementRow, SitePath, SiteLine, SiteColumn
            If SiteLine < 1 OrElse PlanFindingPublication(SitePath, SiteLine, SiteColumn, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: empty routine publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            Dim As String SitePath = RootPath
            Dim As Integer SiteLine, SiteColumn
            EmptyBodyReportSite RootPath, .StatementRow, SitePath, SiteLine, SiteColumn
            ConstantReportAt SitePath, SiteLine, SiteColumn, .RuleId, .MessageText, "method"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_empty_routine_rules.bi
