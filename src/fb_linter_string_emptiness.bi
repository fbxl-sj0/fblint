' Project: fb-linter native string emptiness checks
' File: fb_linter_string_emptiness.bi
' Purpose: Publish proven content-length tests at verified source operators.
' Responsibilities: Complete native receipts, decoded origins and atomic findings.
' This file intentionally does NOT parse LEN expressions or apply automatic fixes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STRING_EMPTINESS_BI
#Define FB_LINTER_STRING_EMPTINESS_BI
#Include Once "fb_linter_string_emptiness_facts.bi"

Sub RunStringEmptinessChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticStringEmptinessEnabled() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: string emptiness requires complete compiler ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, ModuleRow = Schema27First("M"), ByteCount
    Dim As String FailureText
    Do While ModuleRow > 0
        If SemanticValueSpendWork(WorkLeft, "string emptiness capability budget exceeded", FailureText) = 0 Then Exit Do
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "selected-numeric-operands") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "size-query-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "lowered-ast") = 0 Then
            FailureText = "string emptiness requires original LEN and selected numeric operands": Exit Do
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount = 0, PendingCount = 0
    Dim As FormalSpanFinding Pending()
    Dim As Integer PendingKinds()
    ReDim Pending(0 To 31): ReDim PendingKinds(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        Dim As Integer MessageKind
        Dim As SemanticExpressionFact Fact
        If StringEmptinessFacts(RowIndex, Schema27Epoch, MessageKind, Fact, WorkLeft, FailureText) = 0 Then Exit Do
        If MessageKind Then
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then
                FailureText = "string emptiness reporting origin is unavailable": Exit Do
            End If
            If Schema27Number(Origin.LocationRow, 10) - Schema27Number(Origin.LocationRow, 9) > UNUSED_ROUNDING_TOKEN_BYTE_LIMIT Then
                FailureText = "string emptiness reporting token exceeds its limit": Exit Do
            End If
            Dim As FormalSpanFinding Site
            Dim As String AnchorText
            If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            If Origin.Generated = 0 AndAlso AnchorText <> IntegralComparisonPhysicalOperator(Schema27Value(RowIndex, 3)) Then
                FailureText = "string emptiness does not match its physical operator": Exit Do
            End If
            If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "string emptiness site limit exceeded": Exit Do
            If PendingCount > UBound(Pending) Then
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                ReDim Preserve PendingKinds(0 To UBound(Pending))
            End If
            Pending(PendingCount) = Site
            PendingKinds(PendingCount) = IIf(Origin.Generated, 4, MessageKind): PendingCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: string emptiness publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        Dim As String MessageText
        Select Case PendingKinds(Slot)
        Case STRING_EMPTINESS_CONSTANT
            MessageText = "This test uses a compiler-folded string length; its result is already constant. Literal LEN can count embedded NUL characters, so a CString comparison is not an equivalent repair."
        Case 4
            MessageText = "Macro expansion at this invocation contains a string content-length comparison that tests only emptiness, or an already constant literal length. Literal LEN can count embedded NUL characters."
        Case Else
            MessageText = "This built-in string content-length comparison tests only emptiness; a direct comparison with the matching empty string is clearer."
        End Select
        MessageText += " Preserve operand evaluation and conversions; no automatic rewrite is applied."
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-STR-017", MessageText, "str"
    Next Slot
End Sub

#EndIf
' end of fb_linter_string_emptiness.bi
