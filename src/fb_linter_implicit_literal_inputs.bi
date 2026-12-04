' Project: fb-linter original literal policies
' File: fb_linter_implicit_literal_inputs.bi
' Purpose: Review each compiler-confirmed implicit string join independently.
' Responsibilities: Native join edges, verified token/macro sites and atomic findings.
' This file intentionally does NOT scan for adjacent quotes, decode values or rewrite source.
#Ifndef FB_LINTER_IMPLICIT_LITERAL_INPUTS_BI
#Define FB_LINTER_IMPLICIT_LITERAL_INPUTS_BI
#Include Once "fb_linter_literal_group_inputs.bi"

Type ImplicitLiteralFinding
    Site As FormalSpanFinding
    RuleId As String
End Type

Sub RunImplicitLiteralChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As Integer CheckInitializer, CheckSameLine, CheckContinued, CheckExplicit
    If StringLiteralRuleOptions(CheckInitializer, CheckSameLine, CheckContinued, CheckExplicit) = 0 Then Exit Sub
    If CheckSameLine = 0 AndAlso CheckContinued = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: implicit literal checks need complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 4) = {"string-literal-inputs", "string-literal-lexemes", _
        "string-literal-adjacency-inputs", "parsed-macro-expressions", "parsed-expression-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: implicit literal checks need " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = IMPLICIT_LITERAL_WORK_LIMIT, ByteCount, LiteralCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As ParsedLiteralInput Literals()
    Dim As LiteralAdjacencyIndex Adjacency
    If IndexParsedLiteralInputs(Literals(), LiteralCount) = 0 Then RecordAnalysisFailure "fb-linter: implicit literal inputs are incomplete for " + RootPath: Exit Sub
    If LiteralAdjacencyBuild(Adjacency, Literals(), LiteralCount, WorkLeft, FailureText) = 0 OrElse _
       ImplicitLiteralCoverage(Adjacency, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding TokenSites()
    Dim As LongInt TokenLocations()
    ReDim TokenSites(0 To LiteralCount), TokenLocations(0 To LiteralCount)
    For Slot As LongInt = 1 To LiteralCount
        If Literals(Slot).KindText <> "string-literal" Then Continue For
        Dim As LongInt LexemeRow
        Dim As Integer Unnecessary
        If QuoteEscapeLexeme(Literals(Slot), LexemeRow, Unnecessary, WorkLeft, FailureText) = 0 OrElse _
           QuoteEscapeSite(Literals(Slot), Unnecessary, TokenSites(Slot), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        TokenLocations(Slot) = Schema27Find("LOC", "expression", LTrim(Str(Literals(Slot).ExpressionId)), "range")
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As ImplicitLiteralFinding Findings()
    ReDim Findings(0 To LiteralCount)
    Dim As LongInt FindingCount, RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "implicit literal traversal budget exceeded": Exit Do
        If Adjacency.LeftRows(RowIndex) > 0 Then
            Dim As LongInt LeftRow = Adjacency.LeftRows(RowIndex), RightRow = Adjacency.RightRows(RowIndex)
            ' The left input may be an earlier join. Its right input is the
            ' immediately preceding original token, not the start of the run.
            If Adjacency.LeftRows(LeftRow) > 0 Then LeftRow = Adjacency.RightRows(LeftRow)
            Dim As LongInt LeftSlot = Adjacency.LiteralSlots(LeftRow), RightSlot = Adjacency.LiteralSlots(RightRow)
            If LeftSlot < 1 OrElse RightSlot < 1 Then FailureText = "implicit join does not identify adjacent original tokens": Exit Do
            Dim As LongInt LeftLocation = TokenLocations(LeftSlot), RightLocation = TokenLocations(RightSlot)
            Dim As Integer LeftMacro = (Schema27Find("MR", "expression", Schema27Value(LeftRow, 1), "start") > 0)
            Dim As Integer RightMacro = (Schema27Find("MR", "expression", Schema27Value(RightRow, 1), "start") > 0)
            If TokenSites(LeftSlot).Path = TokenSites(RightSlot).Path AndAlso LeftMacro = 0 AndAlso RightMacro = 0 Then
                If Schema27Number(LeftLocation, 10) > Schema27Number(RightLocation, 9) Then FailureText = "implicit token source order is inconsistent": Exit Do
            End If
            Dim As Integer SameLine = (TokenSites(LeftSlot).Path = TokenSites(RightSlot).Path AndAlso _
                TokenSites(LeftSlot).LineNumber = TokenSites(RightSlot).LineNumber)
            Dim As String RuleId
            If SameLine Then
                If CheckSameLine Then RuleId = "FBL-STYLE-007"
            Else
                If CheckContinued Then RuleId = "FBL-STYLE-008"
            End If
            If Len(RuleId) Then
                If FindingCount >= LiteralCount Then FailureText = "implicit literal finding bound exceeded": Exit Do
                Findings(FindingCount).Site = TokenSites(RightSlot): Findings(FindingCount).RuleId = RuleId
                FindingCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String SameMessage = "Compiler-confirmed implicit string join on one source line or within one macro invocation; review each boundary and make the intended concatenation explicit. No automatic value-changing rewrite."
    Dim As String ContinuedMessage = "Compiler-confirmed implicit string join across physical source lines or files; review the continuation and make the intended concatenation explicit. No automatic value-changing rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To FindingCount - 1
        With Findings(Slot)
            Dim As String MessageText = IIf(.RuleId = "FBL-STYLE-007", SameMessage, ContinuedMessage)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: implicit literal publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To FindingCount - 1
        With Findings(Slot)
            Dim As String MessageText = IIf(.RuleId = "FBL-STYLE-007", SameMessage, ContinuedMessage)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, MessageText, "style", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_implicit_literal_inputs.bi
