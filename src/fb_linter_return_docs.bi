' Project: fb-linter return documentation
' File: fb_linter_return_docs.bi
' Purpose: Compare structured return comments with native procedure results.
' Responsibilities: Compiler ownership, prototype/body joins and atomic findings.
' This file intentionally does NOT parse BASIC declarations or insert prose.
#Ifndef FB_LINTER_RETURN_DOCS_BI
#Define FB_LINTER_RETURN_DOCS_BI

#Include Once "fb_linter_return_doc_text.bi"

Private Function ReturnDocReadGroup(ByVal GroupId As Integer, Groups() As ParameterDocGroup, _
    Regions() As ParameterDocRegion, SourceBytes() As String, ByRef State As ReturnDocTextState, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer RegionId = Groups(GroupId).FirstRegion
    Do While RegionId > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As KeywordContinuationCursor Cursor = Regions(RegionId).Cursor
        Dim As String LineText
        Do While Cursor.Offset < Cursor.Limit
            Dim As UInteger CodePoint
            Dim As Integer ByteLength
            If KeywordContinuationScalar(SourceBytes(Cursor.FileSlot), Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
            If CodePoint = 10 OrElse CodePoint = 13 Then
                If ReturnDocTextLine(LineText, State, WorkLeft, FailureText) = 0 Then Return 0
                LineText = ""
                If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
            Else
                LineText += SourceUnicodeScalarText(CodePoint)
                If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
            End If
        Loop
        If ReturnDocTextLine(LineText, State, WorkLeft, FailureText) = 0 Then Return 0
        RegionId = Regions(RegionId).NextComment
    Loop
    Return -1
End Function

Sub RunReturnDocumentationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 Then Exit Sub
    Dim As Integer CheckMissing = RuleIsEnabled("FBL-DOC-026", "doc"), CheckVoid = RuleIsEnabled("FBL-DOC-027", "doc")
    If CheckMissing = 0 AndAlso CheckVoid = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: return documentation requires native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 4) = {"procedure-typing-inputs", "procedure-header-parameter-inputs", _
            "accepted-line-comment-markers", "accepted-block-comment-spans", "statement-opening-tokens"}
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then
                RecordAnalysisFailure "fb-linter: return documentation requires " + Required(Index) + " for " + RootPath: Exit Sub
            End If
        Next Index
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = PARAMETER_DOC_WORK_LIMIT, ByteCount, HeaderCount
    Dim As String FailureText
    Dim As ProcedureTypeInput Headers()
    Dim As ParameterDocHeader Names()
    If ParameterDocHeaders(Headers(), Names(), HeaderCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    WorkLeft += ByteCount * 8
    Dim As ParameterDocRegion Regions()
    Dim As ParameterDocGroup Groups()
    Dim As Integer RegionCount, GroupCount
    If ParameterDocRegions(Headers(), HeaderCount, Regions(), RegionCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 OrElse _
       ParameterDocGroups(Regions(), RegionCount, Groups(), GroupCount, SourceBytes(), WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "return documentation ownership budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    ' Original declaration and implementation headers retain separate physical
    ' comments but share one native procedure identity. Prefer its definition
    ' for a missing-description site; an overload has a different symbol row.
    Dim As LongInt Representatives(), HeaderRegions()
    ReDim Representatives(0 To Schema27RowCount), HeaderRegions(0 To HeaderCount)
    Dim As ReturnDocTextState Coverage()
    ReDim Coverage(0 To HeaderCount)
    For Slot As LongInt = 1 To HeaderCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt SymbolRow = Headers(Slot).SymbolRow
        If Representatives(SymbolRow) = 0 OrElse Headers(Slot).RoleText = "definition" Then Representatives(SymbolRow) = Slot
    Next Slot
    For RegionId As Integer = 1 To RegionCount
        If Regions(RegionId).HeaderSlot Then HeaderRegions(Regions(RegionId).HeaderSlot) = RegionId
    Next RegionId
    For GroupId As Integer = 1 To GroupCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As Integer HeaderSlot = Groups(GroupId).OwnerHeader
        If HeaderSlot = 0 Then Continue For
        Dim As ReturnDocTextState State
        Dim As String ProcedureText = Schema27Value(Headers(HeaderSlot).PropertyRow, 2)
        State.AllowPropertySummary = (Schema27Value(Schema27Find("F", ProcedureText), 2) = "property-get")
        If ReturnDocReadGroup(GroupId, Groups(), Regions(), SourceBytes(), State, WorkLeft, FailureText) = 0 Then Exit For
        If State.FileScope Then Continue For
        Dim As LongInt Slot = Representatives(Headers(HeaderSlot).SymbolRow)
        Coverage(Slot).HasDescription Or= State.HasDescription
        Coverage(Slot).HasReturnField Or= State.HasReturnField
        Coverage(Slot).HasTypeField Or= State.HasTypeField
    Next GroupId
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To HeaderCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If Representatives(Headers(Slot).SymbolRow) <> Slot Then Continue For
        Dim As LongInt RegionId = HeaderRegions(Slot)
        If RegionId = 0 Then Continue For ' Only written, physically mapped headers own advice.
        Dim As String SourcePath = Schema27Value(Regions(RegionId).Cursor.FileRow, 2)
        If CompilerPolicySdkSource(SourcePath) AndAlso ComparablePath(SourcePath) <> ComparablePath(RootPath) Then Continue For
        Dim As String SymbolText = Schema27Value(Headers(Slot).PropertyRow, 2)
        Dim As LongInt TypeRow = Schema27Find("T", SymbolText), ProcedureRow = Schema27Find("F", SymbolText)
        If TypeRow = 0 OrElse ProcedureRow = 0 Then FailureText = "return documentation procedure result is missing": Exit For
        Dim As Integer HasValue = Schema27Number(TypeRow, 6) <> 0
        If Headers(Slot).KindText = "constructor" OrElse Headers(Slot).KindText = "destructor" Then HasValue = 0
        Dim As String RuleId, MessageText
        If HasValue Then
            If CheckMissing AndAlso Coverage(Slot).HasDescription = 0 Then
                RuleId = "FBL-DOC-026"
                MessageText = "This native value-producing procedure has no structured return description. " + _
                    "Document the result's meaning; its declared type alone is not a description."
            End If
        ElseIf CheckVoid AndAlso (Coverage(Slot).HasReturnField OrElse Coverage(Slot).HasTypeField) Then
            RuleId = "FBL-DOC-027"
            MessageText = "Return-value documentation is attached to a native procedure with no result value. " + _
                "Review its return/type fields and document output parameters separately; no automatic removal."
        End If
        If Len(RuleId) Then
            Dim As FormalSpanFinding Site
            Site.Path = SourcePath: Site.LineNumber = Regions(RegionId).Cursor.LineNumber
            Site.ColumnNumber = Regions(RegionId).Cursor.ColumnNumber + 1
            If PendingCount >= PARAMETER_DOC_ITEM_LIMIT Then FailureText = "return documentation finding limit exceeded": Exit For
            PrivateUseAppend Pending(), PendingCount, Site, RuleId, MessageText, WorkLeft
        End If
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "return documentation work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: return documentation publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "doc"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_return_docs.bi
