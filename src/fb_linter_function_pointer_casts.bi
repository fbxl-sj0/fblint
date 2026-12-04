' Project: fb-linter procedure-pointer conversion checks
' File: fb_linter_function_pointer_casts.bi
' Purpose: Publish native callback-to-integer findings at verified source origins.
' Responsibilities: Separate policies, decoded anchors, suppressions and atomic staging.
' This file intentionally does NOT parse expressions or offer automatic cast repairs.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FUNCTION_POINTER_CASTS_BI
#Define FB_LINTER_FUNCTION_POINTER_CASTS_BI
#Include Once "fb_linter_function_pointer_cast_facts.bi"

Sub RunFunctionPointerCastChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticFunctionPointerCastEnabled() = 0 Then Exit Sub
    Dim As Integer Audit = (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PTR-029", "ptr"))
    Dim As Integer NativeStyle = RuleIsEnabled("FBL-PTR-030", "ptr")
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: procedure-pointer casts require complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, ModuleRow = Schema27First("M"), RowIndex, ByteCount
    Dim As String FailureText
    Do While ModuleRow > 0
        If SemanticValueSpendWork(WorkLeft, "procedure-pointer cast capability budget exceeded", FailureText) = 0 Then Exit Do
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "lowered-ast") = 0 Then
            FailureText = "procedure-pointer casts require original compiler expressions": Exit Do
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount = 0, PendingCount = 0
    Dim As FormalSpanFinding Pending()
    Dim As Integer PendingFlags()
    ReDim Pending(0 To 31): ReDim PendingFlags(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        Dim As Integer PolicyFlags
        Dim As SemanticExpressionFact Fact
        If FunctionPointerCastFacts(RowIndex, Schema27Epoch, PolicyFlags, Fact, WorkLeft, FailureText) = 0 Then Exit Do
        PolicyFlags And= IIf(Audit, FUNCTION_POINTER_CAST_INTEGER, 0) Or IIf(NativeStyle, FUNCTION_POINTER_CAST_NONNATIVE, 0)
        If PolicyFlags Then
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then
                FailureText = "procedure-pointer cast reporting origin is unavailable": Exit Do
            End If
            If Schema27Number(Origin.LocationRow, 10) - Schema27Number(Origin.LocationRow, 9) > UNUSED_ROUNDING_TOKEN_BYTE_LIMIT Then
                FailureText = "procedure-pointer cast reporting token exceeds its limit": Exit Do
            End If
            Dim As FormalSpanFinding Site
            Dim As String AnchorText
            If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            ' Token spelling only attributes an already proved native cast.
            ' It never determines a callback type, alias or operand boundary.
            If Origin.Generated = 0 AndAlso UnnecessaryCastPhysicalToken(Fact, AnchorText) = 0 Then
                FailureText = "procedure-pointer cast does not match its physical token": Exit Do
            End If
            If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "procedure-pointer cast site limit exceeded": Exit Do
            If PendingCount > UBound(Pending) Then
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                ReDim Preserve PendingFlags(0 To UBound(Pending))
            End If
            Pending(PendingCount) = Site: PendingFlags(PendingCount) = PolicyFlags: PendingCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ' The common reporter deduplicates by rule and physical/macro anchor.
    ' Bound its scans before publishing either policy, so a late refusal cannot
    ' leave a partially published root. A source cast is never rewritten.
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (2 * (CLngInt(FindingCount) + 2 * CLngInt(PendingCount))) Then
        RecordAnalysisFailure "fb-linter: procedure-pointer cast publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        If PendingFlags(Slot) And FUNCTION_POINTER_CAST_INTEGER Then
            ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, "FBL-PTR-029", _
                "Integer cast of a compiler-confirmed procedure pointer; keep procedure addresses as pointers unless integer representation is required.", "ptr"
        End If
        If PendingFlags(Slot) And FUNCTION_POINTER_CAST_NONNATIVE Then
            ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, "FBL-PTR-030", _
                "Procedure pointer cast to an integer type other than pointer-sized unsigned UInteger; the representation is signed or target-dependent.", "ptr"
        End If
    Next Slot
End Sub

#EndIf
' end of fb_linter_function_pointer_casts.bi
