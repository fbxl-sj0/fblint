' Project: fb-linter native floating comparisons
' File: fb_linter_floating_comparisons.bi
' Purpose: Publish separate floating equality policies at verified source sites.
' Responsibilities: Complete native operands, decoded origins and atomic findings.
' This file intentionally does NOT parse operands or apply automatic repairs.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FLOATING_COMPARISONS_BI
#Define FB_LINTER_FLOATING_COMPARISONS_BI
#Include Once "fb_linter_floating_comparison_facts.bi"

Sub RunFloatingComparisonChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticFloatingComparisonsEnabled() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: floating comparisons require complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, ModuleRow = Schema27First("M"), ByteCount
    Dim As String FailureText
    Do While ModuleRow > 0
        If SemanticValueSpendWork(WorkLeft, "floating comparison capability budget exceeded", FailureText) = 0 Then Exit Do
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "typed-source-expressions") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "selected-numeric-operands") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "lowered-ast") = 0 Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: floating comparisons require original and lowered numeric operands for " + RootPath
            Exit Sub
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As SemanticNativeComparisonIndex NativeIndex
    If SemanticNativeComparisonsBuild(NativeIndex, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    Dim As Integer PendingMasks(), PendingNaNs(), PendingGenerated()
    ReDim Pending(0 To 31): ReDim PendingMasks(0 To 31)
    ReDim PendingNaNs(0 To 31): ReDim PendingGenerated(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Integer ActiveMask
    Dim As String OrdinaryRule = "FBL-NUM-013", OrdinaryCategory = "num"
    If RuleIsEnabled(OrdinaryRule, OrdinaryCategory) Then
        ActiveMask Or= FLOATING_COMPARISON_ORDINARY
    ElseIf RuleIsEnabled("FBL407", "numeric") Then
        OrdinaryRule = "FBL407": OrdinaryCategory = "numeric": ActiveMask Or= FLOATING_COMPARISON_ORDINARY
    End If
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-044", "num") Then ActiveMask Or= FLOATING_COMPARISON_REVIEW
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        Dim As Integer MessageMask, HasNaN
        Dim As SemanticExpressionFact Fact
        If FloatingComparisonFacts(RowIndex, NativeIndex, MessageMask, HasNaN, Fact, WorkLeft, FailureText) = 0 Then Exit Do
        MessageMask And= ActiveMask
        If MessageMask Then
            Dim As SemanticExpressionOrigin Origin
            If SemanticValueSpendWork(WorkLeft, "floating comparison origin budget exceeded", FailureText) = 0 Then Exit Do
            If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then
                FailureText = "floating comparison reporting origin is unavailable": Exit Do
            End If
            If Schema27Number(Origin.LocationRow, 10) - Schema27Number(Origin.LocationRow, 9) > UNUSED_ROUNDING_TOKEN_BYTE_LIMIT Then
                FailureText = "floating comparison reporting token exceeds its limit": Exit Do
            End If
            Dim As FormalSpanFinding Site
            Dim As String AnchorText
            If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            If Origin.Generated = 0 AndAlso AnchorText <> IntegralComparisonPhysicalOperator(Schema27Value(RowIndex, 3)) Then
                FailureText = "floating comparison does not match its physical operator": Exit Do
            End If
            If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "floating comparison site limit exceeded": Exit Do
            If PendingCount > UBound(Pending) Then
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                ReDim Preserve PendingMasks(0 To UBound(Pending))
                ReDim Preserve PendingNaNs(0 To UBound(Pending)): ReDim Preserve PendingGenerated(0 To UBound(Pending))
            End If
            Pending(PendingCount) = Site: PendingMasks(PendingCount) = MessageMask
            PendingNaNs(PendingCount) = HasNaN: PendingGenerated(PendingCount) = Origin.Generated
            PendingCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    SemanticNativeComparisonsReset NativeIndex
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ' A site can publish both policies. Charge the duplicate-finding checks
    ' before publishing anything, so exhaustion never retains a partial batch.
    Dim As LongInt PublicationCount = CLngInt(PendingCount) * 2
    If PublicationCount > 0 AndAlso PublicationCount > WorkLeft \ (CLngInt(FindingCount) + PublicationCount) Then
        RecordAnalysisFailure "fb-linter: floating comparison publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        Dim As String MessageText = "Exact built-in floating equality or inequality is used; review whether a tolerance comparison is appropriate."
        If PendingNaNs(Slot) Then MessageText = "A native NaN constant participates in floating equality or inequality; review the unordered semantics and whether an explicit NaN test is intended."
        If PendingGenerated(Slot) Then MessageText = "Macro expansion at this invocation: " + MessageText
        MessageText += " Preserve operand evaluation and selected conversions; no automatic rewrite is applied."
        If PendingMasks(Slot) And FLOATING_COMPARISON_ORDINARY Then
            ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
                OrdinaryRule, MessageText, OrdinaryCategory
        End If
        If PendingMasks(Slot) And FLOATING_COMPARISON_REVIEW Then
            ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
                "FBL-NUM-044", "Broad floating equality review: " + MessageText, "num"
        End If
    Next Slot
End Sub

#EndIf
' end of fb_linter_floating_comparisons.bi
