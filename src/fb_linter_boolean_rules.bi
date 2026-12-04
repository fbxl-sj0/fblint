' Project: fb-linter
' File: fb_linter_boolean_rules.bi
' Purpose: Report compiler-owned condition, logical and conditional-result policies.
' Responsibilities: Shared operands, atomic analysis and compiler-owned sites.
' This file intentionally does NOT offer automatic short-circuit rewrites.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BOOLEAN_RULES_BI
#Define FB_LINTER_BOOLEAN_RULES_BI
#Include Once "fb_linter_boolean_model.bi"
#Include Once "fb_linter_semantic_preprocessor_expressions.bi"

Sub BooleanExpressionSite(ByRef RootPath As String, ByVal ExpressionRow As LongInt, _
    ByVal AtOperator As Integer, ByRef SitePath As String, ByRef SiteLine As Integer, ByRef SiteColumn As Integer)
    Dim As LongInt SiteRow = ExpressionRow
    Dim As LongInt PhysicalField = 2
    Dim As LongInt PathField = 3
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If AtOperator <> 0 AndAlso OperandRow > 0 AndAlso Schema27Number(OperandRow, 7) = 1 Then
        SiteRow = OperandRow: PhysicalField = 7: PathField = 8
    End If
    SitePath = RootPath: SiteLine = 0: SiteColumn = 1
    If Schema27Number(SiteRow, PhysicalField) <> 1 Then
        Dim As LongInt OriginRow = Schema27Find("MR", "expression", Schema27Value(ExpressionRow, 1), "start")
        Dim As LongInt MacroRow = Schema27Find("MI", Schema27Value(OriginRow, 3))
        Dim As LongInt StepsLeft = Schema27Count("MI")
        Do While MacroRow > 0 AndAlso StepsLeft > 0
            StepsLeft -= 1
            If Schema27Number(MacroRow, 9) = 1 Then
                SiteRow = MacroRow: PhysicalField = 9: PathField = 10
                Exit Do
            End If
            MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
        Loop
    End If
    If Schema27Number(SiteRow, PhysicalField) <> 1 Then
        Dim As LongInt OwnerRow = Schema27Find("OWN", "expression", Schema27Value(ExpressionRow, 1))
        EmptyBodyReportSite RootPath, Schema27Find("ST", Schema27Value(OwnerRow, 3)), SitePath, SiteLine, SiteColumn
        Exit Sub
    End If
    Dim As LongInt LineValue = Schema27Number(SiteRow, PathField + 1)
    Dim As LongInt ColumnValue = Schema27Number(SiteRow, PathField + 2)
    If LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Exit Sub
    SitePath = Schema27Value(SiteRow, PathField)
    SiteLine = CInt(LineValue): SiteColumn = CInt(ColumnValue + 1)
End Sub

Function BooleanConditionKeywordIds(ByRef IfToken As LongInt, ByRef ElseIfToken As LongInt) As Integer
    Dim As LongInt RowIndex = Schema27First("T")
    Dim As String NameText
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 3) = "keyword" AndAlso _
           Schema27Value(RowIndex, 8) = Schema27Value(RowIndex, 9) Then
            NameText = UCase(Schema27Value(RowIndex, 2))
            If NameText = "IF" OrElse NameText = "ELSEIF" Then
                Dim As LongInt TokenValue = Schema27Number(Schema27Find("K", "symbol", _
                    Schema27Value(RowIndex, 1), "keyword-token"), 4)
                If NameText = "IF" Then IfToken = TokenValue Else ElseIfToken = TokenValue
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return (IfToken > 0 AndAlso ElseIfToken > 0)
End Function

