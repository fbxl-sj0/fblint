' Project: fb-linter native integer comparison checks
' File: fb_linter_integral_comparisons.bi
' Purpose: Publish proven boundary and explicit upcast comparison findings.
' Responsibilities: Complete receipts, fresh decoded origins and atomic staging.
' This file intentionally does NOT remove expressions or discard side effects.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_INTEGRAL_COMPARISONS_BI
#Define FB_LINTER_INTEGRAL_COMPARISONS_BI
#Include Once "fb_linter_integral_comparison_facts.bi"

Type IntegralComparisonFinding
    Site As FormalSpanFinding
    RuleKind As Integer
    MessageKind As Integer
    Generated As Integer
End Type

Const INTEGRAL_COMPARISON_MIXED As Integer = 4

Function IntegralComparisonPhysicalOperator(ByVal OperatorText As String) As String
    Select Case OperatorText
    Case "equal": Return "="
    Case "not-equal": Return "<>"
    Case "less-than": Return "<"
    Case "less-or-equal": Return "<="
    Case "greater-than": Return ">"
    Case "greater-or-equal": Return ">="
    End Select
    Return ""
End Function

Sub RunIntegralComparisonChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticIntegralComparisonsEnabled() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: integer comparisons require complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, ModuleRow = Schema27First("M")
    Dim As Integer Modes
    If RuleIsEnabled("FBL-NUM-020", "num") Then Modes Or= INTEGRAL_COMPARISON_BOUNDARY
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-043", "num") Then Modes Or= INTEGRAL_COMPARISON_UPCAST
    Dim As String FailureText
    Do While ModuleRow > 0
        If SemanticValueSpendWork(WorkLeft, "integer comparison capability budget exceeded", FailureText) = 0 Then Exit Do
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "selected-numeric-operands") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "lowered-ast") = 0 Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: integer comparisons require original and selected numeric operands for " + RootPath
            Exit Sub
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As IntegralComparisonFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        Dim As Integer RuleKind, MessageKind
        Dim As SemanticExpressionFact Fact
        If IntegralComparisonEligible(RowIndex, Schema27Epoch, Modes, RuleKind, MessageKind, Fact, WorkLeft, FailureText) = 0 Then Exit Do
        If RuleKind Then
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then
                FailureText = "integer comparison reporting origin is unavailable": Exit Do
            End If
            Dim As FormalSpanFinding Site
            Dim As String AnchorText
            If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            If Origin.Generated = 0 AndAlso AnchorText <> IntegralComparisonPhysicalOperator(Schema27Value(RowIndex, 3)) Then
                FailureText = "integer comparison does not match its physical operator": Exit Do
            End If
            Dim As Integer Duplicate
            For Slot As Integer = 0 To PendingCount - 1
                If SemanticValueSpendWork(WorkLeft, "integer comparison staging budget exceeded", FailureText) = 0 Then Exit For
                If Pending(Slot).RuleKind = RuleKind AndAlso Pending(Slot).Site.LineNumber = Site.LineNumber AndAlso _
                   Pending(Slot).Site.ColumnNumber = Site.ColumnNumber AndAlso _
                   ComparablePath(Pending(Slot).Site.Path) = ComparablePath(Site.Path) Then
                    If Pending(Slot).MessageKind <> MessageKind Then
                        ' Distinct comparisons in one macro expansion share
                        ' an invocation anchor. Opposite proven results are
                        ' valid there, not contradictory evidence. Keep one
                        ' finding without attributing either truth to the
                        ' whole macro expression. Physical disagreements
                        ' still invalidate the transaction.
                        If Pending(Slot).Generated AndAlso Origin.Generated Then
                            Pending(Slot).MessageKind = INTEGRAL_COMPARISON_MIXED
                        Else
                            FailureText = "integer comparison observations disagree"
                        End If
                    End If
                    Duplicate = -1: Exit For
                End If
            Next Slot
            If Len(FailureText) Then Exit Do
            If Duplicate = 0 Then
                If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "integer comparison site limit exceeded": Exit Do
                If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                Pending(PendingCount).Site = Site: Pending(PendingCount).RuleKind = RuleKind
                Pending(PendingCount).MessageKind = MessageKind
                Pending(PendingCount).Generated = Origin.Generated: PendingCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: integer comparison publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        Dim As String RuleText = "FBL-NUM-020", MessageText
        If Pending(Slot).RuleKind = INTEGRAL_COMPARISON_UPCAST Then RuleText = "FBL-NUM-043"
        Select Case Pending(Slot).MessageKind
        Case INTEGRAL_COMPARISON_TRUE: MessageText = "Native integer bounds make this comparison always true."
        Case INTEGRAL_COMPARISON_FALSE: MessageText = "Native integer bounds make this comparison always false."
        Case INTEGRAL_COMPARISON_EQUALITY: MessageText = "Only the equality case of this native integer boundary comparison is possible."
        Case INTEGRAL_COMPARISON_MIXED: MessageText = "Macro expansion at this invocation contains integer comparisons proved unconditional or endpoint-only by native bounds."
        End Select
        MessageText += " Preserve operand evaluation and selected conversions; no automatic rewrite is applied."
        ConstantReportAt Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
            RuleText, MessageText, "num"
    Next Slot
End Sub

#EndIf
' end of fb_linter_integral_comparisons.bi
