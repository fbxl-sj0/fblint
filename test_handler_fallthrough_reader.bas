' Project: fb-linter regression tests
' File: test_handler_fallthrough_reader.bas
' Purpose: Verify native handler fallthrough failures remain atomic.
' Responsibilities: Real compiler graphs, missing facts and production limits.
' This file intentionally does NOT replace source revisions or report positions;
' its two small adapters are supplemented by the production CLI suite.
#Lang "fb"
#Include Once "test_fixture_symbol_classes.bi"
#Include Once "test_fixture_semantic_timing.bi"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = 250000
Const FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES As LongInt = 1000000
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = 1024
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = 4294967295
Const DECIMAL_RADIX As Integer = 10
Const FORMAL_SPAN_FILE_LIMIT As Integer = 4096
#Include "src/fb_linter_semantic_wire.bi"
#Include "src/fb_linter_semantic_schema20.bi"
#Include "src/fb_linter_semantic_schema27.bi"
#Include "src/fb_linter_empty_bodies.bi"
#Include "src/fb_linter_control_flow.bi"

' One test process owns its accepted model and counters. The native rule
' publishes through the same entry point used by the command-line linter.
Type HandlerReaderOptions
    SemanticAnalysis As Integer
    RequireSemantic As Integer
End Type
Dim Shared As HandlerReaderOptions Options
Dim Shared As Integer SelectedRuleCount = 1, FindingCount
Dim Shared As String ModeText, AnalysisFailure

Function RuleIsEnabled(ByVal RuleId As String, ByVal CategoryText As String) As Integer
    Return -1
End Function

Function CompilerConstructMetricsAvailable() As Integer
    Return Schema27FactsComplete
End Function

Sub RecordAnalysisFailure(ByVal MessageText As String)
    AnalysisFailure = MessageText
End Sub

Sub DeniedVerifySources(SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByRef FileCount As Integer, ByRef ByteCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String)
    If ModeText = "source-revision" Then FailureText = "fixture source revision changed"
End Sub

Sub EmptyBodyReportSite(ByRef RootPath As String, ByVal StatementRow As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As Integer, ByRef SiteColumn As Integer)
    SitePath = RootPath: SiteLine = 1: SiteColumn = 1
End Sub

Sub ConstantReportAt(ByRef SitePath As String, ByVal SiteLine As Integer, _
    ByVal SiteColumn As Integer, ByRef RuleId As String, ByRef MessageText As String, _
    ByVal CategoryText As String)
    FindingCount += 1
End Sub

#Include "src/fb_linter_control_symbol_rules.bi"
#Include "src/fb_linter_handler_fallthrough_rules.bi"

' -------------------------------------------------------------------------
' Real compiler inputs with selected consumer observations hidden
' -------------------------------------------------------------------------

Dim As String LatestTypes(), ModelPath = Command(1), RootPath = Command(3)
Dim As LongInt CanonicalIds(), RowIndex, TargetRow
Dim As Integer ExpectedFindings = 2, ExpectFailure
ModeText = Command(2)
If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then End 2
Options.SemanticAnalysis = -1: Options.RequireSemantic = -1
Select Case ModeText
Case "disabled": Options.SemanticAnalysis = 0: ExpectedFindings = 0
Case "unavailable": Schema27FactsComplete = 0: ExpectFailure = -1
Case "statement-budget"
    Schema27TagCounts(Schema27Tag("ST")) = CONTROL_SYMBOL_STATEMENT_LIMIT + 1
    ExpectFailure = -1
Case "operation-budget"
    Schema27TagCounts(Schema27Tag("SOP")) = CONTROL_SYMBOL_STATEMENT_LIMIT + 1
    ExpectFailure = -1
Case "node-budget"
    Schema27TagCounts(Schema27Tag("N")) = CONTROL_FLOW_NODE_LIMIT + 1
    ExpectFailure = -1
Case "edge-budget"
    Schema27TagCounts(Schema27Tag("CE")) = CONTROL_FLOW_NODE_LIMIT * 4 + 1
    ExpectFailure = -1
Case "source-revision": ExpectFailure = -1
Case "missing-capability", "missing-ast-capability"
    Dim As String FeatureText = "statement-control-operations"
    If ModeText = "missing-ast-capability" Then FeatureText = "lowered-ast"
    TargetRow = Schema27Find("CAP", "1", FeatureText)
    If TargetRow = 0 Then End 1
    Schema27Rows(TargetRow).KeyText = "fixture-missing-capability"
    ExpectFailure = -1
Case "missing-operation"
    RowIndex = Schema27First("SOP")
    If RowIndex = 0 Then End 1
    Schema27TagHeads(Schema27Tag("SOP")) = Schema27Rows(RowIndex).NextTag
    ExpectFailure = -1
Case "missing-flow-edge"
    RowIndex = Schema27First("CE")
    If RowIndex = 0 Then End 1
    Schema27TagHeads(Schema27Tag("CE")) = Schema27Rows(RowIndex).NextTag
    ExpectFailure = -1
Case "missing-label-owner", "missing-error-target-owner"
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        TargetRow = Schema27Find("T", Schema27Value(RowIndex, 9))
        Dim As String KindText = Schema27Property(Schema27Value(RowIndex, 1), "kind")
        If ControlSourceLabel(TargetRow) AndAlso _
           ((ModeText = "missing-label-owner" AndAlso KindText = "label") OrElse _
            (ModeText = "missing-error-target-owner" AndAlso KindText = "variable")) Then
            TargetRow = Schema27Find("OWN", "node", Schema27Value(RowIndex, 1))
            If TargetRow > 0 Then Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex = 0 OrElse TargetRow = 0 Then End 1
    Schema27Rows(TargetRow).KeyText = "fixture-missing-owner"
    ExpectFailure = -1
Case "work-limit"
    Dim As UByte Operations()
    Dim As LongInt WorkLeft
    If IndexHandlerOperations(Operations(), WorkLeft) <> 0 Then End 1
End Select
RunHandlerFallthroughChecks RootPath
If ExpectFailure Then
    If FindingCount <> 0 OrElse Len(AnalysisFailure) = 0 Then End 1
Else
    If FindingCount <> ExpectedFindings OrElse Len(AnalysisFailure) > 0 Then End 1
    If ModeText = "repeat" Then
        FindingCount = 0
        RunHandlerFallthroughChecks RootPath
        If FindingCount <> ExpectedFindings OrElse Len(AnalysisFailure) > 0 Then End 1
    End If
End If
Print "Handler-fallthrough "; ModeText; " passed; findings="; FindingCount
End 0
' end of test_handler_fallthrough_reader.bas
