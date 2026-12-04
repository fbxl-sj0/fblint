' Project: fb-linter property result policy
' File: fb_linter_property_result.bi
' Purpose: Review implemented property getters without result-producing syntax.
' Responsibilities: Accepted headers, result closure, body content and termination.
' This file intentionally does NOT prove every result path or rewrite getters.
#Ifndef FB_LINTER_PROPERTY_RESULT_BI
#Define FB_LINTER_PROPERTY_RESULT_BI

Const PROPERTY_RESULT_WORK_LIMIT As LongInt = 32000000
Const PROPERTY_RESULT_SITE_LIMIT As Integer = 100000

Type PropertyResultFacts
    BodyRow As LongInt
    HasContent As Integer
    HasResult As Integer
    HasTermination As Integer
    HasAssembly As Integer
End Type

Private Function PropertyResultCoverage(Facts() As PropertyResultFacts, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As FunctionResultInput Inputs()
    If IndexFunctionResultInputs(Inputs()) = 0 Then FailureText = "property result input closure is incomplete": Return 0
    For RowIndex As LongInt = 1 To Schema27RowCount
        If SemanticValueSpendWork(WorkLeft, "property result input budget exceeded", FailureText) = 0 Then Return 0
        If Inputs(RowIndex).PropertyRow > 0 Then
            Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(Inputs(RowIndex).ProcedureId)))
            Facts(ProcedureRow).HasResult = -1
        End If
    Next RowIndex
    Dim As UByte ClosingStatements()
    ReDim ClosingStatements(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("BEND")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "property result closing budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 1))
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
        If BlockRow = 0 OrElse StatementRow = 0 Then FailureText = "property result closing ownership is unavailable": Return 0
        ' An inline IF can close at its own opening statement. That is body
        ' content, unlike a separate END IF/PROPERTY dispatch.
        If Schema27Value(BlockRow, 3) <> Schema27Value(RowIndex, 2) Then ClosingStatements(StatementRow) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "property result body budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt ProcedureRow = Schema27Find("F", Schema27Value(RowIndex, 4))
        If Schema27Value(RowIndex, 5) = "assembly" Then Facts(ProcedureRow).HasAssembly = -1
        If Schema27Value(RowIndex, 5) = "procedure" Then
            If ProcedureRow = 0 OrElse Facts(ProcedureRow).BodyRow <> 0 OrElse _
               Schema27Find("BEND", Schema27Value(RowIndex, 1)) = 0 Then
                FailureText = "property result procedure body closure is incomplete": Return 0
            End If
            Facts(ProcedureRow).BodyRow = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "property result statement budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt ProcedureRow = Schema27Find("F", Schema27Value(RowIndex, 4))
        If ProcedureRow > 0 AndAlso Schema27Value(ProcedureRow, 2) = "property-get" AndAlso ClosingStatements(RowIndex) = 0 Then
            Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(RowIndex, 1))
            If Schema27Value(EndingRow, 3) <> "parsed" Then FailureText = "property result statement is unaccepted": Return 0
            Dim As String RouteText = Schema27Value(EndingRow, 2)
            If Schema20Choice(RouteText, "|label|aggregate-member|enumerator|") = 0 Then Facts(ProcedureRow).HasContent = -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String Keywords()
    If EmptyBodyKeywordNames(Keywords()) = 0 Then FailureText = "property result keyword identity is unavailable": Return 0
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "property result termination budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Number(RowIndex, 4) = 9 Then
            Dim As String NodeText = Schema27Value(RowIndex, 1)
            Dim As LongInt TargetRow = Schema27Find("T", Schema27Value(RowIndex, 9))
            If Schema27Value(Schema27Find("K", "node", NodeText, "call-kind"), 4) = "runtime" AndAlso _
               Schema27Value(TargetRow, 18) = "runtime" Then
                Dim As String AliasText = Schema27Value(TargetRow, 15)
                If Schema20Choice(AliasText, "|fb_End|fb_ErrorThrowAt|fb_ErrorThrowEx|") Then
                    ' MemorySemanticPhase bounds its cache by ContractNodes.
                    ' This consumer owns no contract projection, so resolve the
                    ' validated native node/phase edge directly instead.
                    Dim As LongInt PhaseRow = Schema27Find("PH", _
                        Schema27Value(Schema27Find("NP", NodeText), 2))
                    If PhaseRow = 0 Then FailureText = "property result termination phase is unavailable": Return 0
                    Dim As LongInt OwnerRow = Schema27Find("F", Schema27Value(PhaseRow, 2))
                    If Schema27Value(OwnerRow, 2) <> "property-get" Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", NodeText), 3))
                    Dim As LongInt ProcedureRow = Schema27Find("F", Schema27Value(StatementRow, 4))
                    If StatementRow = 0 OrElse ProcedureRow = 0 OrElse ProcedureRow <> OwnerRow Then _
                        FailureText = "property result termination owner is unavailable": Return 0
                    Dim As String KeywordText = EmptyBodyKeyword(StatementRow, Keywords())
                    If (AliasText = "fb_End" AndAlso KeywordText = "END") OrElse _
                       (AliasText <> "fb_End" AndAlso KeywordText = "ERROR") Then
                        If Schema27Number(PhaseRow, 4) <> 1 Then
                            FailureText = "property result termination phase is unaccepted": Return 0
                        End If
                        Facts(ProcedureRow).HasTermination = -1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub RunPropertyResultChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-RET-012"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "ret") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: property result policy requires complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 4) = {"function-result-inputs", "procedure-typing-inputs", _
        "statement-opening-tokens", "parsed-macro-expressions", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: property result policy requires " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = PROPERTY_RESULT_WORK_LIMIT, ByteCount, HeaderCount
    Dim As String FailureText
    Dim As ProcedureTypeInput Headers()
    Dim As PropertyResultFacts Facts()
    ReDim Facts(0 To Schema27RowCount)
    If IndexProcedureTypes(Headers(), HeaderCount) = 0 OrElse PropertyResultCoverage(Facts(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: property result header/body inputs are incomplete: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To HeaderCount
        If SemanticValueSpendWork(WorkLeft, "property result header budget exceeded", FailureText) = 0 Then Exit For
        With Headers(Slot)
            If .RoleText <> "definition" OrElse .KindText <> "property" Then Continue For
            Dim As String ProcedureText = Schema27Value(.PropertyRow, 2)
            Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
            If Schema27Value(ProcedureRow, 2) <> "property-get" Then Continue For
            Dim As LongInt BodyRow = Facts(ProcedureRow).BodyRow
            If BodyRow = 0 OrElse Schema27Value(BodyRow, 3) <> Schema27Value(.StatementRow, 1) Then
                FailureText = "property result getter definition owner is unavailable": Exit For
            End If
            If Facts(ProcedureRow).HasResult OrElse Facts(ProcedureRow).HasTermination OrElse _
               Facts(ProcedureRow).HasAssembly OrElse Facts(ProcedureRow).HasContent = 0 Then Continue For
            If (Schema27Number(Schema27Find("T", ProcedureText), 11) And &H80) <> 0 Then Continue For ' NAKED result ABI.
            If PendingCount >= PROPERTY_RESULT_SITE_LIMIT Then FailureText = "property result site limit exceeded": Exit For
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            Dim As AssignmentStorage Origin
            Origin.LocationRow = Schema27Find("LOC", "statement", Schema27Value(.StatementRow, 1), "opening-token")
            Origin.MacroOriginRow = Schema27Find("MR", "statement", Schema27Value(.StatementRow, 1), "start")
            If SelfAssignmentSite(Origin, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
            Pending(PendingCount).NameText = "Compiler-confirmed property getter " + Schema27Value(Schema27Find("T", ProcedureText), 2) + _
                " has body statements but no Return, result assignment or explicit END/ERROR operation. " + _
                "Review whether a result-producing implementation is missing. This does not prove every return path; no automatic rewrite."
            PendingCount += 1
        End With
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, .NameText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: property result publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, .NameText, "ret", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_property_result.bi