Function CompilerBooleanConstantTestsEnabled() As Integer
    Return ((Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL-BOOL-007", "bool"))
End Function

Function CompilerBooleanComparisonsEnabled() As Integer
    Return ((Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL-BOOL-027", "bool"))
End Function

Function CompilerComparisonPoliciesEnabled() As Integer
    If RuleIsEnabled("FBL-BOOL-014", "bool") <> 0 Then Return -1
    ' These are conventions, not correctness defects. Explicit selection is
    ' required even by the strict profile, which already allows either style.
    Return (SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-BOOL-028", "bool") OrElse _
        RuleIsEnabled("FBL-BOOL-029", "bool")))
End Function

Function CompilerBooleanAlgebraEnabled() As Integer
    If SelectedRuleCount = 0 Then Return 0
    Return (RuleIsEnabled("FBL-BOOL-020", "bool") OrElse RuleIsEnabled("FBL-BOOL-021", "bool") OrElse _
        RuleIsEnabled("FBL-BOOL-023", "bool") OrElse RuleIsEnabled("FBL-BOOL-030", "bool") OrElse _
        RuleIsEnabled("FBL-BOOL-031", "bool") OrElse RuleIsEnabled("FBL-BOOL-032", "bool"))
End Function

' Compiler PPB/PPD observations bracket evaluation of a directive test.
' Expressions between those receipts can still have an enclosing ST owner
' when a directive occurs inside a declaration. They are compile-time tests,
' so that owner does not make them runtime constant-comparison candidates.
Function BooleanPreprocessorExpressions(PreprocessorExpressions() As UByte, _
    ByRef FailureText As String) As Integer
    Return SemanticPreprocessorExpressions(PreprocessorExpressions(), FailureText)
End Function

Function BooleanExpressionIsConstant(ByVal RowIndex As LongInt) As Integer
    If RowIndex = 0 Then Return 0
    If Schema27Number(RowIndex, 8) = FBLINT_SEMANTIC_NODE_CLASS_CONST Then Return -1
    Return (Schema27Number(RowIndex, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
        Schema27Find("C", "expression", Schema27Value(RowIndex, 1)) > 0)
End Function

Declare Function CompilerInvertedSubtractionEnabled() As Integer
Declare Function InvertedSubtractionInputFailure() As String
Declare Function InvertedSubtractionSourceResult(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
Declare Function InvertedSubtractionResultType(ByVal RowIndex As LongInt) As LongInt
Declare Function InvertedSubtractionTargetSafe(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer) As Integer
Declare Function InvertedSubtractionMatch(ByVal ConditionRow As LongInt, ByVal TrueRow As LongInt, _
    ByVal FalseRow As LongInt, ByVal TargetDtype As LongInt, ByVal ModuleOrdinal As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
Declare Function CompilerConditionalExpressionsEnabled() As Integer
Declare Function CompilerConditionalBranchesEnabled() As Integer
Declare Function CompilerConditionalReplayEnabled() As Integer
Declare Function ConditionalMappedSite(ByRef RootPath As String, ByRef DomainText As String, _
    ByVal RowIndex As LongInt, ByRef SitePath As String, ByRef SiteLine As Integer, _
    ByRef SiteColumn As Integer) As Integer
#Include Once "fb_linter_boolean_replay.bi"

Function AppendCompilerBooleanFinding(Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, _
    ByRef RuleId As String, ByRef CategoryText As String, ByRef SitePath As String, ByVal SiteLine As Integer, _
    ByVal SiteColumn As Integer, ByRef MessageText As String, ByRef FailureText As String) As Integer
    If FindingCount >= BOOLEAN_MODEL_EXPRESSION_LIMIT + BOOLEAN_MODEL_STATEMENT_LIMIT Then
        FailureText = "compiler Boolean finding budget exceeded"
        Return 0
    End If
    If FindingCount + 1 > UBound(Findings) Then ReDim Preserve Findings(0 To (UBound(Findings) + 1) * 2)
    FindingCount += 1
    With Findings(FindingCount)
        .RuleId = RuleId: .CategoryText = CategoryText: .SitePath = SitePath
        .SiteLine = SiteLine: .SiteColumn = SiteColumn: .MessageText = MessageText
    End With
    Return -1
End Function

#Include Once "fb_linter_comparison_rules.bi"
#Include Once "fb_linter_boolean_algebra.bi"
#Include Once "fb_linter_conditional_rules.bi"
#Include Once "fb_linter_conditional_branches.bi"

Function CollectCompilerBooleanFindings(ByRef RootPath As String, _
    SourceStatements() As BooleanReplayStatement, ActualStatements() As BooleanReplayStatement, _
    ByVal StatementCount As LongInt, Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, _
    ByVal CheckMetric As Integer, ByVal CheckEager As Integer, ByVal IsReplay As Integer, _
    ByRef FailureText As String) As Integer
    Dim As LongInt IfToken, ElseIfToken, RowIndex, ExpressionRow, LeftRow, RightRow, OwnerRow, StatementRow, Slot
    Dim As String SitePath, MessageText, RuleId, CategoryText
    Dim As Integer SiteLine, SiteColumn, Wanted
    If CompilerBooleanConstantTestsEnabled() <> 0 Then
        If BooleanConditionKeywordIds(IfToken, ElseIfToken) = 0 Then
            FailureText = "compiler condition keyword identities are incomplete"
            Return 0
        End If
        For Slot = 1 To StatementCount
            Wanted = ((SourceStatements(Slot).NeedsMetric <> 0) = (IsReplay <> 0))
            If Wanted = 0 OrElse ActualStatements(Slot).KindText <> "compound" OrElse _
               (ActualStatements(Slot).TokenId <> IfToken AndAlso ActualStatements(Slot).TokenId <> ElseIfToken) Then Continue For
            ExpressionRow = Schema27Rows(ActualStatements(Slot).RowIndex).WorkValue
            If ExpressionRow = 0 Then
                FailureText = "compiler constant-test expression is incomplete"
                Return 0
            End If
            If BooleanExpressionIsConstant(ExpressionRow) = 0 Then Continue For
            With SourceStatements(Slot)
                SitePath = .SitePath: SiteLine = .SiteLine: SiteColumn = .SiteColumn
            End With
            RuleId = "FBL-BOOL-007": CategoryText = "bool": MessageText = "condition is constant."
            If AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, CategoryText, _
                SitePath, SiteLine, SiteColumn, MessageText, FailureText) = 0 Then Return 0
        Next Slot
    End If
    If CheckMetric <> 0 Then
        If BooleanConditionKeywordIds(IfToken, ElseIfToken) = 0 Then
            FailureText = "compiler condition keyword identities are incomplete"
            Return 0
        End If
        For Slot = 1 To StatementCount
            Wanted = ((SourceStatements(Slot).NeedsMetric <> 0) = (IsReplay <> 0))
            If Wanted = 0 OrElse ActualStatements(Slot).KindText <> "compound" OrElse _
               (ActualStatements(Slot).TokenId <> IfToken AndAlso ActualStatements(Slot).TokenId <> ElseIfToken) Then Continue For
            ExpressionRow = Schema27Rows(ActualStatements(Slot).RowIndex).WorkValue
            If ExpressionRow = 0 OrElse Schema27Rows(ExpressionRow).WorkCount < 1 Then
                FailureText = "compiler condition operands are incomplete"
                Return 0
            End If
            If Schema27Rows(ExpressionRow).WorkCount <= Options.MaxBooleanExpressions Then Continue For
            If IsReplay <> 0 OrElse SourceStatements(Slot).OriginalReplaySites <> 0 Then
                With SourceStatements(Slot)
                    SitePath = .MetricPath: SiteLine = .MetricLine: SiteColumn = .MetricColumn
                End With
            Else
                BooleanExpressionSite RootPath, ExpressionRow, 0, SitePath, SiteLine, SiteColumn
            End If
            MessageText = "IF/ELSEIF condition has " + LTrim(Str(Schema27Rows(ExpressionRow).WorkCount)) + _
                " Boolean clauses; configured limit is " + LTrim(Str(Options.MaxBooleanExpressions)) + "."
            If SiteLine = 0 Then MessageText += " Expanded condition has no physical reporting range."
            RuleId = "FBL-DESIGN-002": CategoryText = "design"
            If AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, CategoryText, _
                SitePath, SiteLine, SiteColumn, MessageText, FailureText) = 0 Then Return 0
        Next Slot
    End If
    If CompilerBooleanComparisonsEnabled() <> 0 Then
        Dim As UByte PreprocessorExpressions()
        If BooleanPreprocessorExpressions(PreprocessorExpressions(), FailureText) = 0 Then Return 0
        RowIndex = Schema27First("EX")
        Do While RowIndex > 0
            If Schema27Value(RowIndex, 2) = "binary" AndAlso _
               Schema20Choice(Schema27Value(RowIndex, 3), _
                "|equal|not-equal|less-than|greater-than|less-or-equal|greater-or-equal|") <> 0 Then
                ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
                OwnerRow = Schema27Find("OWN", "expression", Schema27Value(ExpressionRow, 1))
                StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
                Slot = 0
                If StatementRow > 0 Then Slot = Schema27Rows(StatementRow).WorkOrdinal
                If Slot > 0 AndAlso Slot <= StatementCount Then
                    Wanted = ((SourceStatements(Slot).NeedsEager <> 0) = (IsReplay <> 0))
                    LeftRow = Schema27Find("E", Schema27Value(RowIndex, 4))
                    RightRow = Schema27Find("E", Schema27Value(RowIndex, 5))
                    If Wanted <> 0 AndAlso PreprocessorExpressions(ExpressionRow) = 0 AndAlso _
                       Schema27Value(ExpressionRow, 11) <> "overloaded" AndAlso _
                       BooleanExpressionIsConstant(ExpressionRow) <> 0 AndAlso _
                       BooleanExpressionIsConstant(LeftRow) <> 0 AndAlso BooleanExpressionIsConstant(RightRow) <> 0 Then
                        If IsReplay <> 0 OrElse SourceStatements(Slot).OriginalReplaySites <> 0 Then
                            With SourceStatements(Slot)
                                SitePath = .SitePath: SiteLine = .SiteLine: SiteColumn = .SiteColumn
                            End With
                        Else
                            BooleanExpressionSite RootPath, ExpressionRow, -1, SitePath, SiteLine, SiteColumn
                        End If
                        RuleId = "FBL-BOOL-027": CategoryText = "bool"
                        MessageText = "both comparison operands are compiler constants; review whether a runtime value was intended."
                        If AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, CategoryText, _
                            SitePath, SiteLine, SiteColumn, MessageText, FailureText) = 0 Then Return 0
                    End If
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If
    If CompilerComparisonPoliciesEnabled() <> 0 Then
        If CollectCompilerComparisonPolicies(RootPath, SourceStatements(), StatementCount, Findings(), _
            FindingCount, IsReplay, FailureText) = 0 Then Return 0
    End If
    If CompilerBooleanAlgebraEnabled() <> 0 Then
        If CollectCompilerBooleanAlgebra(RootPath, SourceStatements(), StatementCount, Findings(), _
            FindingCount, IsReplay, FailureText) = 0 Then Return 0
    End If
    If CompilerConditionalExpressionsEnabled() <> 0 Then
        If CollectCompilerConditionalExpressions(RootPath, SourceStatements(), StatementCount, Findings(), _
            FindingCount, IsReplay, FailureText) = 0 Then Return 0
    End If
    RowIndex = 0
    If CheckEager <> 0 Then RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 2) = "binary" AndAlso _
           (Schema27Value(RowIndex, 3) = "and" OrElse Schema27Value(RowIndex, 3) = "or") Then
            ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
            LeftRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            RightRow = Schema27Find("E", Schema27Value(RowIndex, 5))
            OwnerRow = Schema27Find("OWN", "expression", Schema27Value(ExpressionRow, 1))
            StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            Slot = 0
            If StatementRow > 0 Then Slot = Schema27Rows(StatementRow).WorkOrdinal
            If Slot > 0 AndAlso Slot <= StatementCount Then
                Wanted = ((SourceStatements(Slot).NeedsEager <> 0) = (IsReplay <> 0))
                If Wanted <> 0 AndAlso LeftRow > 0 AndAlso RightRow > 0 AndAlso _
                   Schema27Value(ExpressionRow, 11) = "builtin" AndAlso _
                   Schema27Rows(LeftRow).WorkValue <> 0 AndAlso Schema27Rows(RightRow).WorkValue <> 0 AndAlso _
                   Schema27Rows(RightRow).WorkOrdinal <> 0 Then
                    If IsReplay <> 0 OrElse SourceStatements(Slot).OriginalReplaySites <> 0 Then
                        With SourceStatements(Slot)
                            SitePath = .SitePath: SiteLine = .SiteLine: SiteColumn = .SiteColumn
                        End With
                    Else
                        BooleanExpressionSite RootPath, ExpressionRow, -1, SitePath, SiteLine, SiteColumn
                    End If
                    MessageText = "Boolean And or Or eagerly evaluates a safe right-side value; consider AndAlso or OrElse."
                    If SiteLine = 0 Then MessageText += " Expanded operator has no physical reporting range."
                    RuleId = "FBL-NUM-007": CategoryText = "num"
                    If AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, CategoryText, _
                        SitePath, SiteLine, SiteColumn, MessageText, FailureText) = 0 Then Return 0
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If CompilerConditionalBranchesEnabled() <> 0 Then
        If CollectCompilerConditionalBranches(RootPath, SourceStatements(), StatementCount, Findings(), _
            FindingCount, IsReplay, FailureText) = 0 Then Return 0
    End If
    FailureText = ""
    Return -1
End Function

Sub RunCompilerBooleanChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis AndAlso SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-BOOL-045", "bool") Then
        Dim As String MissingInput = IdenticalIifInputFailure()
        If Len(MissingInput) Then
            RecordAnalysisFailure "fb-linter: identical IIf arms require " + MissingInput + " for " + RootPath
            Exit Sub
        End If
    End If
    If Options.SemanticAnalysis AndAlso CompilerInvertedSubtractionEnabled() Then
        Dim As String MissingInput = InvertedSubtractionInputFailure()
        If Len(MissingInput) Then
            RecordAnalysisFailure "fb-linter: inverted subtraction requires " + MissingInput + " for " + RootPath
            Exit Sub
        End If
    End If
    If CompilerConstructMetricsAvailable() = 0 Then
        If Options.SemanticAnalysis AndAlso RuleIsEnabled("FBL-NUM-060", "num") Then _
            RecordAnalysisFailure "fb-linter: inverted subtraction requires complete compiler ownership for " + RootPath
        If Options.SemanticAnalysis <> 0 AndAlso CompilerBranchInversionEnabled() <> 0 AndAlso _
           (SelectedRuleCount > 0 OrElse Options.RequireSemantic) Then
            RecordAnalysisFailure "fb-linter: inverted branch checks need complete schema-27 ownership for " + RootPath
        End If
        If SelectedRuleCount > 0 AndAlso CompilerNestedConditionalsEnabled() <> 0 AndAlso _
           FblintCompilerIsAuthoritative() <> 0 Then
            RecordAnalysisFailure "fb-linter: nested conditional checks need complete schema-27 expression evidence for " + RootPath
        End If
        Exit Sub
    End If
    Dim As Integer CheckMetric = (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DESIGN-002", "design"))
    Dim As Integer CheckEager = RuleIsEnabled("FBL-NUM-007", "num")
    If CheckMetric = 0 AndAlso CheckEager = 0 AndAlso _
       CompilerBooleanConstantTestsEnabled() = 0 AndAlso CompilerBooleanComparisonsEnabled() = 0 AndAlso _
       CompilerComparisonPoliciesEnabled() = 0 AndAlso CompilerBooleanAlgebraEnabled() = 0 AndAlso _
       CompilerConditionalExpressionsEnabled() = 0 AndAlso CompilerConditionalBranchesEnabled() = 0 Then Exit Sub
    ' This family runs before the physical constant pass initializes its
    ' header-suppression cache. Keep that publisher scoped to this root too.
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As BooleanReplayStatement Statements()
    Dim As BooleanReplayNode Nodes()
    Dim As CompilerBooleanFinding Findings()
    ReDim Findings(0 To 31)
    Dim As LongInt StatementCount, NodeCount, FindingCount
    Dim As Integer NeedsReplay, Valid
    Dim As String FailureText
    Do
        If IndexCompilerBooleanExpressions(FailureText) = 0 Then Exit Do
        If IndexBooleanReplayFrame(Statements(), StatementCount, Nodes(), NodeCount, FailureText, _
            0) = 0 Then Exit Do
        If PrepareBooleanReplayStatements(RootPath, Statements(), StatementCount, CheckMetric, CheckEager, _
            NeedsReplay, FailureText) = 0 Then Exit Do
        If NeedsReplay <> 0 Then
            If IndexBooleanReplayNodes(Nodes(), NodeCount, FailureText) = 0 Then Exit Do
        End If
        If CollectCompilerBooleanFindings(RootPath, Statements(), Statements(), StatementCount, _
            Findings(), FindingCount, CheckMetric, CheckEager, 0, FailureText) = 0 Then Exit Do
        If NeedsReplay <> 0 Then
            If CollectExpandedBooleanFindings(RootPath, Statements(), StatementCount, Nodes(), NodeCount, _
                Findings(), FindingCount, CheckMetric, CheckEager, FailureText) = 0 Then Exit Do
        End If
        If CollectCompilerDisabledAssertionComparisons(RootPath, Findings(), FindingCount, FailureText) = 0 Then Exit Do
        Valid = -1
        Exit Do
    Loop
    If Valid = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    For Slot As LongInt = 1 To FindingCount
        With Findings(Slot)
            ConstantReportAt .SitePath, .SiteLine, .SiteColumn, .RuleId, .MessageText, .CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_boolean_rules.bi
