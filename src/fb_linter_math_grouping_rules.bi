' Project: fb-linter operator readability
' File: fb_linter_math_grouping_rules.bi
' Purpose: Review ungrouped operations from different native binding tiers.
' Responsibilities: Original typed operands, macro sites and atomic publication.
' This file intentionally does NOT parse source or insert parentheses.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_MATH_GROUPING_RULES_BI
#Define FB_LINTER_MATH_GROUPING_RULES_BI

' -------------------------------------------------------------------------
' Native binding relationships and reporting origins
' -------------------------------------------------------------------------

' These ranks follow FBC's grammar, not C's order or selected result type.
' In particular shifts bind above addition, and Mod/integer division have
' distinct tiers. Xor/Eqv/Imp share a tier below Or. A zero rank is a boundary.
Private Function MathGroupingTier(ByRef OperatorText As String) As Integer
    Select Case OperatorText
    Case "power": Return 9
    Case "multiply", "divide": Return 8
    Case "integer-divide": Return 7
    Case "modulo": Return 6
    Case "shift-left", "shift-right": Return 5
    Case "add", "subtract": Return 4
    Case "and": Return 3
    Case "or": Return 2
    Case "xor", "equivalence", "implication": Return 1
    End Select
    Return 0
End Function

Type MathGroupingFinding
    Site As FormalSpanFinding
    ParentOperator As String
    ChildOperator As String
End Type

Private Function MathGroupingStage(ByRef Child As SemanticExpressionFact, _
    ByRef Site As FormalSpanFinding, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionGetOrigin(Child, Origin, WorkLeft, -1) = 0 Then
        FailureText = "math grouping original operator origin is unavailable": Return 0
    End If
    If Origin.Generated = 0 Then
        Return PrecedenceStage(Child, Site, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText)
    End If
    ' Macro-origin advice is anchored to a verified physical invocation name.
    ' Normal source and active preprocessor evaluations use the same written
    ' grouping policy, never editable replacement-token bytes.
    Dim As LongInt LocationRow = Origin.LocationRow
    If DeniedApiMacroSite(Schema27Number(Origin.MacroRow, 1), LocationRow, _
        Site.NameText, WorkLeft, FailureText, -1) = 0 Then Return 0
    Dim As FormalSpanFinding OneSite(0 To 0)
    OneSite(0) = Site
    If DeniedNameAtLocation(LocationRow, 0, OneSite(), SourceBytes(), VerifiedFiles(), _
        FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Site = OneSite(0)
    Return -1
End Function

Private Function MathGroupingChild(ByVal ParentTier As Integer, _
    ByRef ParentOperator As String, ByRef Child As SemanticExpressionFact, _
    Pending() As MathGroupingFinding, ByRef PendingCount As Integer, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Child.OperatorRow = 0 OrElse Schema27Value(Child.OperatorRow, 2) <> "binary" Then Return -1
    ' A group or explicit cast breaks this edge. Its inner binary operations
    ' still have their own EX records and are reviewed independently below.
    Dim As String ChildOperator = Schema27Value(Child.OperatorRow, 3)
    Dim As Integer ChildTier = MathGroupingTier(ChildOperator)
    If ChildTier = 0 OrElse ChildTier = ParentTier Then Return -1
    If PendingCount >= PRECEDENCE_SITE_LIMIT Then
        FailureText = "math grouping site limit exceeded": Return 0
    End If
    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
    With Pending(PendingCount)
        If MathGroupingStage(Child, .Site, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
        .ParentOperator = PrecedenceWrittenOperator(ParentOperator)
        .ChildOperator = PrecedenceWrittenOperator(ChildOperator)
    End With
    PendingCount += 1
    Return -1
End Function

' -------------------------------------------------------------------------
' Per-root bounded staging and publication
' -------------------------------------------------------------------------

Sub RunMathGroupingRuleChecks(ByRef RootPath As String)
    If SemanticMathGroupingRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 Then
        If Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: math grouping requires original compiler facts for " + RootPath
        Exit Sub
    End If
    If ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: math grouping requires complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-macro-expressions") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "source-assignment-inputs") = 0 Then
            RecordAnalysisFailure "fb-linter: math grouping requires original operator, macro and assignment coverage for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    ' Reuse the established per-root traversal/site/source caps. No new cache
    ' generation, unbounded source copy or per-expression allocation is kept.
    Dim As LongInt WorkLeft = PRECEDENCE_WORK_LIMIT, ByteCount
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As Integer FileCount, PendingCount
    Dim As MathGroupingFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "math grouping expression work budget exceeded": Exit Do
        Dim As String ParentOperator = Schema27Value(RowIndex, 3)
        Dim As Integer ParentTier = MathGroupingTier(ParentOperator)
        If Schema27Value(RowIndex, 2) = "binary" AndAlso ParentTier > 0 Then
            Dim As SemanticExpressionFact Fact
            Dim As SemanticExpressionOperation Operation
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse _
               SemanticExpressionGetOperation(Fact, Operation) = 0 Then
                FailureText = "math grouping original typed operands are unavailable": Exit Do
            End If
            Dim As Integer IsCompound = PrecedenceCompoundOperation(Fact, Operation, WorkLeft, FailureText)
            If Len(FailureText) Then Exit Do
            If IsCompound = 0 Then
                If MathGroupingChild(ParentTier, ParentOperator, Operation.OriginalLeft, Pending(), PendingCount, _
                    SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 OrElse _
                   MathGroupingChild(ParentTier, ParentOperator, Operation.OriginalRight, Pending(), PendingCount, _
                    SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: math grouping publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String Message = "Original `" + .ChildOperator + "` is nested under `" + .ParentOperator + _
                "` without grouping across different native binding tiers. Add parentheses to show the existing order; preserve evaluation, conversions and overload calls. No automatic rewrite is applied."
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-STYLE-012", Message, "style"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_math_grouping_rules.bi
