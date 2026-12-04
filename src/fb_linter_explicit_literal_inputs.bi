' Project: fb-linter original literal policies
' File: fb_linter_explicit_literal_inputs.bi
' Purpose: Review explicit operations whose original operands are string literals.
' Responsibilities: Typed source operators, literal/group provenance and atomic sites.
' This file intentionally does NOT infer literal syntax from folded values or rewrite bytes.
#Ifndef FB_LINTER_EXPLICIT_LITERAL_INPUTS_BI
#Define FB_LINTER_EXPLICIT_LITERAL_INPUTS_BI
#Include Once "fb_linter_literal_group_inputs.bi"

Private Function ExplicitLiteralOperand(ByRef InputFact As SemanticExpressionFact, ByRef Index As LiteralAdjacencyIndex, _
    ByRef FirstSlot As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    FirstSlot = 0
    Dim As SemanticExpressionFact Current = InputFact
    For Depth As Integer = 0 To 127
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "explicit literal origin budget exceeded": Return 0
        Dim As SemanticExpressionFact Ungrouped
        If SemanticExpressionUngroup(Current, Ungrouped, WorkLeft) = 0 Then FailureText = "explicit literal grouping is unavailable": Return 0
        Current = Ungrouped
        ' Parenthesized literals still qualify. A binary expression inside
        ' parentheses does not become literal syntax merely because it folds.
        If Current.OperatorRow > 0 Then Return -1
        Dim As LongInt TokenRow = Current.RowIndex
        Do While Index.LeftRows(TokenRow) > 0
            WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "explicit literal token budget exceeded": Return 0
            TokenRow = Index.LeftRows(TokenRow)
        Loop
        If Index.LiteralSlots(TokenRow) > 0 Then FirstSlot = Index.LiteralSlots(TokenRow): Return -1
        If Current.ClassId <> 17 AndAlso Current.ClassId <> 9 Then Return -1
        Dim As String IdentityText = LTrim(Str(Current.Identity))
        If Schema27Find("K", "expression", IdentityText, "string-intrinsic-kind") > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, "constant-atom-kind") > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, "bound-value-symbol") > 0 Then Return -1
        Dim As SemanticExpressionFact Previous
        If SemanticExpressionPredecessor(Current, Previous) = 0 Then
            If Current.ValueKind = "bytes" OrElse Current.ValueKind = "wide-units" Then FailureText = "explicit literal input origin is incomplete": Return 0
            Return -1
        End If
        If Previous.Identity >= Current.Identity OrElse Previous.StatementRow <> Current.StatementRow OrElse _
           Previous.ClassId <> Current.ClassId OrElse Previous.SymbolId <> Current.SymbolId OrElse SemanticExpressionSameType(Previous, Current) = 0 Then
            If Current.ValueKind = "bytes" OrElse Current.ValueKind = "wide-units" Then FailureText = "explicit literal input snapshot is inconsistent": Return 0
            Return -1
        End If
        Current = Previous
    Next Depth
    FailureText = "explicit literal input depth exceeded": Return 0
End Function

Sub RunExplicitLiteralChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As Integer CheckInitializer, CheckSameLine, CheckContinued, CheckExplicit
    If StringLiteralRuleOptions(CheckInitializer, CheckSameLine, CheckContinued, CheckExplicit) = 0 OrElse CheckExplicit = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: explicit literal checks need complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 6) = {"parsed-expression-origins", "typed-source-expressions", "parsed-macro-expressions", _
        "macro-reference-origins", "string-literal-inputs", "string-literal-lexemes", "string-literal-adjacency-inputs"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: explicit literal checks need " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = IMPLICIT_LITERAL_WORK_LIMIT, ByteCount, LiteralCount
    Dim As String FailureText, Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As ParsedLiteralInput Literals()
    Dim As LiteralAdjacencyIndex Adjacency
    If IndexParsedLiteralInputs(Literals(), LiteralCount) = 0 Then RecordAnalysisFailure "fb-linter: explicit literal inputs are incomplete for " + RootPath: Exit Sub
    If LiteralAdjacencyBuild(Adjacency, Literals(), LiteralCount, WorkLeft, FailureText) = 0 OrElse _
       ImplicitLiteralCoverage(Adjacency, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding TokenSites(), Sites()
    ReDim TokenSites(0 To LiteralCount), Sites(0 To LiteralCount)
    For Slot As LongInt = 1 To LiteralCount
        If Literals(Slot).KindText <> "string-literal" Then Continue For
        Dim As LongInt LexemeRow
        Dim As Integer Unnecessary
        If QuoteEscapeLexeme(Literals(Slot), LexemeRow, Unnecessary, WorkLeft, FailureText) = 0 OrElse _
           QuoteEscapeSite(Literals(Slot), Unnecessary, TokenSites(Slot), Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    Dim As LongInt RowIndex = Schema27First("EX"), SiteCount
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "explicit literal traversal budget exceeded": Exit Do
        Dim As String Code = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 2) = "binary" AndAlso (Code = "add" OrElse Code = "concatenate") Then
            Dim As SemanticExpressionFact Fact
            Dim As SemanticExpressionOperation Operation
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse _
               SemanticExpressionGetOperation(Fact, Operation) = 0 Then FailureText = "explicit literal original operands are unavailable": Exit Do
            If Schema27Value(Fact.RowIndex, 11) = "builtin" AndAlso Fact.PointerDepth = 0 AndAlso _
               Schema20Choice(Fact.Primitive, "|zstring|wstring|string|ustring|") Then
                Dim As LongInt LeftSlot, RightSlot
                If ExplicitLiteralOperand(Operation.OriginalLeft, Adjacency, LeftSlot, WorkLeft, FailureText) = 0 OrElse _
                   ExplicitLiteralOperand(Operation.OriginalRight, Adjacency, RightSlot, WorkLeft, FailureText) = 0 Then Exit Do
                If LeftSlot > 0 AndAlso RightSlot > 0 Then
                    Dim As SemanticExpressionOrigin Origin
                    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then FailureText = "explicit literal operator origin is unavailable": Exit Do
                    If Origin.Generated = 0 Then
                        Dim As String Expected = IIf(Code = "add", "+", "&")
                        If OperatorSpacingToken(Origin, Expected, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    Else
                        Dim As FormalSpanFinding Anchor
                        Dim As String AnchorText
                        If UnusedRoundingLocation(Origin.LocationRow, Anchor, AnchorText, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    End If
                    If SiteCount >= LiteralCount Then FailureText = "explicit literal finding bound exceeded": Exit Do
                    ' Retain STYLE-009's established right-literal location;
                    ' verify the native operator independently before staging.
                    Sites(SiteCount) = TokenSites(RightSlot): SiteCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-STYLE-009"
    Dim As String MessageText = "Both original operands of this explicit string operation are literals. Review one literal or intentionally grouped adjacent literals, preserving escape boundaries and values. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: explicit literal publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To SiteCount - 1
        With Sites(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "style", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_explicit_literal_inputs.bi
