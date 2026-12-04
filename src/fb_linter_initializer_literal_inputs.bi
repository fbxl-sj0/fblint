' Project: fb-linter original initializer policies
' File: fb_linter_initializer_literal_inputs.bi
' Purpose: Review ungrouped implicit string joins in actual array elements.
' Responsibilities: Counted element roles, original grouping and verified literal sites.
' This file intentionally does NOT recognize braces by scanning text or change initializer arity.
#Ifndef FB_LINTER_INITIALIZER_LITERAL_INPUTS_BI
#Define FB_LINTER_INITIALIZER_LITERAL_INPUTS_BI
#Include Once "fb_linter_literal_group_inputs.bi"

Type InitializerLiteralIndex
    Targets(Any) As Long
End Type

Private Function InitializerLiteralBuild(ByRef Index As InitializerLiteralIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Index.Targets(0 To Schema27RowCount)
    Dim As Long Counts(), Headers(), Declared()
    Dim As UByte SeenEdges()
    ReDim Counts(0 To Schema27Count("M")), Headers(0 To Schema27Count("M")), Declared(0 To Schema27Count("M"))
    ReDim SeenEdges(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "initializer literal property budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If KeyText = "original-array-initializer-count" Then
            Dim As LongInt NamespaceRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2)), CountValue
            Dim As LongInt LiteralHeader = Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), "string-literal-adjacency-count")
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Number(NamespaceRow, 3) <> 8 OrElse _
               Schema27Rows(NamespaceRow).ModuleOrdinal <> ModuleOrdinal OrElse LiteralHeader = 0 OrElse _
               Schema27Rows(LiteralHeader).ModuleOrdinal <> ModuleOrdinal OrElse _
               AssignmentInputDecimal(Schema27Value(RowIndex, 4), 0, CountValue) = 0 OrElse CountValue > Schema27RowCount Then
                FailureText = "original array initializer module count is inconsistent": Return 0
            End If
            Headers(ModuleOrdinal) += 1: Declared(ModuleOrdinal) = CLng(CountValue)
        ElseIf KeyText = "array-initializer-symbol" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2)), TargetId, RankValue
            Dim As LongInt TargetRow = Schema27Find("S", Schema27Value(RowIndex, 4))
            Dim As LongInt TypeRow = Schema27Find("T", Schema27Value(RowIndex, 4))
            Dim As LongInt RankRow = Schema27Find("K", "expression", Schema27Value(RowIndex, 2), "array-initializer-dimension")
            Dim As LongInt KindRow = Schema27Find("K", "expression", Schema27Value(RowIndex, 2), "array-initializer-kind")
            If Schema27Value(RowIndex, 1) <> "expression" OrElse ExpressionRow = 0 OrElse TargetRow = 0 OrElse TypeRow = 0 OrElse _
               AssignmentInputDecimal(Schema27Value(RowIndex, 4), 1, TargetId) = 0 OrElse TargetId > SCHEMA27_ROW_LIMIT OrElse _
               AssignmentInputDecimal(Schema27Value(RankRow, 4), 1, RankValue) = 0 OrElse RankValue > 8 OrElse _
               Schema20Choice(Schema27Value(KindRow, 4), "|assignment|constructor|") = 0 OrElse _
               Schema27Value(TypeRow, 18) <> "source" OrElse _
               (Schema27Number(TargetRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso Schema27Number(TargetRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD) OrElse _
               Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(TargetRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Index.Targets(ExpressionRow) <> 0 Then
                FailureText = "original array initializer identity is inconsistent": Return 0
            End If
            Index.Targets(ExpressionRow) = CLng(TargetId): Counts(ModuleOrdinal) += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "initializer literal edge budget exceeded": Return 0
        If Schema27Value(RowIndex, 5) = "array-initializer-target" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            Dim As LongInt RankRow = Schema27Find("K", "expression", Schema27Value(RowIndex, 2), "array-initializer-dimension")
            If Schema27Value(RowIndex, 1) <> "expression" OrElse Schema27Value(RowIndex, 3) <> "symbol" OrElse ExpressionRow = 0 Then
                FailureText = "array initializer edge owner is unavailable": Return 0
            End If
            If Index.Targets(ExpressionRow) = 0 OrElse SeenEdges(ExpressionRow) OrElse _
               Schema27Value(RowIndex, 4) <> LTrim(Str(Index.Targets(ExpressionRow))) OrElse _
               Schema27Value(RowIndex, 6) <> Schema27Value(RankRow, 4) OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(ExpressionRow).ModuleOrdinal Then
                FailureText = "array initializer independent target edge disagrees": Return 0
            End If
            SeenEdges(ExpressionRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Headers(ModuleOrdinal) <> 1 OrElse Counts(ModuleOrdinal) <> Declared(ModuleOrdinal) Then
            FailureText = "original array initializer counted coverage is incomplete": Return 0
        End If
    Next ModuleOrdinal
    RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "initializer literal closure budget exceeded": Return 0
        If Index.Targets(RowIndex) > 0 AndAlso SeenEdges(RowIndex) = 0 Then FailureText = "array initializer target edge is missing": Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Sub RunInitializerLiteralChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-STR-018"
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled(RuleId, "str") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: initializer literal checks need complete native ownership for " + RootPath
        Exit Sub
    End If
    Dim As String Required(0 To 6) = {"original-array-initializer-inputs", "array-initializer-input-closure", _
        "string-literal-adjacency-inputs", "string-literal-inputs", "string-literal-lexemes", "parsed-macro-expressions", "parsed-expression-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: initializer literal checks need " + Required(Slot) + " for " + RootPath: Exit Sub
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
    Dim As InitializerLiteralIndex Initializers
    If IndexParsedLiteralInputs(Literals(), LiteralCount) = 0 Then RecordAnalysisFailure "fb-linter: initializer string inputs are incomplete for " + RootPath: Exit Sub
    If LiteralAdjacencyBuild(Adjacency, Literals(), LiteralCount, WorkLeft, FailureText) = 0 OrElse _
       ImplicitLiteralCoverage(Adjacency, WorkLeft, FailureText) = 0 OrElse InitializerLiteralBuild(Initializers, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding TokenSites(), Sites()
    ReDim TokenSites(0 To LiteralCount), Sites(0 To LiteralCount)
    For Slot As LongInt = 1 To LiteralCount
        If Literals(Slot).KindText <> "string-literal" Then Continue For
        Dim As LongInt LexemeRow
        Dim As Integer Unnecessary
        If QuoteEscapeLexeme(Literals(Slot), LexemeRow, Unnecessary, WorkLeft, FailureText) = 0 OrElse _
           QuoteEscapeSite(Literals(Slot), Unnecessary, TokenSites(Slot), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt RowIndex = Schema27First("E"), SiteCount
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "initializer literal selection budget exceeded": Exit Do
        If Initializers.Targets(RowIndex) > 0 Then
            Dim As SemanticExpressionFact Fact
            Dim As LongInt GroupRow
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then FailureText = "original array input expression is unavailable": Exit Do
            If LiteralUngroupedJoin(Fact, Adjacency, GroupRow, WorkLeft, FailureText) = 0 Then Exit Do
            If GroupRow > 0 Then
                ' One diagnostic per element, even when it contains many joins.
                ' Find the first boundary through actual decreasing-ID inputs.
                Do While Adjacency.LeftRows(Adjacency.LeftRows(GroupRow)) > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "initializer first-boundary budget exceeded": Exit Do
                    GroupRow = Adjacency.LeftRows(GroupRow)
                Loop
                If Len(FailureText) Then Exit Do
                Dim As LongInt TokenSlot = Adjacency.LiteralSlots(Adjacency.RightRows(GroupRow))
                If TokenSlot < 1 OrElse SiteCount >= LiteralCount Then FailureText = "initializer literal site is unavailable": Exit Do
                Sites(SiteCount) = TokenSites(TokenSlot): SiteCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "An unparenthesized array element implicitly joins string literals. Check for a missing element separator, or group an intentional join. No automatic arity or value-changing rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: initializer literal publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To SiteCount - 1
        With Sites(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "str", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_initializer_literal_inputs.bi
