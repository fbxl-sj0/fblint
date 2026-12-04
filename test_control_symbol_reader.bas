' Project: fb-linter regression tests
' File: test_control_symbol_reader.bas
' Purpose: Exercise the production native control-symbol consumer's failure gates.
' Responsibilities: Accepted compiler models, missing observations and atomic output.
' This file intentionally does NOT replace production source revision checks or
' reporting. Those two boundaries are small test adapters; the CLI suite covers
' their real implementations with includes, encodings and suppression controls.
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

' The fixture owns this state for one process. Production provides these
' interfaces through the main linter; findings are counted only at publication.
Type ControlReaderOptions
    SemanticAnalysis As Integer
    RequireSemantic As Integer
End Type
Dim Shared As ControlReaderOptions Options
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

' -------------------------------------------------------------------------
' Accepted input and deliberately missing consumer observations
' -------------------------------------------------------------------------

Dim As String LatestTypes(), ModelPath = Command(1), RootPath = Command(3)
Dim As LongInt CanonicalIds(), RowIndex, TargetRow, ContextRow
Dim As LongInt NativeEndToken, NativeReturnToken, SetupWorkLeft = CONTROL_SYMBOL_WORK_LIMIT
Dim As Integer ExpectedFindings = 3, ExpectFailure
ModeText = Command(2)
If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then End 2
Options.SemanticAnalysis = -1: Options.RequireSemantic = -1
If ControlSymbolKeywords(NativeEndToken, NativeReturnToken, SetupWorkLeft) = 0 Then End 1

Select Case ModeText
Case "disabled": Options.SemanticAnalysis = 0: ExpectedFindings = 0
Case "unavailable": Schema27FactsComplete = 0: ExpectFailure = -1
Case "statement-budget"
    Schema27TagCounts(Schema27Tag("ST")) = CONTROL_SYMBOL_STATEMENT_LIMIT + 1
    ExpectFailure = -1
Case "node-budget"
    Schema27TagCounts(Schema27Tag("N")) = CONTROL_SYMBOL_NODE_LIMIT + 1
    ExpectFailure = -1
Case "binding-budget"
    Schema27TagCounts(Schema27Tag("B")) = CONTROL_SYMBOL_NODE_LIMIT + 1
    ExpectFailure = -1
Case "source-revision": ExpectFailure = -1
Case "missing-label-owner", "missing-END-owner"
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        TargetRow = Schema27Find("T", Schema27Value(RowIndex, 9))
        If (ModeText = "missing-label-owner" AndAlso ControlSourceLabel(TargetRow)) OrElse _
           (ModeText = "missing-END-owner" AndAlso Schema27Value(TargetRow, 2) = "FB_END") Then
            TargetRow = Schema27Find("OWN", "node", Schema27Value(RowIndex, 1))
            If TargetRow > 0 Then Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex = 0 OrElse TargetRow = 0 Then End 1
    ' Hide the observation from keyed lookup while preserving all native rows.
    ' This exercises missing closure, rather than asking the wire reader to
    ' accept a malformed envelope or fabricating an AST in the test itself.
    Schema27Rows(TargetRow).KeyText = "fixture-missing-owner"
    ExpectFailure = -1
Case "missing-return-option", "missing-return-dialect"
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        If Schema27Number(RowIndex, 9) = NativeReturnToken Then Exit Do
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex = 0 Then End 1
    ContextRow = Schema27Find("OPT", Schema27Value(RowIndex, 6), "language-default", "gosub")
    If ModeText = "missing-return-dialect" Then _
        ContextRow = Schema27Find("OPT", Schema27Value(RowIndex, 6), "language-policy", "opt")
    If ContextRow = 0 Then End 1
    Schema27Rows(ContextRow).KeyText = "fixture-missing-language-option"
    ExpectFailure = -1
Case "missing-END-token"
    RowIndex = Schema27First("T")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 2) = "END" AndAlso Schema27Value(RowIndex, 3) = "keyword" Then Exit Do
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    TargetRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 1), "keyword-token")
    If TargetRow = 0 Then End 1
    Schema27Rows(TargetRow).KeyText = "fixture-missing-keyword-token"
    ExpectFailure = -1
Case "work-and-queue-bounds"
    Dim As LongInt WorkLeft, EndToken, ReturnToken, Count
    Dim As UByte Referenced()
    Dim As ControlSymbolFinding Pending(0 To 1)
    If ControlSymbolKeywords(EndToken, ReturnToken, WorkLeft) <> 0 Then End 1
    WorkLeft = 0
    If IndexControlLabelReferences(Referenced(), WorkLeft) <> 0 Then End 1
    If AddControlSymbolFinding(Pending(), Count, 0, 2) <> 0 OrElse Count <> 0 Then End 1
    Count = 1
    If AddControlSymbolFinding(Pending(), Count, 1, 2) <> 0 OrElse Count <> 1 Then End 1
    Print "Control-symbol work and queue limits held."
    End 0
Case "valid", "repeat"
Case Else: End 1
End Select

RunControlSymbolChecks RootPath
If ExpectFailure Then
    If Len(AnalysisFailure) = 0 OrElse FindingCount <> 0 Then Print AnalysisFailure: End 1
Else
    If Len(AnalysisFailure) > 0 OrElse FindingCount <> ExpectedFindings Then Print AnalysisFailure: End 1
    If ModeText = "repeat" Then
        RunControlSymbolChecks RootPath
        If Len(AnalysisFailure) > 0 OrElse FindingCount <> ExpectedFindings * 2 Then End 1
    End If
End If
Print "Control-symbol gate passed: "; ModeText
End 0
' end of test_control_symbol_reader.bas
